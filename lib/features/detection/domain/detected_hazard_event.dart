import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

/// Immutable confirmed road hazard event emitted by the detection pipeline.
///
/// Raw coordinates are redacted from [toString] to uphold location privacy.
final class DetectedHazardEvent {
  /// Creates a [DetectedHazardEvent].
  const DetectedHazardEvent({
    required this.type,
    required this.magnitude,
    required this.speedKmh,
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
    required this.timestamp,
  });

  /// Classified road hazard type (`pothole` or `bump`).
  final HazardType type;

  /// Peak-to-peak vertical acceleration magnitude in m/s².
  final double magnitude;

  /// Vehicle speed in km/h at detection time.
  final double speedKmh;

  /// WGS84 latitude in decimal degrees.
  final double latitude;

  /// WGS84 longitude in decimal degrees.
  final double longitude;

  /// Horizontal GPS accuracy in meters at detection time.
  final double accuracyM;

  /// Event detection timestamp (UTC).
  final DateTime timestamp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DetectedHazardEvent &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          magnitude == other.magnitude &&
          speedKmh == other.speedKmh &&
          latitude == other.latitude &&
          longitude == other.longitude &&
          accuracyM == other.accuracyM &&
          timestamp.toUtc().microsecondsSinceEpoch ==
              other.timestamp.toUtc().microsecondsSinceEpoch;

  @override
  int get hashCode => Object.hash(
    type,
    magnitude,
    speedKmh,
    latitude,
    longitude,
    accuracyM,
    timestamp.toUtc().microsecondsSinceEpoch,
  );

  @override
  String toString() =>
      'DetectedHazardEvent(type: ${type.wireValue}, magnitude: $magnitude, '
      'speedKmh: $speedKmh, accuracyM: $accuracyM, '
      'timestamp: ${timestamp.toUtc().toIso8601String()}, position: redacted)';
}
