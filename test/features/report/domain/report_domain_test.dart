import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/domain/enqueue_report.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_repository.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';

final class _FakeReportRepository implements ReportRepository {
  final List<Report> enqueued = <Report>[];
  Failure? enqueueFailure;

  @override
  Future<ReportResult<Report>> enqueue(Report report) async {
    final Failure? failure = enqueueFailure;
    if (failure != null) {
      return ReportError<Report>(failure);
    }
    enqueued.add(report);
    return ReportSuccess<Report>(report);
  }

  @override
  Future<ReportResult<int>> pendingCount() async =>
      ReportSuccess<int>(enqueued.length);

  @override
  Future<ReportResult<bool>> remove(String localId) async {
    final int before = enqueued.length;
    enqueued.removeWhere((Report r) => r.localId == localId);
    return ReportSuccess<bool>(enqueued.length < before);
  }

  @override
  Future<ReportResult<ReportSyncSummary>> syncPending() async =>
      const ReportSuccess<ReportSyncSummary>(ReportSyncSummary());
}

void main() {
  test('HazardType and ReportSource parse canonical wire values', () {
    expect(HazardType.pothole.wireValue, 'pothole');
    expect(HazardType.bump.wireValue, 'bump');
    expect(HazardType.tryParse('pothole'), HazardType.pothole);
    expect(HazardType.tryParse('bump'), HazardType.bump);
    expect(HazardType.tryParse('unknown'), isNull);

    expect(ReportSource.sensor.wireValue, 'sensor');
    expect(ReportSource.manual.wireValue, 'manual');
    expect(ReportSource.tryParse('sensor'), ReportSource.sensor);
    expect(ReportSource.tryParse('manual'), ReportSource.manual);
    expect(ReportSource.tryParse('other'), isNull);
  });

  test('Report equality, copyWith, and coordinate-free toString', () {
    final DateTime created = DateTime.utc(2026, 12, 9, 12, 30, 0, 0, 123);
    final Report report = Report(
      localId: 'rep-1',
      type: HazardType.pothole,
      source: ReportSource.manual,
      latitude: 41.0082,
      longitude: 28.9784,
      magnitude: 1.8,
      speedKmh: 42.5,
      createdAt: created,
    );

    final Report sameLocalTime = Report(
      localId: 'rep-1',
      type: HazardType.pothole,
      source: ReportSource.manual,
      latitude: 41.0082,
      longitude: 28.9784,
      magnitude: 1.8,
      speedKmh: 42.5,
      createdAt: created.toLocal(),
    );

    expect(report, equals(sameLocalTime));
    expect(report.hashCode, equals(sameLocalTime.hashCode));
    expect(report.validate(), isNull);

    final Report updated = report.copyWith(magnitude: null, speedKmh: null);
    expect(updated.magnitude, isNull);
    expect(updated.speedKmh, isNull);

    // Privacy: coordinates must never appear in toString().
    final String text = report.toString();
    expect(text, contains('rep-1'));
    expect(text, isNot(contains('41.0082')));
    expect(text, isNot(contains('28.9784')));
  });

  test('Report.validate enforces bounds without exposing coordinates', () {
    final DateTime now = DateTime.utc(2026, 12, 9);
    Report make({
      String localId = 'id-1',
      double lat = 39.9,
      double lng = 32.8,
      double? magnitude,
      double? speedKmh,
    }) {
      return Report(
        localId: localId,
        type: HazardType.bump,
        source: ReportSource.sensor,
        latitude: lat,
        longitude: lng,
        magnitude: magnitude,
        speedKmh: speedKmh,
        createdAt: now,
      );
    }

    expect(
      make(lat: -90, lng: -180, magnitude: 0, speedKmh: 0).validate(),
      isNull,
    );
    expect(make(lat: 90, lng: 180, speedKmh: 250).validate(), isNull);

    expect(make(localId: '  ').validate(), isA<ValidationFailure>());
    expect(make(lat: -90.1).validate(), isA<ValidationFailure>());
    expect(make(lat: 90.1).validate(), isA<ValidationFailure>());
    expect(make(lat: double.nan).validate(), isA<ValidationFailure>());
    expect(make(lng: -180.1).validate(), isA<ValidationFailure>());
    expect(make(lng: 180.1).validate(), isA<ValidationFailure>());
    expect(make(lng: double.infinity).validate(), isA<ValidationFailure>());
    expect(make(magnitude: -0.01).validate(), isA<ValidationFailure>());
    expect(make(speedKmh: -1).validate(), isA<ValidationFailure>());
    expect(make(speedKmh: 250.1).validate(), isA<ValidationFailure>());

    final ValidationFailure badLat = make(lat: 95.1234).validate()!;
    expect(badLat.message, isNot(contains('95.1234')));
  });

  test(
    'EnqueueReport builds valid Report and triggers onEnqueued on success',
    () async {
      final _FakeReportRepository repository = _FakeReportRepository();
      final List<Report> notified = <Report>[];
      final DateTime fixedNow = DateTime.utc(2026, 12, 9, 8, 0);

      final EnqueueReport useCase = EnqueueReport(
        repository,
        onEnqueued: notified.add,
        generateLocalId: () => 'generated-uuid-1',
        now: () => fixedNow,
      );

      final ReportResult<Report> result = await useCase(
        type: HazardType.pothole,
        source: ReportSource.manual,
        latitude: 41.0,
        longitude: 29.0,
      );

      expect(result.isSuccess, isTrue);
      final Report saved = result.valueOrNull!;
      expect(saved.localId, 'generated-uuid-1');
      expect(saved.createdAt, fixedNow);
      expect(repository.enqueued, <Report>[saved]);
      expect(notified, <Report>[saved]);
    },
  );

  test(
    'EnqueueReport rejects invalid input without writing or triggering sync',
    () async {
      final _FakeReportRepository repository = _FakeReportRepository();
      bool notified = false;
      final EnqueueReport useCase = EnqueueReport(
        repository,
        onEnqueued: (Report _) => notified = true,
      );

      final ReportResult<Report> result = await useCase(
        type: HazardType.bump,
        source: ReportSource.sensor,
        latitude: 91.0,
        longitude: 29.0,
      );

      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(repository.enqueued, isEmpty);
      expect(notified, isFalse);
    },
  );

  test(
    'EnqueueReport does not trigger onEnqueued when storage fails',
    () async {
      final _FakeReportRepository repository = _FakeReportRepository()
        ..enqueueFailure = const StorageFailure('disk full');
      bool notified = false;
      final EnqueueReport useCase = EnqueueReport(
        repository,
        onEnqueued: (Report _) => notified = true,
      );

      final ReportResult<Report> result = await useCase(
        type: HazardType.pothole,
        source: ReportSource.manual,
        latitude: 41.0,
        longitude: 29.0,
      );

      expect(result.failureOrNull, isA<StorageFailure>());
      expect(notified, isFalse);
    },
  );
}
