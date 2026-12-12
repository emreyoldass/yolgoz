import 'package:yolgoz/features/hazards/domain/hazard.dart';

/// Immutable proximity warning emitted when approaching a hazard ahead.
///
/// Raw coordinates are redacted from [toString] to avoid accidental logging.
final class ProximityAlert {
  /// Creates a [ProximityAlert].
  const ProximityAlert({
    required this.hazard,
    required this.distanceMeters,
    required this.triggeredAt,
  });

  /// Hazard triggering this warning.
  final Hazard hazard;

  /// Great-circle distance in meters from the driver to [hazard].
  final double distanceMeters;

  /// Timestamp (UTC) when this warning was triggered.
  final DateTime triggeredAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProximityAlert &&
          runtimeType == other.runtimeType &&
          hazard == other.hazard &&
          distanceMeters == other.distanceMeters &&
          triggeredAt.toUtc().microsecondsSinceEpoch ==
              other.triggeredAt.toUtc().microsecondsSinceEpoch;

  @override
  int get hashCode => Object.hash(
    hazard,
    distanceMeters,
    triggeredAt.toUtc().microsecondsSinceEpoch,
  );

  @override
  String toString() =>
      'ProximityAlert(hazardId: ${hazard.id}, type: ${hazard.type}, '
      'distanceMeters: ${distanceMeters.toStringAsFixed(1)}, '
      'triggeredAt: ${triggeredAt.toUtc().toIso8601String()}, '
      'position: redacted)';
}
