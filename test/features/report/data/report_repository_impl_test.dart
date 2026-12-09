import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/data/report_repository_impl.dart';
import 'package:yolgoz/features/report/data/sqflite_report_queue.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';

import '../fake_report_remote.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late SqfliteReportQueue queue;
  late FakeReportRemote remote;
  late DateTime currentNow;
  late String? currentDeviceId;

  setUp(() {
    queue = SqfliteReportQueue(
      databaseFactory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    remote = FakeReportRemote();
    currentNow = DateTime.utc(2026, 12, 9, 12, 0);
    currentDeviceId = 'anon-device-1';
  });

  tearDown(() async {
    await queue.close();
  });

  Report makeReport({
    required String localId,
    DateTime? createdAt,
    HazardType type = HazardType.pothole,
    ReportSource source = ReportSource.manual,
  }) {
    return Report(
      localId: localId,
      type: type,
      source: source,
      latitude: 41.0082,
      longitude: 28.9784,
      createdAt: createdAt ?? currentNow,
    );
  }

  ReportRepositoryImpl buildRepo({
    FakeReportRemote? overrideRemote,
    Future<AuthResult> Function()? ensureSignedIn,
  }) {
    return ReportRepositoryImpl(
      queue: queue,
      remote: overrideRemote ?? remote,
      getDeviceId: () => currentDeviceId,
      ensureSignedIn: ensureSignedIn,
      now: () => currentNow,
    );
  }

  test('enqueue then syncPending uploads and deletes the row', () async {
    final ReportRepositoryImpl repo = buildRepo();
    final Report report = makeReport(localId: 'rep-1');

    expect((await repo.enqueue(report)).isSuccess, isTrue);
    expect((await repo.pendingCount()).valueOrNull, 1);

    final ReportResult<ReportSyncSummary> syncResult = await repo.syncPending();
    expect(syncResult.isSuccess, isTrue);
    expect(
      syncResult.valueOrNull,
      const ReportSyncSummary(
        uploadedCount: 1,
        droppedCount: 0,
        purgedCount: 0,
        remainingCount: 0,
      ),
    );
    expect(remote.uploadedReports, <Report>[report]);
    expect((await repo.pendingCount()).valueOrNull, 0);
  });

  test('remove deletes queued report so undo prevents upload', () async {
    final ReportRepositoryImpl repo = buildRepo();
    await repo.enqueue(makeReport(localId: 'rep-undo'));

    final ReportResult<bool> removed = await repo.remove('rep-undo');
    expect(removed.valueOrNull, isTrue);
    expect((await repo.pendingCount()).valueOrNull, 0);

    final ReportResult<ReportSyncSummary> syncResult = await repo.syncPending();
    expect(syncResult.isSuccess, isTrue);
    expect(remote.uploadCalls, isEmpty);
  });

  test('uploads pending reports in batches of up to 50', () async {
    final ReportRepositoryImpl repo = buildRepo();
    for (int i = 0; i < 120; i++) {
      await repo.enqueue(
        makeReport(
          localId: 'rep-${i.toString().padLeft(3, '0')}',
          createdAt: currentNow.add(Duration(seconds: i)),
        ),
      );
    }

    expect((await repo.pendingCount()).valueOrNull, 120);

    final ReportResult<ReportSyncSummary> result = await repo.syncPending();
    expect(result.isSuccess, isTrue);
    expect(
      result.valueOrNull,
      const ReportSyncSummary(uploadedCount: 120, remainingCount: 0),
    );
    expect(
      remote.uploadCalls.map((call) => call.reports.length).toList(),
      <int>[50, 50, 20],
    );
    expect((await repo.pendingCount()).valueOrNull, 0);
  });

  test('network failure keeps queued rows intact for retry', () async {
    final ReportRepositoryImpl repo = buildRepo();
    final Report report = makeReport(localId: 'rep-offline');
    await repo.enqueue(report);

    remote.nextFailure = const NetworkFailure('Offline');
    final ReportResult<ReportSyncSummary> failed = await repo.syncPending();

    expect(failed.isSuccess, isFalse);
    expect(failed.failureOrNull, isA<NetworkFailure>());
    expect((await repo.pendingCount()).valueOrNull, 1);

    remote.nextFailure = null;
    final ReportResult<ReportSyncSummary> recovered = await repo.syncPending();
    expect(recovered.isSuccess, isTrue);
    expect(recovered.valueOrNull?.uploadedCount, 1);
    expect((await repo.pendingCount()).valueOrNull, 0);
  });

  test('single rejection drops row and counts it without retrying', () async {
    final ReportRepositoryImpl repo = buildRepo();
    await repo.enqueue(makeReport(localId: 'rep-rate-limited'));

    remote.failuresByLocalId['rep-rate-limited'] = const ServerRejectionFailure(
      'rate_limit_exceeded',
      code: 'P0001',
    );

    final ReportResult<ReportSyncSummary> result = await repo.syncPending();
    expect(result.isSuccess, isTrue);
    expect(
      result.valueOrNull,
      const ReportSyncSummary(
        uploadedCount: 0,
        droppedCount: 1,
        purgedCount: 0,
        remainingCount: 0,
      ),
    );
    expect((await repo.pendingCount()).valueOrNull, 0);
  });

  test(
    'batch rejection isolates rejected rows while uploading valid rows',
    () async {
      final ReportRepositoryImpl repo = buildRepo();
      final Report r1 = makeReport(
        localId: 'valid-1',
        createdAt: currentNow.add(const Duration(seconds: 1)),
      );
      final Report r2 = makeReport(
        localId: 'rejected-23514',
        createdAt: currentNow.add(const Duration(seconds: 2)),
      );
      final Report r3 = makeReport(
        localId: 'valid-3',
        createdAt: currentNow.add(const Duration(seconds: 3)),
      );

      await repo.enqueue(r1);
      await repo.enqueue(r2);
      await repo.enqueue(r3);

      remote.failuresByLocalId['rejected-23514'] = const ServerRejectionFailure(
        'check constraint violated',
        code: '23514',
      );

      final ReportResult<ReportSyncSummary> result = await repo.syncPending();
      expect(result.isSuccess, isTrue);
      expect(
        result.valueOrNull,
        const ReportSyncSummary(
          uploadedCount: 2,
          droppedCount: 1,
          purgedCount: 0,
          remainingCount: 0,
        ),
      );
      expect(remote.uploadedReports, <Report>[r1, r3]);
      expect((await repo.pendingCount()).valueOrNull, 0);
    },
  );

  test(
    'purges rows older than 7 days even when backend is unavailable',
    () async {
      final ReportRepositoryImpl offlineRepo = ReportRepositoryImpl(
        queue: queue,
        remote: null,
        getDeviceId: () => null,
        now: () => currentNow,
      );

      await offlineRepo.enqueue(
        makeReport(
          localId: 'stale-8d',
          createdAt: currentNow.subtract(const Duration(days: 8)),
        ),
      );
      await offlineRepo.enqueue(
        makeReport(
          localId: 'fresh-1d',
          createdAt: currentNow.subtract(const Duration(days: 1)),
        ),
      );

      final ReportResult<ReportSyncSummary> offlineSync = await offlineRepo
          .syncPending();
      expect(offlineSync.failureOrNull, isA<BackendUnavailableFailure>());
      final ReportError<ReportSyncSummary> error =
          offlineSync as ReportError<ReportSyncSummary>;
      expect(error.partialValue?.purgedCount, 1);
      expect(error.partialValue?.remainingCount, 1);
      expect((await offlineRepo.pendingCount()).valueOrNull, 1);
    },
  );

  test(
    'recovers missing deviceId via ensureSignedIn before uploading',
    () async {
      currentDeviceId = null;
      int signInCalls = 0;

      final ReportRepositoryImpl repo = buildRepo(
        ensureSignedIn: () async {
          signInCalls++;
          currentDeviceId = 'recovered-anon-uid';
          return const AuthSuccess(userId: 'recovered-anon-uid');
        },
      );

      await repo.enqueue(makeReport(localId: 'queued-offline'));
      final ReportResult<ReportSyncSummary> result = await repo.syncPending();

      expect(signInCalls, 1);
      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.uploadedCount, 1);
      expect(remote.uploadCalls.single.deviceId, 'recovered-anon-uid');
    },
  );
}
