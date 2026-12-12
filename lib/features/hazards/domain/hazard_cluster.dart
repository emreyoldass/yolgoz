import 'dart:math' as math;

import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Immutable group of one or more [Hazard]s rendered as a single map marker.
final class HazardCluster {
  /// Creates an immutable [HazardCluster] with at least one hazard.
  HazardCluster({required this.center, required List<Hazard> hazards})
    : assert(
        hazards.isNotEmpty,
        'HazardCluster must contain at least one hazard',
      ),
      hazards = List<Hazard>.unmodifiable(hazards);

  /// Geographic center of the cluster (centroid for multi-hazard clusters).
  final LatLngPoint center;

  /// Unmodifiable list of hazards contained in this cluster.
  final List<Hazard> hazards;

  /// Number of hazards grouped in this cluster.
  int get count => hazards.length;

  /// Whether this cluster represents a single ungrouped hazard.
  bool get isSingle => hazards.length == 1;

  /// Majority [HazardType] inside this cluster; ties favor [HazardType.pothole].
  HazardType get dominantType {
    int potholes = 0;
    int bumps = 0;
    for (final Hazard hazard in hazards) {
      if (hazard.type == HazardType.pothole) {
        potholes++;
      } else {
        bumps++;
      }
    }
    return potholes >= bumps ? HazardType.pothole : HazardType.bump;
  }

  /// Whether at least one hazard in this cluster is [HazardStatus.active].
  bool get hasActive =>
      hazards.any((Hazard h) => h.status == HazardStatus.active);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! HazardCluster ||
        runtimeType != other.runtimeType ||
        center != other.center ||
        hazards.length != other.hazards.length) {
      return false;
    }
    for (int i = 0; i < hazards.length; i++) {
      if (hazards[i] != other.hazards[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(center, Object.hashAll(hazards));

  @override
  String toString() =>
      'HazardCluster(count: $count, dominantType: $dominantType, '
      'hasActive: $hasActive, center: $center)';
}

/// Pure-Dart spatial grid clusterer for map hazard markers.
final class HazardClusterer {
  const HazardClusterer._();

  /// Minimum camera zoom level at which hazards are rendered individually.
  static const double unclusteredMinZoom = 14.0;

  static const double _baseCellDegrees = 0.004;
  static const double _referenceZoom = 13.0;

  /// Computes the grid cell size in degrees for [zoom].
  ///
  /// Roughly ~440 m at zoom 13, ~880 m at zoom 12, and ~1.76 km at zoom 11.
  static double cellSizeDegrees(double zoom) {
    final double exponent = (_referenceZoom - zoom).clamp(0.0, 5.0);
    return _baseCellDegrees * math.pow(2.0, exponent).toDouble();
  }

  /// Groups [hazards] into [HazardCluster]s according to [zoom].
  ///
  /// At [zoom] >= [unclusteredMinZoom] (or non-finite zoom), returns one
  /// single-hazard cluster per hazard without grouping.
  static List<HazardCluster> cluster(
    List<Hazard> hazards, {
    required double zoom,
  }) {
    if (hazards.isEmpty) {
      return const <HazardCluster>[];
    }
    if (!zoom.isFinite || zoom >= unclusteredMinZoom) {
      return List<HazardCluster>.unmodifiable(<HazardCluster>[
        for (final Hazard hazard in hazards)
          HazardCluster(center: hazard.position, hazards: <Hazard>[hazard]),
      ]);
    }

    final double cellDeg = cellSizeDegrees(zoom);
    final Map<(int, int), List<Hazard>> buckets = <(int, int), List<Hazard>>{};

    for (final Hazard hazard in hazards) {
      final int latCell = (hazard.position.latitude / cellDeg).floor();
      final int lngCell = (hazard.position.longitude / cellDeg).floor();
      buckets.putIfAbsent((latCell, lngCell), () => <Hazard>[]).add(hazard);
    }

    final List<HazardCluster> result = <HazardCluster>[];
    for (final List<Hazard> group in buckets.values) {
      if (group.length == 1) {
        result.add(HazardCluster(center: group.first.position, hazards: group));
        continue;
      }

      double sumLat = 0.0;
      double sumLng = 0.0;
      for (final Hazard hazard in group) {
        sumLat += hazard.position.latitude;
        sumLng += hazard.position.longitude;
      }
      result.add(
        HazardCluster(
          center: LatLngPoint(
            latitude: sumLat / group.length,
            longitude: sumLng / group.length,
          ),
          hazards: group,
        ),
      );
    }

    return List<HazardCluster>.unmodifiable(result);
  }
}
