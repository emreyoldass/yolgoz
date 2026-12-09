/// Immutable WGS84 geographic coordinate pair in decimal degrees.
final class LatLngPoint {
  /// Creates a [LatLngPoint] with [latitude] and [longitude] in degrees.
  const LatLngPoint({required this.latitude, required this.longitude});

  /// Latitude in degrees (-90.0 to +90.0).
  final double latitude;

  /// Longitude in degrees (-180.0 to +180.0).
  final double longitude;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LatLngPoint &&
          runtimeType == other.runtimeType &&
          latitude == other.latitude &&
          longitude == other.longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'LatLngPoint(redacted)';
}
