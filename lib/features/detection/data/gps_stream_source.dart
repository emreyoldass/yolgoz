import 'package:geolocator/geolocator.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';

/// Factory signature for creating platform GPS position streams.
typedef PositionStreamFactory = Stream<Position> Function({
  LocationSettings? locationSettings,
});

/// Data-layer contract providing transient in-memory [GpsFix] updates.
///
/// Implementations must never persist or log continuous GPS traces.
abstract interface class GpsStreamSource {
  /// Returns a stream of transient [GpsFix] readings.
  Stream<GpsFix> positionStream();
}

/// [GpsStreamSource] backed by `package:geolocator`.
final class GeolocatorGpsStreamSource implements GpsStreamSource {
  /// Creates a [GeolocatorGpsStreamSource].
  ///
  /// [locationSettings] defaults to high accuracy with `distanceFilter: 0` so
  /// speed transitions (moving <-> stationary) are observed promptly.
  /// [streamFactory] may be overridden in tests.
  GeolocatorGpsStreamSource({
    LocationSettings locationSettings = const LocationSettings(
      accuracy: LocationAccuracy.high,
    ),
    PositionStreamFactory streamFactory = Geolocator.getPositionStream,
  }) : _settings = locationSettings,
       _positionStreamFactory = streamFactory;

  static const double _metersPerSecondToKmh = 3.6;

  final LocationSettings _settings;
  final PositionStreamFactory _positionStreamFactory;

  @override
  Stream<GpsFix> positionStream() {
    return _positionStreamFactory(locationSettings: _settings).map(_toGpsFix);
  }

  static GpsFix _toGpsFix(Position position) {
    final double rawSpeedMs = position.speed;
    final double speedKmh = rawSpeedMs.isFinite && rawSpeedMs > 0.0
        ? rawSpeedMs * _metersPerSecondToKmh
        : 0.0;
    final double accuracyM =
        position.accuracy.isFinite && position.accuracy >= 0.0
        ? position.accuracy
        : double.infinity;

    return GpsFix(
      latitude: position.latitude,
      longitude: position.longitude,
      speedKmh: speedKmh,
      accuracyM: accuracyM,
      timestamp: position.timestamp.toUtc(),
    );
  }
}
