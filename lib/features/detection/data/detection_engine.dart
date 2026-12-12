import 'dart:async';

import 'package:yolgoz/core/config/detection_config.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/detection/data/activity_gate.dart';
import 'package:yolgoz/features/detection/data/gps_stream_source.dart';
import 'package:yolgoz/features/detection/data/sensor_stream_source.dart';
import 'package:yolgoz/features/detection/domain/accel_sample.dart';
import 'package:yolgoz/features/detection/domain/classifier/detection_pipeline.dart';
import 'package:yolgoz/features/detection/domain/detected_hazard_event.dart';
import 'package:yolgoz/features/detection/domain/detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';
import 'package:yolgoz/features/report/domain/enqueue_report.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';

/// Callback invoked when a stream or report-enqueue error occurs.
typedef DetectionErrorHandler = void Function(
  Object error,
  StackTrace stackTrace,
);

/// Coordinates accelerometer, GPS, and activity streams with [DetectionPipeline].
///
/// Confirmed hazard events are forwarded to [EnqueueReport] with
/// [ReportSource.sensor]. Raw GPS fixes are held only in memory and cleared
/// whenever detection stops.
final class DetectionEngine implements DetectionRepository {
  /// Creates a [DetectionEngine].
  DetectionEngine({
    required this._sensorSource,
    required this._gpsSource,
    required this._activityGate,
    required this._enqueueReport,
    DetectionConfig config = DetectionConfig.defaults,
    DetectionPipeline? pipeline,
    bool isSupported = true,
    this._onError,
  }) : _config = config,
       _pipeline = pipeline ?? DetectionPipeline(config: config),
       _isSupported = isSupported,
       _status = isSupported
           ? DetectionStatus.stopped
           : DetectionStatus.unsupported;

  final SensorStreamSource _sensorSource;
  final GpsStreamSource _gpsSource;
  final ActivityGate _activityGate;
  final EnqueueReport _enqueueReport;
  final DetectionConfig _config;
  final DetectionPipeline _pipeline;
  final bool _isSupported;
  final DetectionErrorHandler? _onError;

  final StreamController<DetectionStatus> _statusController =
      StreamController<DetectionStatus>.broadcast();
  final StreamController<DetectedHazardEvent> _detectedEventsController =
      StreamController<DetectedHazardEvent>.broadcast();

  DetectionStatus _status;
  bool _started = false;
  bool _disposed = false;
  GpsFix? _latestGpsFix;

  StreamSubscription<GpsFix>? _gpsSubscription;
  StreamSubscription<AccelSample>? _accelSubscription;
  StreamSubscription<bool>? _activitySubscription;
  Future<void> _pendingEnqueue = Future<void>.value();

  @override
  DetectionStatus get currentStatus => _status;

  @override
  Stream<DetectionStatus> get statusStream => _statusController.stream;

  @override
  Stream<DetectedHazardEvent> get detectedEventsStream =>
      _detectedEventsController.stream;

  @override
  Future<void> start() async {
    if (_disposed || !_isSupported || _started) {
      return;
    }

    _started = true;
    _latestGpsFix = null;
    _pipeline.reset();
    _activityGate.reset();

    _activitySubscription = _activityGate.inVehicleStream.listen(
      _handleActivityChanged,
      onError: _handleStreamError,
    );
    _gpsSubscription = _gpsSource.positionStream().listen(
      _handleGpsFix,
      onError: _handleStreamError,
    );

    if (_activityGate.isInVehicle) {
      _subscribeAccelerometer();
      _setStatus(DetectionStatus.running);
    } else {
      _setStatus(DetectionStatus.pausedStationary);
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed || !_isSupported || !_started) {
      return;
    }

    _started = false;
    await _cancelAllSubscriptions();
    _latestGpsFix = null;
    _pipeline.reset();
    _activityGate.reset();
    _setStatus(DetectionStatus.stopped);
  }

  /// Stops detection, awaits pending report enqueues, and closes streams.
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    await stop();
    _disposed = true;
    await _pendingEnqueue;
    await _detectedEventsController.close();
    await _statusController.close();
  }

  void _handleGpsFix(GpsFix fix) {
    if (!_started || _disposed) {
      return;
    }
    _latestGpsFix = fix;
    _activityGate.evaluate(fix);
  }

  void _handleActivityChanged(bool isInVehicle) {
    if (!_started || _disposed) {
      return;
    }

    if (isInVehicle) {
      if (_accelSubscription == null) {
        _pipeline.reset();
        _subscribeAccelerometer();
      }
      _setStatus(DetectionStatus.running);
      return;
    }

    unawaited(_cancelAccelerometer());
    _pipeline.reset();
    _setStatus(DetectionStatus.pausedStationary);
  }

  void _subscribeAccelerometer() {
    if (_accelSubscription != null || !_started || _disposed) {
      return;
    }
    final Duration samplingPeriod = SensorsPlusStreamSource.samplingPeriodForHz(
      _config.sampleRateHz,
    );
    _accelSubscription = _sensorSource
        .accelerometerStream(samplingPeriod: samplingPeriod)
        .listen(_handleAccelSample, onError: _handleStreamError);
  }

  void _handleAccelSample(AccelSample sample) {
    if (!_started || _disposed || !_activityGate.isInVehicle) {
      return;
    }

    final DetectedHazardEvent? event = _pipeline.process(
      sample,
      gpsFix: _latestGpsFix,
    );
    if (event == null) {
      return;
    }

    if (!_detectedEventsController.isClosed) {
      _detectedEventsController.add(event);
    }
    _pendingEnqueue = _pendingEnqueue.then((_) => _enqueueDetectedEvent(event));
  }

  Future<void> _enqueueDetectedEvent(DetectedHazardEvent event) async {
    try {
      final ReportResult<Report> result = await _enqueueReport(
        type: event.type,
        source: ReportSource.sensor,
        latitude: event.latitude,
        longitude: event.longitude,
        magnitude: event.magnitude,
        speedKmh: event.speedKmh,
        createdAt: event.timestamp,
      );
      if (result case ReportError<Report>(failure: final Failure failure)) {
        _onError?.call(failure, StackTrace.current);
      }
    } catch (error, stackTrace) {
      _onError?.call(error, stackTrace);
    }
  }

  Future<void> _cancelAccelerometer() async {
    final StreamSubscription<AccelSample>? subscription = _accelSubscription;
    _accelSubscription = null;
    await subscription?.cancel();
  }

  Future<void> _cancelAllSubscriptions() async {
    final StreamSubscription<AccelSample>? accel = _accelSubscription;
    final StreamSubscription<GpsFix>? gps = _gpsSubscription;
    final StreamSubscription<bool>? activity = _activitySubscription;
    _accelSubscription = null;
    _gpsSubscription = null;
    _activitySubscription = null;

    await Future.wait<void>(<Future<void>>[
      if (accel != null) accel.cancel(),
      if (gps != null) gps.cancel(),
      if (activity != null) activity.cancel(),
    ]);
  }

  void _handleStreamError(Object error, StackTrace stackTrace) {
    _onError?.call(error, stackTrace);
  }

  void _setStatus(DetectionStatus next) {
    if (_status == next || _disposed) {
      return;
    }
    _status = next;
    _statusController.add(next);
  }
}
