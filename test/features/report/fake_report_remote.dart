import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/report/data/report_remote.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';

/// In-memory fake [ReportRemote] for testing report sync behavior.
final class FakeReportRemote implements ReportRemote {
  final List<({String deviceId, List<Report> reports})> uploadCalls =
      <({String deviceId, List<Report> reports})>[];

  final List<Report> uploadedReports = <Report>[];

  /// Optional global failure returned for every [uploadBatch] call.
  Failure? nextFailure;

  /// Optional per-`localId` failures (checked across all items in a batch).
  final Map<String, Failure> failuresByLocalId = <String, Failure>{};

  @override
  Future<ReportResult<void>> uploadBatch({
    required String deviceId,
    required List<Report> reports,
  }) async {
    uploadCalls.add((
      deviceId: deviceId,
      reports: List<Report>.unmodifiable(reports),
    ));

    final Failure? globalFailure = nextFailure;
    if (globalFailure != null) {
      return ReportError<void>(globalFailure);
    }

    for (final Report report in reports) {
      final Failure? itemFailure = failuresByLocalId[report.localId];
      if (itemFailure != null) {
        return ReportError<void>(itemFailure);
      }
    }

    uploadedReports.addAll(reports);
    return const ReportSuccess<void>(null);
  }
}
