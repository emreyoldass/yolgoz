import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/core/config/detection_config.dart';
import 'package:yolgoz/features/detection/data/activity_gate.dart';
import 'package:yolgoz/features/detection/data/detection_engine.dart';
import 'package:yolgoz/features/detection/data/detection_providers.dart';
import 'package:yolgoz/features/detection/data/detection_service_runner.dart';
import 'package:yolgoz/features/detection/data/gps_stream_source.dart';
import 'package:yolgoz/features/detection/data/sensor_stream_source.dart';
import 'package:yolgoz/features/detection/domain/accel_sample.dart';
import 'package:yolgoz/features/detection/domain/detected_hazard_event.dart';
import 'package:yolgoz/features/detection/domain/detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/data/report_providers.dart';
import 'package:yolgoz/features/report/domain/enqueue_report.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_repository.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';

final class _FakeSensorStreamSource implements SensorStreamSource {
  StreamController<AccelSample>? _controller;
  int listenCount = 0;
  int cancelCount = 0;
  Duration? lastSamplingPeriod;

  bool get hasListener => _controller?.hasListener ?? false;

  @override
  Stream<AccelSample> accelerometerStream({required Duration samplingPeriod}) {
    lastSamplingPeriod = samplingPeriod;
    final StreamController<AccelSample> controller =
        StreamController<AccelSample>(
          onListen: () {
            listenCount++;
          },
          onCancel: () {
            cancelCount++;
          },
        );
    _controller = controller;
    return controller.stream;
  }

  void emit(AccelSample sample) {
    final StreamController<AccelSample>? controller = _controller;
    if (controller != null && !controller.isClosed && controller.hasListener) {
      controller.add(sample);
    }
  }

  Future<void> close() async {
    await _controller?.close();
  }
}

final class _FakeGpsStreamSource implements GpsStreamSource {
  StreamController<GpsFix>? _controller;
  int listenCount = 0;
  int cancelCount = 0;

  bool get hasListener => _controller?.hasListener ?? false;

  @override
  Stream<GpsFix> positionStream() {
    final StreamController<GpsFix> controller = StreamController<GpsFix>(
      onListen: () {
        listenCount++;
      },
      onCancel: () {
        cancelCount++;
      },
    );
    _controller = controller;
    return controller.stream;
  }

  void emit(GpsFix fix) {
    final StreamController<GpsFix>? controller = _controller;
    if (controller != null && !controller.isClosed && controller.hasListener) {
      controller.add(fix);
    }
  }

  Future<void> close() async {
    await _controller?.close();
  }
}

final class _FakeReportRepository implements ReportRepository {
  final List<Report> enqueued = <Report>[];

  @override
  Future<ReportResult<Report>> enqueue(Report report) async {
    enqueued.add(report);
    return ReportSuccess<Report>(report);
  }

  @override
  Future<ReportResult<bool>> remove(String localId) async {
    final int before = enqueued.length;
    enqueued.removeWhere((Report r) => r.localId == localId);
    return ReportSuccess<bool>(enqueued.length < before);
  }

  @override
  Future<ReportResult<int>> pendingCount() async =>
      ReportSuccess<int>(enqueued.length);

  @override
  Future<ReportResult<ReportSyncSummary>> syncPending() async =>
      const ReportSuccess<ReportSyncSummary>(
        ReportSyncSummary(uploadedCount: 0, purgedCount: 0, remainingCount: 0),
      );
}

void _emitPotholeBurst(
  _FakeSensorStreamSource sensor,
  DateTime startTime, {
  int startOffsetMs = 0,
}) {
  // Steady 1g baseline followed by sharp downward drop and upward rebound.
  const List<(int, double)> profile = <(int, double)>[
    (0, 9.81),
    (20, 9.81),
    (40, 9.81),
    (60, 9.81),
    (80, 9.81),
    (100, 4.01),
    (160, 14.31),
    (200, 9.81),
  ];
  for (final (int offsetMs, double az) in profile) {
    sensor.emit(
      AccelSample(
        x: 0.0,
        y: 0.0,
        z: az,
        timestamp: startTime.add(
          Duration(milliseconds: startOffsetMs + offsetMs),
        ),
      ),
    );
  }
}

void _emitBumpBurst(
  _FakeSensorStreamSource sensor,
  DateTime startTime, {
  int startOffsetMs = 0,
}) {
  // Steady 1g baseline followed by upward climb spike and downward drop.
  const List<(int, double)> profile = <(int, double)>[
    (0, 9.81),
    (20, 9.81),
    (40, 9.81),
    (60, 9.81),
    (80, 9.81),
    (100, 14.51),
    (180, 5.61),
    (220, 9.81),
  ];
  for (final (int offsetMs, double az) in profile) {
    sensor.emit(
      AccelSample(
        x: 0.0,
        y: 0.0,
        z: az,
        timestamp: startTime.add(
          Duration(milliseconds: startOffsetMs + offsetMs),
        ),
      ),
    );
  }
}

Future<void> _flushEventQueue() async {
  await Future<void>.delayed(const Duration(milliseconds: 10));
}

void main() {
  final DateTime t0 = DateTime.utc(2026, 12, 9, 10, 0, 0);

  group('DetectionEngine', () {
    late _FakeSensorStreamSource sensor;
    late _FakeGpsStreamSource gps;
    late SpeedStationaryActivityGate gate;
    late _FakeReportRepository reportRepo;
    late EnqueueReport enqueueReport;
    late DetectionEngine engine;

    setUp(() {
      sensor = _FakeSensorStreamSource();
      gps = _FakeGpsStreamSource();
      gate = SpeedStationaryActivityGate(
        minSpeedKmh: DetectionConfig.defaults.minSpeedKmh,
        stationaryIdleWindow: const Duration(seconds: 10),
      );
      reportRepo = _FakeReportRepository();
      enqueueReport = EnqueueReport(reportRepo);
      engine = DetectionEngine(
        sensorSource: sensor,
        gpsSource: gps,
        activityGate: gate,
        enqueueReport: enqueueReport,
      );
    });

    tearDown(() async {
      await engine.dispose();
      await gate.dispose();
      await sensor.close();
      await gps.close();
    });

    test('enqueues pothole and speed bump end-to-end with source=sensor and emits detectedEventsStream', () async {
      final List<DetectedHazardEvent> detectedEvents = <DetectedHazardEvent>[];
      final StreamSubscription<DetectedHazardEvent> eventSub = engine
          .detectedEventsStream
          .listen(detectedEvents.add);
      addTearDown(eventSub.cancel);

      await engine.start();
      expect(engine.currentStatus, DetectionStatus.running);
      expect(sensor.lastSamplingPeriod, const Duration(milliseconds: 20));

      // Pothole at 45 km/h.
      gps.emit(
        GpsFix(
          latitude: 39.9208,
          longitude: 32.8541,
          speedKmh: 45.0,
          accuracyM: 6.0,
          timestamp: t0,
        ),
      );
      await _flushEventQueue();
      _emitPotholeBurst(sensor, t0);
      await _flushEventQueue();

      // Move > 10 m and > 2 s later for a speed bump at 30 km/h.
      final DateTime tBump = t0.add(const Duration(seconds: 5));
      gps.emit(
        GpsFix(
          latitude: 39.9218,
          longitude: 32.8551,
          speedKmh: 30.0,
          accuracyM: 8.0,
          timestamp: tBump,
        ),
      );
      await _flushEventQueue();
      _emitBumpBurst(sensor, tBump);
      await _flushEventQueue();

      expect(reportRepo.enqueued, hasLength(2));

      final Report pothole = reportRepo.enqueued[0];
      expect(pothole.type, HazardType.pothole);
      expect(pothole.source, ReportSource.sensor);
      expect(pothole.latitude, 39.9208);
      expect(pothole.longitude, 32.8541);
      expect(pothole.speedKmh, 45.0);
      expect(pothole.magnitude, isNotNull);
      expect(pothole.magnitude!, greaterThan(0.0));

      final Report bump = reportRepo.enqueued[1];
      expect(bump.type, HazardType.bump);
      expect(bump.source, ReportSource.sensor);
      expect(bump.latitude, 39.9218);
      expect(bump.longitude, 32.8551);
      expect(bump.speedKmh, 30.0);
      expect(bump.magnitude, isNotNull);
      expect(bump.magnitude!, greaterThan(0.0));

      expect(detectedEvents, hasLength(2));
      expect(detectedEvents[0].type, HazardType.pothole);
      expect(detectedEvents[0].latitude, 39.9208);
      expect(detectedEvents[0].longitude, 32.8541);
      expect(detectedEvents[1].type, HazardType.bump);
      expect(detectedEvents[1].latitude, 39.9218);
      expect(detectedEvents[1].longitude, 32.8551);
    });

    test(
      'pauses accelerometer when stationary and resumes at speed >= 15 km/h',
      () async {
        final List<DetectionStatus> statuses = <DetectionStatus>[];
        engine.statusStream.listen(statuses.add);

        await engine.start();
        expect(sensor.listenCount, 1);
        expect(sensor.hasListener, isTrue);

        // Stationary for >= 10 s idle window.
        gps.emit(
          GpsFix(
            latitude: 39.9208,
            longitude: 32.8541,
            speedKmh: 0.0,
            accuracyM: 5.0,
            timestamp: t0,
          ),
        );
        gps.emit(
          GpsFix(
            latitude: 39.9208,
            longitude: 32.8541,
            speedKmh: 0.0,
            accuracyM: 5.0,
            timestamp: t0.add(const Duration(seconds: 10)),
          ),
        );
        await _flushEventQueue();

        expect(engine.currentStatus, DetectionStatus.pausedStationary);
        expect(sensor.cancelCount, 1);
        expect(sensor.hasListener, isFalse);

        // Resume at >= 15 km/h.
        final DateTime tResume = t0.add(const Duration(seconds: 15));
        gps.emit(
          GpsFix(
            latitude: 39.9220,
            longitude: 32.8560,
            speedKmh: 25.0,
            accuracyM: 5.0,
            timestamp: tResume,
          ),
        );
        await _flushEventQueue();

        expect(engine.currentStatus, DetectionStatus.running);
        expect(sensor.listenCount, 2);
        expect(sensor.hasListener, isTrue);

        // Detections work again after resuming.
        _emitPotholeBurst(sensor, tResume);
        await _flushEventQueue();

        expect(reportRepo.enqueued, hasLength(1));
        expect(reportRepo.enqueued.first.type, HazardType.pothole);
        expect(statuses, <DetectionStatus>[
          DetectionStatus.running,
          DetectionStatus.pausedStationary,
          DetectionStatus.running,
        ]);
      },
    );

    test('drops events when GPS accuracy exceeds 25 m', () async {
      await engine.start();

      gps.emit(
        GpsFix(
          latitude: 39.9208,
          longitude: 32.8541,
          speedKmh: 40.0,
          accuracyM: 30.0,
          timestamp: t0,
        ),
      );
      await _flushEventQueue();
      _emitPotholeBurst(sensor, t0);
      await _flushEventQueue();

      expect(reportRepo.enqueued, isEmpty);
    });

    test(
      'cancels all streams cleanly on stop and start/stop are idempotent',
      () async {
        final List<DetectionStatus> statuses = <DetectionStatus>[];
        engine.statusStream.listen(statuses.add);

        await engine.start();
        await engine.start(); // Idempotent second start.

        expect(sensor.listenCount, 1);
        expect(gps.listenCount, 1);
        expect(engine.currentStatus, DetectionStatus.running);

        await engine.stop();
        await engine.stop(); // Idempotent second stop.

        expect(sensor.cancelCount, 1);
        expect(gps.cancelCount, 1);
        expect(sensor.hasListener, isFalse);
        expect(gps.hasListener, isFalse);
        expect(engine.currentStatus, DetectionStatus.stopped);

        await _flushEventQueue();
        expect(statuses, <DetectionStatus>[
          DetectionStatus.running,
          DetectionStatus.stopped,
        ]);
      },
    );

    test(
      'remains unsupported and does not subscribe when unsupported',
      () async {
        final DetectionEngine unsupportedEngine = DetectionEngine(
          sensorSource: sensor,
          gpsSource: gps,
          activityGate: gate,
          enqueueReport: enqueueReport,
          isSupported: false,
        );
        addTearDown(unsupportedEngine.dispose);

        expect(unsupportedEngine.currentStatus, DetectionStatus.unsupported);
        await unsupportedEngine.start();
        expect(unsupportedEngine.currentStatus, DetectionStatus.unsupported);
        expect(sensor.listenCount, 0);
        expect(gps.listenCount, 0);
      },
    );
  });

  group('detectionProviders', () {
    test(
      'wires DetectionRepository and DetectionStatus stream via Riverpod',
      () async {
        final _FakeSensorStreamSource sensor = _FakeSensorStreamSource();
        final _FakeGpsStreamSource gps = _FakeGpsStreamSource();
        final _FakeReportRepository reportRepo = _FakeReportRepository();
        final _FakeDetectionServiceRunner runner =
            _FakeDetectionServiceRunner();

        final ProviderContainer container = ProviderContainer(
          overrides: [
            sensorStreamSourceProvider.overrideWithValue(sensor),
            gpsStreamSourceProvider.overrideWithValue(gps),
            enqueueReportProvider.overrideWithValue(EnqueueReport(reportRepo)),
            detectionServiceRunnerProvider.overrideWithValue(runner),
          ],
        );
        addTearDown(() async {
          container.dispose();
          await runner.dispose();
          await sensor.close();
          await gps.close();
        });

        final DetectionRepository repo = container.read(
          detectionRepositoryProvider,
        );
        expect(repo.currentStatus, DetectionStatus.stopped);

        final List<AsyncValue<DetectionStatus>> states =
            <AsyncValue<DetectionStatus>>[];
        container.listen<AsyncValue<DetectionStatus>>(detectionStatusProvider, (
          AsyncValue<DetectionStatus>? _,
          AsyncValue<DetectionStatus> next,
        ) {
          states.add(next);
        }, fireImmediately: true);
        await _flushEventQueue();

        await repo.start();
        await _flushEventQueue();
        await repo.stop();
        await _flushEventQueue();

        expect(
          states.map((AsyncValue<DetectionStatus> v) => v.value).toList(),
          containsAllInOrder(<DetectionStatus>[
            DetectionStatus.stopped,
            DetectionStatus.running,
            DetectionStatus.stopped,
          ]),
        );
      },
    );
  });
}

final class _FakeDetectionServiceRunner implements DetectionServiceRunner {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _running = false;

  @override
  bool get isSupported => true;

  @override
  bool get isRunning => _running;

  @override
  Stream<bool> get isRunningStream => _controller.stream;

  @override
  Future<bool> start(DetectionNotificationConfig notification) async {
    _running = true;
    _controller.add(true);
    return true;
  }

  @override
  Future<void> stop() async {
    _running = false;
    _controller.add(false);
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}
