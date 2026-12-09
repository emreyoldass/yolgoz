import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yolgoz/core/config/detection_config.dart';
import 'package:yolgoz/features/detection/data/activity_gate.dart';
import 'package:yolgoz/features/detection/data/detection_engine.dart';
import 'package:yolgoz/features/detection/data/detection_service_runner.dart';
import 'package:yolgoz/features/detection/data/foreground_detection_repository.dart';
import 'package:yolgoz/features/detection/data/gps_stream_source.dart';
import 'package:yolgoz/features/detection/data/sensor_stream_source.dart';
import 'package:yolgoz/features/detection/domain/detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/report/data/report_providers.dart';
import 'package:yolgoz/features/report/domain/enqueue_report.dart';

/// Provides the immutable [DetectionConfig] thresholds for automatic detection.
final Provider<DetectionConfig> detectionConfigProvider =
    Provider<DetectionConfig>((Ref ref) => DetectionConfig.defaults);

/// Provides the platform accelerometer stream adapter.
final Provider<SensorStreamSource> sensorStreamSourceProvider =
    Provider<SensorStreamSource>((Ref ref) => SensorsPlusStreamSource());

/// Provides the platform GPS stream adapter (in-memory only).
final Provider<GpsStreamSource> gpsStreamSourceProvider =
    Provider<GpsStreamSource>((Ref ref) => GeolocatorGpsStreamSource());

/// Provides the battery-saving vehicle/stationary [ActivityGate].
final Provider<ActivityGate> activityGateProvider = Provider<ActivityGate>((
  Ref ref,
) {
  final DetectionConfig config = ref.watch(detectionConfigProvider);
  final SpeedStationaryActivityGate gate = SpeedStationaryActivityGate(
    minSpeedKmh: config.minSpeedKmh,
  );
  ref.onDispose(() {
    unawaited(gate.dispose());
  });
  return gate;
});

/// Provides the [DetectionEngine] wired to sensors, GPS, gate, and report queue.
final Provider<DetectionEngine> detectionEngineProvider =
    Provider<DetectionEngine>((Ref ref) {
      final DetectionConfig config = ref.watch(detectionConfigProvider);
      final SensorStreamSource sensorSource = ref.watch(
        sensorStreamSourceProvider,
      );
      final GpsStreamSource gpsSource = ref.watch(gpsStreamSourceProvider);
      final ActivityGate activityGate = ref.watch(activityGateProvider);
      final EnqueueReport enqueueReport = ref.watch(enqueueReportProvider);

      final bool isSupported =
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);

      final DetectionEngine engine = DetectionEngine(
        sensorSource: sensorSource,
        gpsSource: gpsSource,
        activityGate: activityGate,
        enqueueReport: enqueueReport,
        config: config,
        isSupported: isSupported,
      );

      ref.onDispose(() {
        unawaited(engine.dispose());
      });

      return engine;
    });

/// Provides the platform foreground service runner for background detection.
final Provider<DetectionServiceRunner> detectionServiceRunnerProvider =
    Provider<DetectionServiceRunner>((Ref ref) {
      final bool isSupported =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
      final ForegroundTaskDetectionRunner runner =
          ForegroundTaskDetectionRunner(isSupported: isSupported);
      ref.onDispose(() {
        unawaited(runner.dispose());
      });
      return runner;
    });

/// Exposes [ForegroundDetectionRepository] behind the pure-Dart
/// [DetectionRepository] contract.
final Provider<DetectionRepository> detectionRepositoryProvider =
    Provider<DetectionRepository>((Ref ref) {
      final DetectionEngine engine = ref.watch(detectionEngineProvider);
      final DetectionServiceRunner runner = ref.watch(
        detectionServiceRunnerProvider,
      );
      final ForegroundDetectionRepository repository =
          ForegroundDetectionRepository(engine: engine, runner: runner);
      ref.onDispose(() {
        unawaited(repository.dispose());
      });
      return repository;
    });

/// Exposes reactive [DetectionStatus] updates for UI controls and indicators.
final StreamProvider<DetectionStatus> detectionStatusProvider =
    StreamProvider<DetectionStatus>((Ref ref) async* {
      final DetectionRepository repository = ref.watch(
        detectionRepositoryProvider,
      );
      yield repository.currentStatus;
      yield* repository.statusStream;
    });
