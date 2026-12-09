import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/report/data/report_remote.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';

/// Callback that inserts serialized rows into `public.reports`.
typedef ReportsInsertCallback = Future<void> Function(
  List<Map<String, Object?>> rows,
);

/// [ReportRemote] implementation backed by Supabase PostgREST (`public.reports`).
final class SupabaseReportRemote implements ReportRemote {
  /// Creates a [SupabaseReportRemote] backed by [_client].
  SupabaseReportRemote(SupabaseClient client)
    : _insertRows = ((List<Map<String, Object?>> rows) async {
        // Clients have INSERT-only privileges on public.reports (no .select()).
        await client.from(reportsTable).insert(rows);
      });

  /// Creates a [SupabaseReportRemote] with an injectable insert callback for testing.
  SupabaseReportRemote.withInserter(this._insertRows);

  /// Target Supabase table name.
  static const String reportsTable = 'reports';

  final ReportsInsertCallback _insertRows;

  /// Converts [reports] into PostgREST insert payloads for `public.reports`.
  ///
  /// Formats `geom` as PostGIS WKT `POINT(longitude latitude)` and keeps keys
  /// uniform across the batch when optional fields are present on some items.
  static List<Map<String, Object?>> toInsertRows(
    List<Report> reports, {
    required String deviceId,
  }) {
    final bool includeMagnitude = reports.any(
      (Report report) => report.magnitude != null,
    );
    final bool includeSpeed = reports.any(
      (Report report) => report.speedKmh != null,
    );

    return List<Map<String, Object?>>.generate(reports.length, (int index) {
      final Report report = reports[index];
      return <String, Object?>{
        'device_id': deviceId,
        'type': report.type.wireValue,
        'source': report.source.wireValue,
        'geom': 'POINT(${report.longitude} ${report.latitude})',
        if (includeMagnitude) 'magnitude': report.magnitude,
        if (includeSpeed) 'speed_kmh': report.speedKmh,
      };
    }, growable: false);
  }

  @override
  Future<ReportResult<void>> uploadBatch({
    required String deviceId,
    required List<Report> reports,
  }) async {
    if (reports.isEmpty) {
      return const ReportSuccess<void>(null);
    }
    if (deviceId.trim().isEmpty) {
      return const ReportError<void>(
        AuthFailure(
          'Cannot upload reports without an authenticated device ID.',
        ),
      );
    }

    final List<Map<String, Object?>> rows = toInsertRows(
      reports,
      deviceId: deviceId,
    );
    try {
      await _insertRows(rows);
      return const ReportSuccess<void>(null);
    } catch (error) {
      return ReportError<void>(_mapException(error));
    }
  }

  static Failure _mapException(Object error) {
    if (error is PostgrestException) {
      final String? code = error.code;
      if (code == 'P0001' || code == '23514') {
        return ServerRejectionFailure(error.message, code: code, cause: error);
      }
      if (code == '42501' ||
          code == '401' ||
          code == '403' ||
          (code != null && code.startsWith('PGRST3'))) {
        return AuthFailure(error.message, cause: error);
      }
      final int? numericCode = int.tryParse(code ?? '');
      if (code == '57014' ||
          code == '429' ||
          (numericCode != null && numericCode >= 500)) {
        return NetworkFailure(error.message, cause: error);
      }
      return UnexpectedFailure(error.message, cause: error);
    }
    if (error is AuthException) {
      return AuthFailure(error.message, cause: error);
    }
    if (error is SocketException ||
        error is HttpException ||
        error is TimeoutException ||
        error is RequestAbortedException ||
        error is IOException ||
        error.runtimeType.toString() == 'ClientException') {
      return NetworkFailure(
        'Network error while uploading reports.',
        cause: error,
      );
    }
    return UnexpectedFailure(
      'Unexpected error while uploading reports.',
      cause: error,
    );
  }
}
