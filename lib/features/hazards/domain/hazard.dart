import 'package:yolgoz/features/hazards/domain/hazard_severity.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Immutable road hazard displayed on the map.
final class Hazard {
  /// Creates an immutable [Hazard].
  const Hazard({
    required this.id,
    required this.type,
    required this.position,
    required this.confidence,
    required this.status,
    this.uniqueDevices = 1,
    this.maxMagnitude,
  });

  /// Number of unique reporting devices required to activate a road sign.
  static const int confirmationTarget = 5;

  /// Unique backend identifier.
  final String id;

  /// Category of the road hazard.
  final HazardType type;

  /// Geographic coordinate of the hazard.
  final LatLngPoint position;

  /// Aggregated confidence score in `[0.0, 1.0]`.
  final double confidence;

  /// Current lifecycle status.
  final HazardStatus status;

  /// Number of distinct devices that reported this hazard spot.
  final int uniqueDevices;

  /// Optional peak sensor impact magnitude (`m/s²`) reported for this hazard.
  final double? maxMagnitude;

  /// Whether this hazard has reached confirmed active status.
  bool get isConfirmed => status == HazardStatus.active;

  /// Derived severity level based on [maxMagnitude] and [confidence].
  HazardSeverity get severity => HazardSeverity.fromMetrics(
    maxMagnitude: maxMagnitude,
    confidence: confidence,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Hazard &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type &&
          position == other.position &&
          confidence == other.confidence &&
          status == other.status &&
          uniqueDevices == other.uniqueDevices &&
          maxMagnitude == other.maxMagnitude;

  @override
  int get hashCode => Object.hash(
    id,
    type,
    position,
    confidence,
    status,
    uniqueDevices,
    maxMagnitude,
  );

  @override
  String toString() =>
      'Hazard(id: $id, type: $type, status: $status, '
      'confidence: $confidence, uniqueDevices: $uniqueDevices, '
      'maxMagnitude: $maxMagnitude, position: $position)';
}
