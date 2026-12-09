import 'package:sensors_plus/sensors_plus.dart';
import 'package:yolgoz/features/detection/domain/accel_sample.dart';

/// Factory signature for creating raw accelerometer event streams.
typedef AccelerometerStreamFactory = Stream<AccelerometerEvent> Function({
  Duration samplingPeriod,
});

/// Data-layer contract providing raw 3-axis accelerometer readings.
abstract interface class SensorStreamSource {
  /// Returns a stream of [AccelSample] readings sampled near [samplingPeriod].
  Stream<AccelSample> accelerometerStream({required Duration samplingPeriod});
}

/// [SensorStreamSource] backed by `package:sensors_plus`.
final class SensorsPlusStreamSource implements SensorStreamSource {
  /// Creates a [SensorsPlusStreamSource].
  ///
  /// [streamFactory] may be overridden in tests to inject synthetic events.
  SensorsPlusStreamSource({
    AccelerometerStreamFactory streamFactory = accelerometerEventStream,
  }) : _accelerometerStreamFactory = streamFactory;

  final AccelerometerStreamFactory _accelerometerStreamFactory;

  /// Converts a target sampling frequency in Hz to a sensor [Duration] period.
  static Duration samplingPeriodForHz(int sampleRateHz) {
    assert(sampleRateHz > 0, 'sampleRateHz must be positive');
    final int periodMicros = (Duration.microsecondsPerSecond / sampleRateHz)
        .round();
    return Duration(microseconds: periodMicros);
  }

  @override
  Stream<AccelSample> accelerometerStream({required Duration samplingPeriod}) {
    return _accelerometerStreamFactory(samplingPeriod: samplingPeriod).map(
      (AccelerometerEvent event) => AccelSample(
        x: event.x,
        y: event.y,
        z: event.z,
        timestamp: event.timestamp.toUtc(),
      ),
    );
  }
}
