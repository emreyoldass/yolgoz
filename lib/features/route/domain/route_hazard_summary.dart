import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/route/domain/route_path.dart';

/// Aggregated summary of road hazards detected along a driving [route].
///
/// Kept strictly in RAM and never persisted to disk or backend.
final class RouteHazardSummary {
  /// Creates an immutable [RouteHazardSummary].
  RouteHazardSummary({
    required this.route,
    required List<Hazard> hazardsAlongRoute,
    required this.potholeCount,
    required this.bumpCount,
    required this.confirmedCount,
    required this.unconfirmedCount,
    required this.severeCount,
  }) : hazardsAlongRoute = List<Hazard>.unmodifiable(hazardsAlongRoute);

  /// Driving route evaluated for hazards.
  final RoutePath route;

  /// Distinct hazards located within the route corridor.
  final List<Hazard> hazardsAlongRoute;

  /// Number of potholes along the route.
  final int potholeCount;

  /// Number of speed bumps along the route.
  final int bumpCount;

  /// Number of confirmed (`active`) hazards along the route.
  final int confirmedCount;

  /// Number of unconfirmed (pending confirmation) hazards along the route.
  final int unconfirmedCount;

  /// Number of severe hazards along the route.
  final int severeCount;

  /// Total number of hazards matched along the route.
  int get totalCount => hazardsAlongRoute.length;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! RouteHazardSummary || runtimeType != other.runtimeType) {
      return false;
    }
    if (route != other.route ||
        potholeCount != other.potholeCount ||
        bumpCount != other.bumpCount ||
        confirmedCount != other.confirmedCount ||
        unconfirmedCount != other.unconfirmedCount ||
        severeCount != other.severeCount ||
        hazardsAlongRoute.length != other.hazardsAlongRoute.length) {
      return false;
    }
    for (int i = 0; i < hazardsAlongRoute.length; i++) {
      if (hazardsAlongRoute[i] != other.hazardsAlongRoute[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    route,
    Object.hashAll(hazardsAlongRoute),
    potholeCount,
    bumpCount,
    confirmedCount,
    unconfirmedCount,
    severeCount,
  );

  @override
  String toString() =>
      'RouteHazardSummary(total: $totalCount, potholes: $potholeCount, '
      'bumps: $bumpCount, confirmed: $confirmedCount, '
      'unconfirmed: $unconfirmedCount, severe: $severeCount, route: $route)';
}
