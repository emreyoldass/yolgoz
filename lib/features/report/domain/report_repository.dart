import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';

/// Pure Dart contract for offline-first hazard report storage and synchronization.
abstract interface class ReportRepository {
  /// Persists [report] in the local queue for later upload.
  Future<ReportResult<Report>> enqueue(Report report);

  /// Removes a pending report matching [localId] if not yet uploaded (for undo).
  ///
  /// Returns `true` if a row was removed, `false` if no matching row existed.
  Future<ReportResult<bool>> remove(String localId);

  /// Returns the count of pending reports currently in the local queue.
  Future<ReportResult<int>> pendingCount();

  /// Purges expired reports (> 7 days) and uploads pending batches to the backend.
  Future<ReportResult<ReportSyncSummary>> syncPending();
}
