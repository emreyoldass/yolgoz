/// Immutable transient GPS fix held in memory only for hazard gating.
///
/// Raw coordinates are redacted from [toString] to prevent accidental logging.
final class GpsFix {
  /// Creates a [GpsFix].
  const GpsFix({
    required this.latitude,
    required this.longitude,
    required this.speedKmh,
    required this.accuracyM,
    required this.timestamp,
  });

  /// WGS84 latitude in decimal degrees (`-90..90`).
  final double latitude;

  /// WGS84 longitude in decimal degrees (`-180..180`).
  final double longitude;

  /// Ground speed in km/h.
  final double speedKmh;

  /// Estimated horizontal accuracy radius in meters.
  final double accuracyM;

  /// Fix capture timestamp (UTC).
  final DateTime timestamp;

  /// Whether coordinates, speed, and accuracy are finite and within valid ranges.
  bool get isValid =>
      latitude.isFinite &&
      latitude >= -90.0 &&
      latitude <= 90.0 &&
      longitude.isFinite &&
      longitude >= -180.0 &&
      longitude <= 180.0 &&
      speedKmh.isFinite &&
      speedKmh >= 0.0 &&
      accuracyM.isFinite &&
      accuracyM >= 0.0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GpsFix &&
          runtimeType == other.runtimeType &&
          latitude == other.latitude &&
          longitude == other.longitude &&
          speedKmh == other.speedKmh &&
          accuracyM == other.accuracyM &&
          timestamp.toUtc().microsecondsSinceEpoch ==
              other.timestamp.toUtc().microsecondsSinceEpoch;

  @override
  int get hashCode => Object.hash(
    latitude,
    longitude,
    speedKmh,
    accuracyM,
    timestamp.toUtc().microsecondsSinceEpoch,
  );

  @override
  String toString() =>
      'GpsFix(speedKmh: $speedKmh, accuracyM: $accuracyM, '
      'timestamp: ${timestamp.toUtc().toIso8601String()}, position: redacted)';
}
