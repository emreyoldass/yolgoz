import 'dart:async';

import 'package:yolgoz/features/detection/data/detection_service_runner.dart';
import 'package:yolgoz/features/detection/domain/detected_hazard_event.dart';
import 'package:yolgoz/features/detection/domain/detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';

/// [DetectionRepository] that coordinates a [DetectionServiceRunner] with
/// a detection engine so sensor/GPS detection stays alive in the background.
///
/// On platforms where the foreground service is not supported, [currentStatus]
/// remains [DetectionStatus.unsupported] and all lifecycle calls are no-ops.
final class ForegroundDetectionRepository implements DetectionRepository {
  /// Creates a [ForegroundDetectionRepository].
  ForegroundDetectionRepository({
    required DetectionRepository engine,
    required DetectionServiceRunner runner,
    this._defaultNotification = DetectionNotificationConfig.fallback,
  }) : _engine = engine,
       _runner = runner,
       _isSupported =
           runner.isSupported &&
           engine.currentStatus != DetectionStatus.unsupported,
       _status =
           (runner.isSupported &&
               engine.currentStatus != DetectionStatus.unsupported)
           ? engine.currentStatus
           : DetectionStatus.unsupported {
    if (_isSupported) {
      _engineStatusSubscription = _engine.statusStream.listen(_handleStatus);
      _engineDetectedEventsSubscription = _engine.detectedEventsStream.listen(
        _handleDetectedEvent,
      );
    }
  }

  final DetectionRepository _engine;
  final DetectionServiceRunner _runner;
  final DetectionNotificationConfig _defaultNotification;
  final bool _isSupported;

  final StreamController<DetectionStatus> _statusController =
      StreamController<DetectionStatus>.broadcast();
  final StreamController<DetectedHazardEvent> _detectedEventsController =
      StreamController<DetectedHazardEvent>.broadcast();

  StreamSubscription<DetectionStatus>? _engineStatusSubscription;
  StreamSubscription<DetectedHazardEvent>? _engineDetectedEventsSubscription;
  DetectionStatus _status;
  bool _started = false;
  bool _starting = false;
  bool _disposed = false;

  /// Whether automatic background detection is supported on this platform.
  bool get isSupported => _isSupported;

  @override
  DetectionStatus get currentStatus => _status;

  @override
  Stream<DetectionStatus> get statusStream => _statusController.stream;

  @override
  Stream<DetectedHazardEvent> get detectedEventsStream =>
      _detectedEventsController.stream;

  @override
  Future<void> start() => startWithNotification(_defaultNotification);

  /// Starts the foreground service with [notification] and then starts the
  /// underlying detection engine.
  ///
  /// Idempotent if already started or currently starting. If starting the
  /// engine fails, the foreground service is stopped cleanly and status
  /// returns to [DetectionStatus.stopped].
  Future<void> startWithNotification(
    DetectionNotificationConfig notification,
  ) async {
    if (_disposed || !_isSupported || _started || _starting) {
      return;
    }

    _starting = true;
    try {
      final bool serviceStarted;
      try {
        serviceStarted = await _runner.start(notification);
      } catch (_) {
        _setStatus(DetectionStatus.stopped);
        rethrow;
      }

      if (!serviceStarted) {
        _setStatus(DetectionStatus.stopped);
        return;
      }

      try {
        await _engine.start();
      } catch (_) {
        await _runner.stop();
        _setStatus(DetectionStatus.stopped);
        rethrow;
      }

      _started = true;
      _setStatus(_engine.currentStatus);
    } finally {
      _starting = false;
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed || !_isSupported || !_started) {
      return;
    }

    _started = false;
    try {
      await _engine.stop();
    } finally {
      await _runner.stop();
      _setStatus(DetectionStatus.stopped);
    }
  }

  /// Stops active detection and releases this repository's stream resources.
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    await stop();
    _disposed = true;
    await _engineStatusSubscription?.cancel();
    _engineStatusSubscription = null;
    await _engineDetectedEventsSubscription?.cancel();
    _engineDetectedEventsSubscription = null;
    await _detectedEventsController.close();
    await _statusController.close();
  }

  void _handleDetectedEvent(DetectedHazardEvent event) {
    if (_disposed || !_isSupported || _detectedEventsController.isClosed) {
      return;
    }
    _detectedEventsController.add(event);
  }

  void _handleStatus(DetectionStatus next) {
    if (_disposed || !_isSupported) {
      return;
    }
    _setStatus(next);
  }

  void _setStatus(DetectionStatus next) {
    if (_status == next || _disposed) {
      return;
    }
    _status = next;
    _statusController.add(next);
  }
}
