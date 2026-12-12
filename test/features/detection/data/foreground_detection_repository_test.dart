import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/detection/data/detection_service_runner.dart';
import 'package:yolgoz/features/detection/data/foreground_detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detected_hazard_event.dart';
import 'package:yolgoz/features/detection/domain/detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

final class _FakeDetectionServiceRunner implements DetectionServiceRunner {
  _FakeDetectionServiceRunner({
    this.isSupported = true,
    this.startResult = true,
    this.throwOnStart = false,
    this._callLog,
  });

  final List<String>? _callLog;
  final StreamController<bool> _runningController =
      StreamController<bool>.broadcast();

  @override
  final bool isSupported;

  bool startResult;
  bool throwOnStart;
  bool _isRunning = false;
  int startCount = 0;
  int stopCount = 0;
  DetectionNotificationConfig? lastNotification;

  @override
  bool get isRunning => _isRunning;

  @override
  Stream<bool> get isRunningStream => _runningController.stream;

  @override
  Future<bool> start(DetectionNotificationConfig notification) async {
    startCount++;
    lastNotification = notification;
    _callLog?.add('runner.start');

    if (throwOnStart) {
      throw StateError('Simulated foreground service failure');
    }
    if (!isSupported || !startResult) {
      return false;
    }

    _isRunning = true;
    _runningController.add(true);
    return true;
  }

  @override
  Future<void> stop() async {
    stopCount++;
    _callLog?.add('runner.stop');
    if (_isRunning) {
      _isRunning = false;
      _runningController.add(false);
    }
  }

  @override
  Future<void> dispose() async {
    await _runningController.close();
  }
}

final class _FakeDetectionEngine implements DetectionRepository {
  _FakeDetectionEngine({
    DetectionStatus initialStatus = DetectionStatus.stopped,
    this.startStatus = DetectionStatus.running,
    this.throwOnStart = false,
    this._callLog,
  }) : _status = initialStatus;

  final List<String>? _callLog;
  final StreamController<DetectionStatus> _statusController =
      StreamController<DetectionStatus>.broadcast();
  final StreamController<DetectedHazardEvent> _detectedEventsController =
      StreamController<DetectedHazardEvent>.broadcast();

  DetectionStatus _status;
  DetectionStatus startStatus;
  bool throwOnStart;
  int startCount = 0;
  int stopCount = 0;

  @override
  DetectionStatus get currentStatus => _status;

  @override
  Stream<DetectionStatus> get statusStream => _statusController.stream;

  @override
  Stream<DetectedHazardEvent> get detectedEventsStream =>
      _detectedEventsController.stream;

  @override
  Future<void> start() async {
    startCount++;
    _callLog?.add('engine.start');
    if (throwOnStart) {
      throw StateError('Simulated engine start failure');
    }
    _setStatus(startStatus);
  }

  @override
  Future<void> stop() async {
    stopCount++;
    _callLog?.add('engine.stop');
    _setStatus(DetectionStatus.stopped);
  }

  void emitStatus(DetectionStatus status) => _setStatus(status);

  void emitDetectedEvent(DetectedHazardEvent event) {
    if (!_detectedEventsController.isClosed) {
      _detectedEventsController.add(event);
    }
  }

  Future<void> dispose() async {
    await _detectedEventsController.close();
    await _statusController.close();
  }

  void _setStatus(DetectionStatus next) {
    if (_status == next || _statusController.isClosed) {
      return;
    }
    _status = next;
    _statusController.add(next);
  }
}

Future<void> _flushEventQueue() => Future<void>.delayed(Duration.zero);

void main() {
  group('ForegroundDetectionRepository', () {
    test(
      'starts foreground service before engine and stops engine before service',
      () async {
        final List<String> callLog = <String>[];
        final _FakeDetectionServiceRunner runner = _FakeDetectionServiceRunner(
          callLog: callLog,
        );
        final _FakeDetectionEngine engine = _FakeDetectionEngine(
          callLog: callLog,
        );
        final ForegroundDetectionRepository repository =
            ForegroundDetectionRepository(engine: engine, runner: runner);
        addTearDown(() async {
          await repository.dispose();
          await runner.dispose();
          await engine.dispose();
        });

        final List<DetectionStatus> statuses = <DetectionStatus>[];
        final StreamSubscription<DetectionStatus> sub = repository.statusStream
            .listen(statuses.add);
        addTearDown(sub.cancel);

        expect(repository.isSupported, isTrue);
        expect(repository.currentStatus, DetectionStatus.stopped);

        await repository.start();
        expect(repository.currentStatus, DetectionStatus.running);
        expect(runner.isRunning, isTrue);

        await repository.stop();
        expect(repository.currentStatus, DetectionStatus.stopped);
        expect(runner.isRunning, isFalse);

        await _flushEventQueue();
        expect(callLog, <String>[
          'runner.start',
          'engine.start',
          'engine.stop',
          'runner.stop',
        ]);
        expect(statuses, <DetectionStatus>[
          DetectionStatus.running,
          DetectionStatus.stopped,
        ]);
      },
    );

    test('passes custom notification config cleanly to runner', () async {
      const DetectionNotificationConfig customNotification =
          DetectionNotificationConfig(
            title: 'YolGöz',
            text: 'Yol yüzeyi arka planda taranıyor',
            channelName: 'YolGöz Algılama',
            channelDescription: 'Arka plan algılama bildirimi',
          );
      final _FakeDetectionServiceRunner runner = _FakeDetectionServiceRunner();
      final _FakeDetectionEngine engine = _FakeDetectionEngine();
      final ForegroundDetectionRepository repository =
          ForegroundDetectionRepository(engine: engine, runner: runner);
      addTearDown(() async {
        await repository.dispose();
        await runner.dispose();
        await engine.dispose();
      });

      await repository.startWithNotification(customNotification);

      expect(runner.lastNotification, customNotification);
      expect(runner.startCount, 1);
      expect(engine.startCount, 1);
    });

    test('double-start and double-stop are idempotent', () async {
      final _FakeDetectionServiceRunner runner = _FakeDetectionServiceRunner();
      final _FakeDetectionEngine engine = _FakeDetectionEngine();
      final ForegroundDetectionRepository repository =
          ForegroundDetectionRepository(engine: engine, runner: runner);
      addTearDown(() async {
        await repository.dispose();
        await runner.dispose();
        await engine.dispose();
      });

      await repository.start();
      await repository.start();
      expect(runner.startCount, 1);
      expect(engine.startCount, 1);

      await repository.stop();
      await repository.stop();
      expect(engine.stopCount, 1);
      expect(runner.stopCount, 1);
    });

    test(
      'does not start engine when foreground service returns false',
      () async {
        final _FakeDetectionServiceRunner runner = _FakeDetectionServiceRunner(
          startResult: false,
        );
        final _FakeDetectionEngine engine = _FakeDetectionEngine();
        final ForegroundDetectionRepository repository =
            ForegroundDetectionRepository(engine: engine, runner: runner);
        addTearDown(() async {
          await repository.dispose();
          await runner.dispose();
          await engine.dispose();
        });

        await repository.start();

        expect(runner.startCount, 1);
        expect(engine.startCount, 0);
        expect(runner.isRunning, isFalse);
        expect(repository.currentStatus, DetectionStatus.stopped);
      },
    );

    test('stops foreground service and returns to stopped when engine start throws', () async {
      final _FakeDetectionServiceRunner runner = _FakeDetectionServiceRunner();
      final _FakeDetectionEngine engine = _FakeDetectionEngine(
        throwOnStart: true,
      );
      final ForegroundDetectionRepository repository =
          ForegroundDetectionRepository(engine: engine, runner: runner);
      addTearDown(() async {
        await repository.dispose();
        await runner.dispose();
        await engine.dispose();
      });

      await expectLater(repository.start(), throwsStateError);

      expect(runner.startCount, 1);
      expect(engine.startCount, 1);
      expect(runner.stopCount, 1);
      expect(runner.isRunning, isFalse);
      expect(repository.currentStatus, DetectionStatus.stopped);

      // Subsequent start succeeds once error condition is cleared.
      engine.throwOnStart = false;
      await repository.start();
      expect(repository.currentStatus, DetectionStatus.running);
      expect(runner.isRunning, isTrue);
    });

    test('remains stopped and rethrows when runner start throws', () async {
      final _FakeDetectionServiceRunner runner = _FakeDetectionServiceRunner(
        throwOnStart: true,
      );
      final _FakeDetectionEngine engine = _FakeDetectionEngine();
      final ForegroundDetectionRepository repository =
          ForegroundDetectionRepository(engine: engine, runner: runner);
      addTearDown(() async {
        await repository.dispose();
        await runner.dispose();
        await engine.dispose();
      });

      await expectLater(repository.start(), throwsStateError);

      expect(runner.startCount, 1);
      expect(engine.startCount, 0);
      expect(repository.currentStatus, DetectionStatus.stopped);
    });

    test('returns unsupported and never touches runner or engine on unsupported platform', () async {
      final _FakeDetectionServiceRunner runner = _FakeDetectionServiceRunner(
        isSupported: false,
      );
      final _FakeDetectionEngine engine = _FakeDetectionEngine();
      final ForegroundDetectionRepository repository =
          ForegroundDetectionRepository(engine: engine, runner: runner);
      addTearDown(() async {
        await repository.dispose();
        await runner.dispose();
        await engine.dispose();
      });

      expect(repository.isSupported, isFalse);
      expect(repository.currentStatus, DetectionStatus.unsupported);

      await repository.start();
      await repository.stop();

      expect(repository.currentStatus, DetectionStatus.unsupported);
      expect(runner.startCount, 0);
      expect(runner.stopCount, 0);
      expect(engine.startCount, 0);
      expect(engine.stopCount, 0);
    });

    test('forwards intermediate engine status transitions such as pausedStationary', () async {
      final _FakeDetectionServiceRunner runner = _FakeDetectionServiceRunner();
      final _FakeDetectionEngine engine = _FakeDetectionEngine(
        startStatus: DetectionStatus.pausedStationary,
      );
      final ForegroundDetectionRepository repository =
          ForegroundDetectionRepository(engine: engine, runner: runner);
      addTearDown(() async {
        await repository.dispose();
        await runner.dispose();
        await engine.dispose();
      });

      final List<DetectionStatus> statuses = <DetectionStatus>[];
      final StreamSubscription<DetectionStatus> sub = repository.statusStream
          .listen(statuses.add);
      addTearDown(sub.cancel);

      await repository.start();
      engine.emitStatus(DetectionStatus.running);
      engine.emitStatus(DetectionStatus.pausedStationary);
      await repository.stop();
      await _flushEventQueue();

      expect(statuses, <DetectionStatus>[
        DetectionStatus.pausedStationary,
        DetectionStatus.running,
        DetectionStatus.pausedStationary,
        DetectionStatus.stopped,
      ]);
    });

    test('forwards detectedEventsStream from underlying engine', () async {
      final _FakeDetectionServiceRunner runner = _FakeDetectionServiceRunner();
      final _FakeDetectionEngine engine = _FakeDetectionEngine();
      final ForegroundDetectionRepository repository =
          ForegroundDetectionRepository(engine: engine, runner: runner);
      addTearDown(() async {
        await repository.dispose();
        await runner.dispose();
        await engine.dispose();
      });

      final List<DetectedHazardEvent> received = <DetectedHazardEvent>[];
      final StreamSubscription<DetectedHazardEvent> sub = repository
          .detectedEventsStream
          .listen(received.add);
      addTearDown(sub.cancel);

      final DetectedHazardEvent event = DetectedHazardEvent(
        type: HazardType.pothole,
        magnitude: 7.4,
        speedKmh: 42.0,
        latitude: 41.0082,
        longitude: 28.9784,
        accuracyM: 6.0,
        timestamp: DateTime.utc(2026, 12, 12, 12, 0),
      );
      engine.emitDetectedEvent(event);
      await _flushEventQueue();

      expect(received, <DetectedHazardEvent>[event]);
    });
  });

  group('ForegroundTaskDetectionRunner', () {
    test('gracefully no-ops when unsupported', () async {
      final ForegroundTaskDetectionRunner runner =
          ForegroundTaskDetectionRunner(isSupported: false);
      addTearDown(runner.dispose);

      expect(runner.isSupported, isFalse);
      expect(runner.isRunning, isFalse);

      final bool started = await runner.start(
        DetectionNotificationConfig.fallback,
      );
      expect(started, isFalse);
      expect(runner.isRunning, isFalse);

      await runner.stop();
      expect(runner.isRunning, isFalse);
    });
  });
}
