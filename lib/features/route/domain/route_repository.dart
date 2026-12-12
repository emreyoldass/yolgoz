import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/route/domain/place_suggestion.dart';
import 'package:yolgoz/features/route/domain/route_path.dart';

/// Outcome of a place autocomplete search that never throws across layers.
sealed class PlaceSearchResult {
  /// Base constructor for [PlaceSearchResult].
  const PlaceSearchResult();

  /// Whether the search succeeded.
  bool get isSuccess => this is PlaceSearchSuccess;

  /// Suggestions when [isSuccess] is `true`, otherwise `null`.
  List<PlaceSuggestion>? get suggestionsOrNull => switch (this) {
    PlaceSearchSuccess(:final List<PlaceSuggestion> suggestions) => suggestions,
    PlaceSearchFailure() => null,
  };

  /// Typed [Failure] when the search failed, otherwise `null`.
  Failure? get failureOrNull => switch (this) {
    PlaceSearchSuccess() => null,
    PlaceSearchFailure(:final Failure failure) => failure,
  };
}

/// Successful place search result.
final class PlaceSearchSuccess extends PlaceSearchResult {
  /// Creates a [PlaceSearchSuccess].
  const PlaceSearchSuccess(this.suggestions);

  /// Matching destination suggestions.
  final List<PlaceSuggestion> suggestions;
}

/// Failed place search result carrying a typed [Failure].
final class PlaceSearchFailure extends PlaceSearchResult {
  /// Creates a [PlaceSearchFailure].
  const PlaceSearchFailure(this.failure);

  /// Typed failure explaining why the search did not succeed.
  final Failure failure;
}

/// Outcome of a driving route query that never throws across layers.
sealed class DrivingRouteResult {
  /// Base constructor for [DrivingRouteResult].
  const DrivingRouteResult();

  /// Whether the route query succeeded.
  bool get isSuccess => this is DrivingRouteSuccess;

  /// Route path when [isSuccess] is `true`, otherwise `null`.
  RoutePath? get routeOrNull => switch (this) {
    DrivingRouteSuccess(:final RoutePath route) => route,
    DrivingRouteFailure() => null,
  };

  /// Typed [Failure] when the query failed, otherwise `null`.
  Failure? get failureOrNull => switch (this) {
    DrivingRouteSuccess() => null,
    DrivingRouteFailure(:final Failure failure) => failure,
  };
}

/// Successful driving route result.
final class DrivingRouteSuccess extends DrivingRouteResult {
  /// Creates a [DrivingRouteSuccess].
  const DrivingRouteSuccess(this.route);

  /// Computed driving route polyline and summary metrics.
  final RoutePath route;
}

/// Failed driving route result carrying a typed [Failure].
final class DrivingRouteFailure extends DrivingRouteResult {
  /// Creates a [DrivingRouteFailure].
  const DrivingRouteFailure(this.failure);

  /// Typed failure explaining why the route query did not succeed.
  final Failure failure;
}

/// Pure-Dart contract for geocoding destinations and fetching driving routes.
abstract interface class RouteRepository {
  /// Searches for destination suggestions matching [query].
  ///
  /// Optional [focusPoint] biases results near the user's current area without
  /// persisting any location history. Implementations never throw.
  Future<PlaceSearchResult> searchPlaces(
    String query, {
    LatLngPoint? focusPoint,
  });

  /// Fetches a driving route from [origin] to [destination].
  ///
  /// Implementations never throw; errors are returned as [DrivingRouteFailure].
  Future<DrivingRouteResult> fetchDrivingRoute({
    required LatLngPoint origin,
    required LatLngPoint destination,
  });
}
