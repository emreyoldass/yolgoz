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
  });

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

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Hazard &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type &&
          position == other.position &&
          confidence == other.confidence &&
          status == other.status;

  @override
  int get hashCode => Object.hash(id, type, position, confidence, status);

  @override
  String toString() =>
      'Hazard(id: $id, type: $type, status: $status, '
      'confidence: $confidence, position: $position)';
}
