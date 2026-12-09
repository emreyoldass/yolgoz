import 'dart:math' as math;

import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Pure-Dart policy constants for viewport-based hazard fetching and caching.
final class HazardQueryConstants {
  const HazardQueryConstants._();

  /// Minimum map zoom required before fetching hazards from the backend.
  static const double minFetchZoom = 11.0;

  /// Maximum search radius requested from `nearby_hazards` in meters (10 km).
  static const double maxFetchRadiusM = 10000.0;

  /// Fallback search radius in meters when visible bounds are unavailable.
  static const double defaultFallbackRadiusM = 2000.0;

  /// Delay after camera movement stops before evaluating a hazard fetch.
  static const Duration idleDebounce = Duration(milliseconds: 500);

  /// Spatial bucket size (~500 m) used to round centers for in-memory caching.
  static const double cacheGridMeters = 500.0;

  /// In-memory cache time-to-live to conserve free-tier RPC quota.
  static const Duration cacheTtl = Duration(seconds: 60);
}

/// Pure-Dart geographic bounding box defined by southwest and northeast corners.
final class GeoBounds {
  /// Creates a [GeoBounds].
  const GeoBounds({required this.southwest, required this.northeast});

  /// Lower-left corner of the visible region.
  final LatLngPoint southwest;

  /// Upper-right corner of the visible region.
  final LatLngPoint northeast;

  /// Computes a search radius in meters covering this bounding box from [center],
  /// capped at [maxRadiusM].
  double radiusFromCenter(
    LatLngPoint center, {
    double maxRadiusM = HazardQueryConstants.maxFetchRadiusM,
    double fallbackRadiusM = HazardQueryConstants.defaultFallbackRadiusM,
  }) {
    final LatLngPoint northwest = LatLngPoint(
      latitude: northeast.latitude,
      longitude: southwest.longitude,
    );
    final LatLngPoint southeast = LatLngPoint(
      latitude: southwest.latitude,
      longitude: northeast.longitude,
    );

    final double dSw = haversineDistanceMeters(center, southwest);
    final double dNe = haversineDistanceMeters(center, northeast);
    final double dNw = haversineDistanceMeters(center, northwest);
    final double dSe = haversineDistanceMeters(center, southeast);

    final double maxCornerDistance = math.max(
      math.max(dSw, dNe),
      math.max(dNw, dSe),
    );
    if (!maxCornerDistance.isFinite || maxCornerDistance <= 0) {
      return math.min(maxRadiusM, fallbackRadiusM);
    }
    return math.min(maxRadiusM, maxCornerDistance);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoBounds &&
          runtimeType == other.runtimeType &&
          southwest == other.southwest &&
          northeast == other.northeast;

  @override
  int get hashCode => Object.hash(southwest, northeast);

  @override
  String toString() => 'GeoBounds(redacted)';
}

/// Computes the great-circle distance in meters between [a] and [b].
double haversineDistanceMeters(LatLngPoint a, LatLngPoint b) {
  const double earthRadiusMeters = 6371000.0;
  final double dLat = _degreesToRadians(b.latitude - a.latitude);
  final double dLng = _degreesToRadians(b.longitude - a.longitude);
  final double lat1 = _degreesToRadians(a.latitude);
  final double lat2 = _degreesToRadians(b.latitude);

  final double sinHalfLat = math.sin(dLat / 2.0);
  final double sinHalfLng = math.sin(dLng / 2.0);
  final double h =
      sinHalfLat * sinHalfLat +
      math.cos(lat1) * math.cos(lat2) * sinHalfLng * sinHalfLng;
  final double c =
      2.0 * math.atan2(math.sqrt(h), math.sqrt(math.max(0.0, 1.0 - h)));
  return earthRadiusMeters * c;
}

double _degreesToRadians(double degrees) => degrees * (math.pi / 180.0);
