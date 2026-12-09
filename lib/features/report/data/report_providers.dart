import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/features/report/data/report_remote.dart';
import 'package:yolgoz/features/report/data/report_repository_impl.dart';
import 'package:yolgoz/features/report/data/report_sync_service.dart';
import 'package:yolgoz/features/report/data/sqflite_report_queue.dart';
import 'package:yolgoz/features/report/data/supabase_report_remote.dart';
import 'package:yolgoz/features/report/domain/enqueue_report.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_repository.dart';

/// Provides the local single-table SQLite queue for pending reports.
final Provider<SqfliteReportQueue> reportQueueProvider =
    Provider<SqfliteReportQueue>((Ref ref) {
      final SqfliteReportQueue queue = SqfliteReportQueue();
      ref.onDispose(() {
        unawaited(queue.close());
      });
      return queue;
    });

/// Provides the remote report uploader, or `null` when Supabase is unavailable.
final Provider<ReportRemote?> reportRemoteProvider = Provider<ReportRemote?>((
  Ref ref,
) {
  final SupabaseClient? client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return null;
  }
  return SupabaseReportRemote(client);
});

/// Provides the offline-first [ReportRepository] wired to SQLite and Supabase.
final Provider<ReportRepository> reportRepositoryProvider =
    Provider<ReportRepository>((Ref ref) {
      final SqfliteReportQueue queue = ref.watch(reportQueueProvider);
      final ReportRemote? remote = ref.watch(reportRemoteProvider);
      final AuthRepository authRepository = ref.watch(authRepositoryProvider);

      bool disposed = false;
      ref.onDispose(() {
        disposed = true;
      });

      return ReportRepositoryImpl(
        queue: queue,
        remote: remote,
        getDeviceId: () => disposed ? null : ref.read(deviceIdProvider),
        ensureSignedIn: authRepository.ensureSignedIn,
      );
    });

/// Provides the background [ReportSyncService] that syncs on start, enqueue, and retry.
final Provider<ReportSyncService> reportSyncServiceProvider =
    Provider<ReportSyncService>((Ref ref) {
      final ReportRepository repository = ref.watch(reportRepositoryProvider);
      final ReportSyncService service = ReportSyncService(repository);

      ref.listen<String?>(deviceIdProvider, (String? previous, String? next) {
        if ((previous == null || previous.isEmpty) &&
            next != null &&
            next.isNotEmpty) {
          unawaited(service.syncNow());
        }
      });

      ref.onDispose(() {
        unawaited(service.dispose());
      });

      unawaited(service.start());
      return service;
    });

/// Exposes reactive [ReportSyncState] updates for UI status indicators or tests.
final StreamProvider<ReportSyncState> reportSyncStateProvider =
    StreamProvider<ReportSyncState>((Ref ref) async* {
      final ReportSyncService service = ref.watch(reportSyncServiceProvider);
      yield service.state;
      yield* service.stateChanges;
    });

/// Provides the [EnqueueReport] use case wired to trigger synchronization on enqueue.
final Provider<EnqueueReport> enqueueReportProvider = Provider<EnqueueReport>((
  Ref ref,
) {
  final ReportRepository repository = ref.watch(reportRepositoryProvider);
  final ReportSyncService syncService = ref.watch(reportSyncServiceProvider);
  return EnqueueReport(
    repository,
    onEnqueued: (Report _) => syncService.onReportEnqueued(),
  );
});
