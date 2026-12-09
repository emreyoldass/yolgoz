import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';

/// Data-layer contract for uploading queued reports to a remote backend.
abstract interface class ReportRemote {
  /// Uploads [reports] for [deviceId] to the remote backend.
  ///
  /// Implementations must never throw; errors are returned as [ReportError]
  /// wrapping a typed [Failure].
  Future<ReportResult<void>> uploadBatch({
    required String deviceId,
    required List<Report> reports,
  });
}
