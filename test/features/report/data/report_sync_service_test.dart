import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:yolgoz/core/config/supabase_config.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_auth_repository.dart';
import 'package:yolgoz/core/supabase/supabase_bootstrap.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/data/report_providers.dart';
import 'package:yolgoz/features/report/data/report_remote.dart';
import 'package:yolgoz/features/report/data/report_repository_impl.dart';
import 'package:yolgoz/features/report/data/report_sync_service.dart';
import 'package:yolgoz/features/report/data/sqflite_report_queue.dart';
import 'package:yolgoz/features/report/domain/enqueue_report.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';

import '../../../core/supabase/fake_supabase_auth_client.dart';
import '../fake_report_remote.dart';

final class _ScheduledTimer implements Timer {
  _ScheduledTimer(this.delay, this._callback);

  final Duration delay;
  final void Function() _callback;
  int _tick = 0;
  bool _isActive = true;

  @override
  bool get isActive => _isActive;

  @override
  int get tick => _tick;

  @override
  void cancel() {
    _isActive = false;
  }

  void fire() {
    if (!_isActive) {
      return;
    }
    _isActive = false;
    _tick = 1;
    _callback();
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late SqfliteReportQueue queue;
  late FakeReportRemote remote;
  late DateTime currentNow;
  late List<_ScheduledTimer> scheduledTimers;

  setUp(() {
    queue = SqfliteReportQueue(
      databaseFactory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    remote = FakeReportRemote();
    currentNow = DateTime.utc(2026, 12, 9, 12, 0);
    scheduledTimers = <_ScheduledTimer>[];
  });

  tearDown(() async {
    await queue.close();
  });

  ReportRepositoryImpl buildRepo() {
    return ReportRepositoryImpl(
      queue: queue,
      remote: remote,
      getDeviceId: () => 'anon-device-1',
      now: () => currentNow,
    );
  }

  ReportSyncService buildService(ReportRepositoryImpl repo) {
    return ReportSyncService(
      repo,
      now: () => currentNow,
      timerFactory: (Duration delay, void Function() callback) {
        final _ScheduledTimer timer = _ScheduledTimer(delay, callback);
        scheduledTimers.add(timer);
        return timer;
      },
    );
  }

  test('syncs pending reports on app start and purges >7d rows', () async {
    final ReportRepositoryImpl repo = buildRepo();
    await repo.enqueue(
      Report(
        localId: 'stale-old',
        type: HazardType.pothole,
        source: ReportSource.manual,
        latitude: 41.0,
        longitude: 29.0,
        createdAt: currentNow.subtract(const Duration(days: 8)),
      ),
    );
    await repo.enqueue(
      Report(
        localId: 'fresh-start',
        type: HazardType.bump,
        source: ReportSource.sensor,
        latitude: 41.01,
        longitude: 29.01,
        createdAt: currentNow.subtract(const Duration(minutes: 5)),
      ),
    );

    final ReportSyncService service = buildService(repo);
    addTearDown(service.dispose);

    final ReportResult<ReportSyncSummary> result = await service.start();
    expect(result.isSuccess, isTrue);
    expect(service.state.uploadedCount, 1);
    expect(service.state.purgedCount, 1);
    expect(service.state.pendingCount, 0);
    expect(service.hasScheduledRetry, isFalse);
    expect(await queue.pendingCount(), 0);
  });

  test('enqueue triggers automatic sync and deletes the row', () async {
    final ReportRepositoryImpl repo = buildRepo();
    final ReportSyncService service = buildService(repo);
    addTearDown(service.dispose);

    final EnqueueReport enqueue = EnqueueReport(
      repo,
      onEnqueued: (Report _) => service.onReportEnqueued(),
      now: () => currentNow,
    );

    final Completer<ReportSyncState> syncedCompleter =
        Completer<ReportSyncState>();
    final StreamSubscription<ReportSyncState> sub = service.stateChanges.listen(
      (ReportSyncState state) {
        if (!state.isSyncing &&
            state.uploadedCount == 1 &&
            !syncedCompleter.isCompleted) {
          syncedCompleter.complete(state);
        }
      },
    );
    addTearDown(sub.cancel);

    final ReportResult<Report> enqueued = await enqueue(
      type: HazardType.pothole,
      source: ReportSource.manual,
      latitude: 41.0082,
      longitude: 28.9784,
    );
    expect(enqueued.isSuccess, isTrue);

    final ReportSyncState finalState = await syncedCompleter.future;
    expect(finalState.pendingCount, 0);
    expect(finalState.uploadedCount, 1);
    expect(await queue.pendingCount(), 0);
  });

  test('network failure keeps row and retries with exponential backoff capped at 5 min', () async {
    final ReportRepositoryImpl repo = buildRepo();
    final ReportSyncService service = buildService(repo);
    addTearDown(service.dispose);

    await repo.enqueue(
      Report(
        localId: 'retry-me',
        type: HazardType.pothole,
        source: ReportSource.manual,
        latitude: 41.0,
        longitude: 29.0,
        createdAt: currentNow,
      ),
    );

    remote.nextFailure = const NetworkFailure('Offline');

    final List<Duration> expectedDelays = <Duration>[
      const Duration(seconds: 5),
      const Duration(seconds: 10),
      const Duration(seconds: 20),
      const Duration(seconds: 40),
      const Duration(seconds: 80),
      const Duration(seconds: 160),
      const Duration(minutes: 5),
      const Duration(minutes: 5),
    ];

    await service.start();

    for (int i = 0; i < expectedDelays.length; i++) {
      expect(service.hasScheduledRetry, isTrue);
      expect(service.state.consecutiveFailures, i + 1);
      expect(service.state.nextRetryDelay, expectedDelays[i]);
      expect(service.state.pendingCount, 1);
      expect(await queue.pendingCount(), 1);

      if (i < expectedDelays.length - 1) {
        currentNow = currentNow.add(expectedDelays[i]);
        final Future<ReportSyncState> nextIdle = service.stateChanges
            .firstWhere((ReportSyncState state) => !state.isSyncing);
        final _ScheduledTimer activeTimer = scheduledTimers.last;
        activeTimer.fire();
        await nextIdle;
      }
    }

    // Connectivity returns; firing the capped 5-min retry succeeds and resets backoff.
    remote.nextFailure = null;
    final Future<ReportSyncState> recoveredIdle = service.stateChanges
        .firstWhere((ReportSyncState state) => !state.isSyncing);
    scheduledTimers.last.fire();
    await recoveredIdle;

    expect(service.hasScheduledRetry, isFalse);
    expect(service.state.consecutiveFailures, 0);
    expect(service.state.nextRetryDelay, isNull);
    expect(service.state.lastFailure, isNull);
    expect(service.state.uploadedCount, 1);
    expect(service.state.pendingCount, 0);
    expect(await queue.pendingCount(), 0);
  });

  test(
    'server rejection drops row, counts it, and does not schedule retry',
    () async {
      final ReportRepositoryImpl repo = buildRepo();
      final ReportSyncService service = buildService(repo);
      addTearDown(service.dispose);

      await repo.enqueue(
        Report(
          localId: 'drop-p0001',
          type: HazardType.bump,
          source: ReportSource.manual,
          latitude: 41.0,
          longitude: 29.0,
          createdAt: currentNow,
        ),
      );
      remote.failuresByLocalId['drop-p0001'] = const ServerRejectionFailure(
        'duplicate_report',
        code: 'P0001',
      );

      final ReportResult<ReportSyncSummary> result = await service.start();
      expect(result.isSuccess, isTrue);
      expect(service.state.droppedCount, 1);
      expect(service.state.uploadedCount, 0);
      expect(service.state.pendingCount, 0);
      expect(service.state.consecutiveFailures, 0);
      expect(service.hasScheduledRetry, isFalse);
      expect(scheduledTimers, isEmpty);
      expect(await queue.pendingCount(), 0);
    },
  );

  test('Riverpod providers wire EnqueueReport, ReportSyncService, and auth recovery', () async {
    final FakeSupabaseAuthClient fakeAuth = FakeSupabaseAuthClient(
      hasSession: true,
      currentUserId: 'riverpod-anon-id',
    );
    addTearDown(fakeAuth.dispose);

    final SupabaseBootstrapResult bootstrap =
        await SupabaseBootstrap.initialize(
          config: const SupabaseConfig(
            url: 'https://placeholder.supabase.co',
            anonKey: 'placeholder-anon-key',
          ),
          sdkInitializer: (SupabaseConfig _) async =>
              (client: null, authClient: fakeAuth),
        );
    expect(bootstrap.status, BackendStatus.available);

    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        ...bootstrap.providerOverrides(),
        reportQueueProvider.overrideWith((Ref ref) {
          ref.onDispose(() {
            unawaited(queue.close());
          });
          return queue;
        }),
        reportRemoteProvider.overrideWithValue(remote),
      ],
    );
    addTearDown(container.dispose);

    final ReportSyncService service = container.read(reportSyncServiceProvider);
    final Completer<ReportSyncState> synced = Completer<ReportSyncState>();
    final StreamSubscription<ReportSyncState> sub = service.stateChanges.listen(
      (ReportSyncState state) {
        if (!state.isSyncing &&
            state.uploadedCount == 1 &&
            !synced.isCompleted) {
          synced.complete(state);
        }
      },
    );
    addTearDown(sub.cancel);

    final EnqueueReport enqueue = container.read(enqueueReportProvider);
    final ReportResult<Report> queued = await enqueue(
      type: HazardType.pothole,
      source: ReportSource.manual,
      latitude: 41.0,
      longitude: 29.0,
    );
    expect(queued.isSuccess, isTrue);

    final ReportSyncState endState = await synced.future;
    expect(endState.uploadedCount, 1);
    expect(endState.pendingCount, 0);
    expect(remote.uploadCalls.single.deviceId, 'riverpod-anon-id');

    final AsyncValue<ReportSyncState> providerState = container.read(
      reportSyncStateProvider,
    );
    expect(providerState.hasError, isFalse);
  });

  test('Riverpod deviceId transition from null to signed-in triggers pending sync', () async {
    final FakeSupabaseAuthClient fakeAuth = FakeSupabaseAuthClient(
      hasSession: false,
      currentUserId: null,
      signInError: const NetworkFailure('offline during startup'),
    );
    addTearDown(fakeAuth.dispose);

    // Enqueue one offline report directly in SQLite before container starts.
    await queue.enqueue(
      Report(
        localId: 'offline-before-auth',
        type: HazardType.pothole,
        source: ReportSource.manual,
        latitude: 41.0,
        longitude: 29.0,
        createdAt: currentNow,
      ),
    );

    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        authRepositoryProvider.overrideWithValue(
          SupabaseAuthRepository(fakeAuth),
        ),
        reportQueueProvider.overrideWith((Ref ref) {
          ref.onDispose(() {
            unawaited(queue.close());
          });
          return queue;
        }),
        reportRemoteProvider.overrideWithValue(remote),
      ],
    );
    addTearDown(container.dispose);

    final ReportSyncService service = container.read(reportSyncServiceProvider);
    final Completer<ReportSyncState> failedStartup =
        Completer<ReportSyncState>();
    final Completer<ReportSyncState> uploaded = Completer<ReportSyncState>();
    final StreamSubscription<ReportSyncState> sub = service.stateChanges.listen(
      (ReportSyncState state) {
        if (!state.isSyncing &&
            state.consecutiveFailures == 1 &&
            !failedStartup.isCompleted) {
          failedStartup.complete(state);
        }
        if (!state.isSyncing &&
            state.uploadedCount == 1 &&
            !uploaded.isCompleted) {
          uploaded.complete(state);
        }
      },
    );
    addTearDown(sub.cancel);

    await failedStartup.future;
    expect(await queue.pendingCount(), 1);

    // Later, connectivity returns and anonymous auth succeeds with a deviceId.
    fakeAuth.signInError = null;
    fakeAuth.emitUserId('late-anon-uid');

    final ReportSyncState endState = await uploaded.future;
    expect(endState.uploadedCount, 1);
    expect(endState.pendingCount, 0);
    expect(remote.uploadCalls.single.deviceId, 'late-anon-uid');
  });

  test('enqueue during an active sync triggers a follow-up pass', () async {
    final ReportRepositoryImpl repo = buildRepo();
    final Completer<void> firstUploadStarted = Completer<void>();
    final Completer<void> firstUploadGate = Completer<void>();
    int callCount = 0;

    final _GatedReportRemote gatedRemote = _GatedReportRemote((
      List<Report> batch,
    ) async {
      callCount++;
      if (callCount == 1) {
        firstUploadStarted.complete();
        await firstUploadGate.future;
      }
    });

    final ReportRepositoryImpl gatedRepo = ReportRepositoryImpl(
      queue: queue,
      remote: gatedRemote,
      getDeviceId: () => 'anon-device-1',
      now: () => currentNow,
    );
    final ReportSyncService service = ReportSyncService(
      gatedRepo,
      now: () => currentNow,
    );
    addTearDown(service.dispose);

    await repo.enqueue(
      Report(
        localId: 'first-in-flight',
        type: HazardType.pothole,
        source: ReportSource.manual,
        latitude: 41.0,
        longitude: 29.0,
        createdAt: currentNow,
      ),
    );

    final Future<ReportResult<ReportSyncSummary>> firstSync = service.syncNow();
    await firstUploadStarted.future;

    await repo.enqueue(
      Report(
        localId: 'second-while-syncing',
        type: HazardType.bump,
        source: ReportSource.sensor,
        latitude: 41.02,
        longitude: 29.02,
        createdAt: currentNow.add(const Duration(seconds: 1)),
      ),
    );
    service.onReportEnqueued();

    firstUploadGate.complete();
    final ReportResult<ReportSyncSummary> result = await firstSync;
    expect(result.isSuccess, isTrue);
    expect(gatedRemote.uploadedIds, <String>[
      'first-in-flight',
      'second-while-syncing',
    ]);
    expect(await queue.pendingCount(), 0);
  });
}

final class _GatedReportRemote implements ReportRemote {
  _GatedReportRemote(this._onUpload);

  final Future<void> Function(List<Report> batch) _onUpload;
  final List<String> uploadedIds = <String>[];

  @override
  Future<ReportResult<void>> uploadBatch({
    required String deviceId,
    required List<Report> reports,
  }) async {
    await _onUpload(reports);
    uploadedIds.addAll(reports.map((Report r) => r.localId));
    return const ReportSuccess<void>(null);
  }
}
