import 'dart:math' as math;

import 'package:yolgoz/features/hazards/domain/geo_bounds.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_severity.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/route/domain/route_hazard_summary.dart';
import 'package:yolgoz/features/route/domain/route_path.dart';

/// Circular geographic query region used to fetch hazards along a route.
final class RouteHazardQueryCircle {
  /// Creates an immutable [RouteHazardQueryCircle].
  const RouteHazardQueryCircle({required this.center, required this.radiusM});

  /// Center of the nearby-hazards query.
  final LatLngPoint center;

  /// Search radius in meters (capped at [HazardQueryConstants.maxFetchRadiusM]).
  final double radiusM;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RouteHazardQueryCircle &&
          runtimeType == other.runtimeType &&
          center == other.center &&
          radiusM == other.radiusM;

  @override
  int get hashCode => Object.hash(center, radiusM);

  @override
  String toString() =>
      'RouteHazardQueryCircle(center: redacted, radiusM: ${radiusM.toStringAsFixed(0)})';
}

/// Pure-Dart service that matches road hazards within a corridor along a route.
final class RouteHazardAnalyzer {
  /// Creates a [RouteHazardAnalyzer].
  const RouteHazardAnalyzer();

  /// Default lateral corridor half-width in meters around the route polyline.
  static const double defaultCorridorMeters = 35.0;

  /// Maximum number of `nearby` hazard queries issued for long routes.
  static const int maxQueryCircles = 5;

  static const double _metersPerDegreeLat = 111194.92664455873;

  /// Selects all distinct [hazards] located within [corridorMeters] of [route]
  /// and aggregates counts by type, confirmation status, and severity.
  RouteHazardSummary findHazardsAlongRoute(
    RoutePath route,
    List<Hazard> hazards, {
    double corridorMeters = defaultCorridorMeters,
  }) {
    if (route.points.isEmpty ||
        hazards.isEmpty ||
        !corridorMeters.isFinite ||
        corridorMeters < 0.0) {
      return RouteHazardSummary(
        route: route,
        hazardsAlongRoute: const <Hazard>[],
        potholeCount: 0,
        bumpCount: 0,
        confirmedCount: 0,
        unconfirmedCount: 0,
        severeCount: 0,
      );
    }

    final Set<String> seenIds = <String>{};
    final List<Hazard> matched = <Hazard>[];
    int potholeCount = 0;
    int bumpCount = 0;
    int confirmedCount = 0;
    int unconfirmedCount = 0;
    int severeCount = 0;

    for (final Hazard hazard in hazards) {
      if (!seenIds.add(hazard.id)) {
        continue;
      }
      final double distanceM = distancePointToPolylineMeters(
        hazard.position,
        route.points,
      );
      if (distanceM <= corridorMeters) {
        matched.add(hazard);
        switch (hazard.type) {
          case HazardType.pothole:
            potholeCount += 1;
          case HazardType.bump:
            bumpCount += 1;
        }
        switch (hazard.status) {
          case HazardStatus.active:
            confirmedCount += 1;
          case HazardStatus.unconfirmed:
            unconfirmedCount += 1;
          case HazardStatus.possiblyFixed:
            break;
        }
        if (hazard.severity == HazardSeverity.severe) {
          severeCount += 1;
        }
      }
    }

    return RouteHazardSummary(
      route: route,
      hazardsAlongRoute: matched,
      potholeCount: potholeCount,
      bumpCount: bumpCount,
      confirmedCount: confirmedCount,
      unconfirmedCount: unconfirmedCount,
      severeCount: severeCount,
    );
  }

  /// Computes one or more circular query regions (each capped at [maxRadiusM])
  /// covering [route] for `HazardRepository.nearby`.
  ///
  /// For typical city routes whose bounding box fits inside [maxRadiusM]
  /// (10 km), returns a single circle centered on the route bounding box.
  List<RouteHazardQueryCircle> computeHazardQueryCircles(
    RoutePath route, {
    double maxRadiusM = HazardQueryConstants.maxFetchRadiusM,
    double paddingMeters = 100.0,
  }) {
    final List<LatLngPoint> points = route.points;
    if (points.isEmpty) {
      return const <RouteHazardQueryCircle>[];
    }

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    for (final LatLngPoint point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    final LatLngPoint boundsCenter = LatLngPoint(
      latitude: (minLat + maxLat) * 0.5,
      longitude: (minLng + maxLng) * 0.5,
    );
    final GeoBounds bounds = GeoBounds(
      southwest: LatLngPoint(latitude: minLat, longitude: minLng),
      northeast: LatLngPoint(latitude: maxLat, longitude: maxLng),
    );

    final double rawCornerDistance = math.max(
      haversineDistanceMeters(boundsCenter, bounds.southwest),
      haversineDistanceMeters(boundsCenter, bounds.northeast),
    );
    final double neededRadius = rawCornerDistance + paddingMeters;

    if (neededRadius <= maxRadiusM) {
      final double clampedRadius = math.min(
        maxRadiusM,
        math.max(paddingMeters, neededRadius),
      );
      return <RouteHazardQueryCircle>[
        RouteHazardQueryCircle(center: boundsCenter, radiusM: clampedRadius),
      ];
    }

    // For routes spanning beyond a single 10 km circle, sample up to
    // [maxQueryCircles] evenly spaced vertices along the polyline.
    final List<RouteHazardQueryCircle> circles = <RouteHazardQueryCircle>[];
    final int sampleCount = math.min(maxQueryCircles, points.length);
    for (int i = 0; i < sampleCount; i++) {
      final int index = sampleCount == 1
          ? 0
          : ((i * (points.length - 1)) / (sampleCount - 1)).round();
      circles.add(
        RouteHazardQueryCircle(center: points[index], radiusM: maxRadiusM),
      );
    }
    return circles;
  }

  /// Returns the minimum geodesic distance in meters from [point] to [polyline].
  double distancePointToPolylineMeters(
    LatLngPoint point,
    List<LatLngPoint> polyline,
  ) {
    if (polyline.isEmpty) {
      return double.infinity;
    }
    if (polyline.length == 1) {
      return haversineDistanceMeters(point, polyline.first);
    }

    double minDistance = double.infinity;
    for (int i = 0; i < polyline.length - 1; i++) {
      final double d = distancePointToSegmentMeters(
        point,
        polyline[i],
        polyline[i + 1],
      );
      if (d < minDistance) {
        minDistance = d;
      }
    }
    return minDistance;
  }

  /// Returns the shortest distance in meters from [point] to the line segment
  /// `[segmentStart, segmentEnd]`.
  double distancePointToSegmentMeters(
    LatLngPoint point,
    LatLngPoint segmentStart,
    LatLngPoint segmentEnd,
  ) {
    final double refLatRad =
        ((segmentStart.latitude + segmentEnd.latitude) * 0.5) *
        (math.pi / 180.0);
    final double metersPerDegreeLng = _metersPerDegreeLat * math.cos(refLatRad);

    final double bx =
        (segmentEnd.longitude - segmentStart.longitude) * metersPerDegreeLng;
    final double by =
        (segmentEnd.latitude - segmentStart.latitude) * _metersPerDegreeLat;
    final double abLenSq = bx * bx + by * by;

    if (abLenSq <= 1e-12) {
      return haversineDistanceMeters(point, segmentStart);
    }

    final double px =
        (point.longitude - segmentStart.longitude) * metersPerDegreeLng;
    final double py =
        (point.latitude - segmentStart.latitude) * _metersPerDegreeLat;

    final double t = ((px * bx + py * by) / abLenSq).clamp(0.0, 1.0);
    final LatLngPoint closestPoint = LatLngPoint(
      latitude:
          segmentStart.latitude +
          t * (segmentEnd.latitude - segmentStart.latitude),
      longitude:
          segmentStart.longitude +
          t * (segmentEnd.longitude - segmentStart.longitude),
    );
    return haversineDistanceMeters(point, closestPoint);
  }
}
