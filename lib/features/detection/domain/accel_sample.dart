/// Immutable raw 3-axis accelerometer reading in m/s² (including gravity).
final class AccelSample {
  /// Creates an [AccelSample].
  const AccelSample({
    required this.x,
    required this.y,
    required this.z,
    required this.timestamp,
  });

  /// Acceleration along device X-axis in m/s².
  final double x;

  /// Acceleration along device Y-axis in m/s².
  final double y;

  /// Acceleration along device Z-axis in m/s².
  final double z;

  /// Sample capture timestamp (UTC).
  final DateTime timestamp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccelSample &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          z == other.z &&
          timestamp.toUtc().microsecondsSinceEpoch ==
              other.timestamp.toUtc().microsecondsSinceEpoch;

  @override
  int get hashCode =>
      Object.hash(x, y, z, timestamp.toUtc().microsecondsSinceEpoch);

  @override
  String toString() =>
      'AccelSample(x: $x, y: $y, z: $z, '
      'timestamp: ${timestamp.toUtc().toIso8601String()})';
}
