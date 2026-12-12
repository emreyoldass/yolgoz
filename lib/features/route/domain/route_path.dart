import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Immutable driving route polyline and summary metrics held in RAM only.
final class RoutePath {
  /// Creates an immutable [RoutePath].
  RoutePath({
    required List<LatLngPoint> points,
    required this.distanceKm,
    required this.durationMinutes,
  }) : points = List<LatLngPoint>.unmodifiable(points);

  /// Ordered WGS84 vertices describing the driving route polyline.
  final List<LatLngPoint> points;

  /// Total driving distance in kilometers.
  final double distanceKm;

  /// Estimated driving duration in minutes.
  final double durationMinutes;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! RoutePath || runtimeType != other.runtimeType) {
      return false;
    }
    if (distanceKm != other.distanceKm ||
        durationMinutes != other.durationMinutes ||
        points.length != other.points.length) {
      return false;
    }
    for (int i = 0; i < points.length; i++) {
      if (points[i] != other.points[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(points), distanceKm, durationMinutes);

  @override
  String toString() =>
      'RoutePath(pointCount: ${points.length}, '
      'distanceKm: ${distanceKm.toStringAsFixed(2)}, '
      'durationMinutes: ${durationMinutes.toStringAsFixed(1)}, '
      'points: redacted)';
}
