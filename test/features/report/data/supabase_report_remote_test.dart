import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/data/supabase_report_remote.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';

void main() {
  Report makeReport({
    String localId = 'id-1',
    HazardType type = HazardType.pothole,
    ReportSource source = ReportSource.manual,
    double latitude = 41.0082,
    double longitude = 28.9784,
    double? magnitude,
    double? speedKmh,
  }) {
    return Report(
      localId: localId,
      type: type,
      source: source,
      latitude: latitude,
      longitude: longitude,
      magnitude: magnitude,
      speedKmh: speedKmh,
      createdAt: DateTime.utc(2026, 12, 9, 10, 0),
    );
  }

  test('serializes WKT POINT(lng lat) and optional columns cleanly', () async {
    List<Map<String, Object?>>? capturedRows;
    final SupabaseReportRemote remote = SupabaseReportRemote.withInserter((
      List<Map<String, Object?>> rows,
    ) async {
      capturedRows = rows;
    });

    final Report manual = makeReport(
      localId: 'm1',
      type: HazardType.pothole,
      source: ReportSource.manual,
      latitude: 39.9208,
      longitude: 32.8541,
    );
    final Report sensor = makeReport(
      localId: 's1',
      type: HazardType.bump,
      source: ReportSource.sensor,
      latitude: 41.0151,
      longitude: 28.9795,
      magnitude: 2.1,
      speedKmh: 55.0,
    );

    final ReportResult<void> manualOnly = await remote.uploadBatch(
      deviceId: 'device-123',
      reports: <Report>[manual],
    );
    expect(manualOnly.isSuccess, isTrue);
    expect(capturedRows, <Map<String, Object?>>[
      <String, Object?>{
        'device_id': 'device-123',
        'type': 'pothole',
        'source': 'manual',
        'geom': 'POINT(32.8541 39.9208)',
      },
    ]);

    final ReportResult<void> mixedBatch = await remote.uploadBatch(
      deviceId: 'device-123',
      reports: <Report>[manual, sensor],
    );
    expect(mixedBatch.isSuccess, isTrue);
    expect(capturedRows, <Map<String, Object?>>[
      <String, Object?>{
        'device_id': 'device-123',
        'type': 'pothole',
        'source': 'manual',
        'geom': 'POINT(32.8541 39.9208)',
        'magnitude': null,
        'speed_kmh': null,
      },
      <String, Object?>{
        'device_id': 'device-123',
        'type': 'bump',
        'source': 'sensor',
        'geom': 'POINT(28.9795 41.0151)',
        'magnitude': 2.1,
        'speed_kmh': 55.0,
      },
    ]);
  });

  test(
    'skips insert call when batch is empty and guards empty deviceId',
    () async {
      int calls = 0;
      final SupabaseReportRemote remote = SupabaseReportRemote.withInserter((
        List<Map<String, Object?>> _,
      ) async {
        calls++;
      });

      final ReportResult<void> emptyResult = await remote.uploadBatch(
        deviceId: 'device-123',
        reports: const <Report>[],
      );
      expect(emptyResult.isSuccess, isTrue);
      expect(calls, 0);

      final ReportResult<void> missingDevice = await remote.uploadBatch(
        deviceId: ' ',
        reports: <Report>[makeReport()],
      );
      expect(missingDevice.failureOrNull, isA<AuthFailure>());
      expect(calls, 0);
    },
  );

  test(
    'maps P0001 and 23514 PostgrestExceptions to ServerRejectionFailure',
    () async {
      Object? nextError;
      final SupabaseReportRemote remote = SupabaseReportRemote.withInserter((
        List<Map<String, Object?>> _,
      ) async {
        throw nextError!;
      });

      nextError = const PostgrestException(
        message: 'rate_limit_exceeded',
        code: 'P0001',
      );
      final Failure? rateLimit = (await remote.uploadBatch(
        deviceId: 'device-1',
        reports: <Report>[makeReport()],
      )).failureOrNull;
      expect(rateLimit, isA<ServerRejectionFailure>());
      expect((rateLimit as ServerRejectionFailure).code, 'P0001');

      nextError = const PostgrestException(
        message: 'duplicate_report',
        code: 'P0001',
      );
      final Failure? duplicate = (await remote.uploadBatch(
        deviceId: 'device-1',
        reports: <Report>[makeReport()],
      )).failureOrNull;
      expect(duplicate, isA<ServerRejectionFailure>());
      expect((duplicate as ServerRejectionFailure).code, 'P0001');

      nextError = const PostgrestException(
        message: 'new row violates check constraint "reports_speed_kmh_check"',
        code: '23514',
      );
      final Failure? checkConstraint = (await remote.uploadBatch(
        deviceId: 'device-1',
        reports: <Report>[makeReport()],
      )).failureOrNull;
      expect(checkConstraint, isA<ServerRejectionFailure>());
      expect((checkConstraint as ServerRejectionFailure).code, '23514');
    },
  );

  test('maps auth and transient network errors appropriately', () async {
    Object? nextError;
    final SupabaseReportRemote remote = SupabaseReportRemote.withInserter((
      List<Map<String, Object?>> _,
    ) async {
      throw nextError!;
    });

    for (final Object authErr in <Object>[
      const PostgrestException(message: 'RLS denied', code: '42501'),
      const PostgrestException(message: 'JWT expired', code: 'PGRST301'),
      const PostgrestException(message: 'Unauthorized', code: '401'),
      const AuthException('Session expired'),
    ]) {
      nextError = authErr;
      final Failure? failure = (await remote.uploadBatch(
        deviceId: 'device-1',
        reports: <Report>[makeReport()],
      )).failureOrNull;
      expect(failure, isA<AuthFailure>());
    }

    for (final Object netErr in <Object>[
      const PostgrestException(message: 'Service unavailable', code: '503'),
      const PostgrestException(message: 'Gateway rate limit', code: '429'),
      const PostgrestException(message: 'Statement timeout', code: '57014'),
      const SocketException('Failed host lookup'),
      const HttpException('Connection reset'),
      TimeoutException('Request timed out'),
      RequestAbortedException(Uri.parse('https://example.supabase.co')),
    ]) {
      nextError = netErr;
      final Failure? failure = (await remote.uploadBatch(
        deviceId: 'device-1',
        reports: <Report>[makeReport()],
      )).failureOrNull;
      expect(failure, isA<NetworkFailure>());
    }
  });
}
