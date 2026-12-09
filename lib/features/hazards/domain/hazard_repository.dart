import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Outcome of a nearby hazards query that never throws across layers.
sealed class HazardsResult {
  /// Base constructor for [HazardsResult].
  const HazardsResult();

  /// Whether the query succeeded.
  bool get isSuccess => this is HazardsSuccess;

  /// Returned hazards when [isSuccess] is `true`, otherwise `null`.
  List<Hazard>? get hazardsOrNull => switch (this) {
    HazardsSuccess(:final List<Hazard> hazards) => hazards,
    HazardsFailure() => null,
  };

  /// Typed [Failure] when the query failed, otherwise `null`.
  Failure? get failureOrNull => switch (this) {
    HazardsSuccess() => null,
    HazardsFailure(:final Failure failure) => failure,
  };
}

/// Successful nearby hazards query result.
final class HazardsSuccess extends HazardsResult {
  /// Creates a [HazardsSuccess].
  const HazardsSuccess(this.hazards);

  /// Hazards near the queried center.
  final List<Hazard> hazards;
}

/// Failed nearby hazards query result carrying a typed [Failure].
final class HazardsFailure extends HazardsResult {
  /// Creates a [HazardsFailure].
  const HazardsFailure(this.failure);

  /// Typed failure explaining why the query did not succeed.
  final Failure failure;
}

/// Pure-Dart contract for querying nearby road hazards.
abstract interface class HazardRepository {
  /// Fetches hazards within [radiusM] meters of [center].
  ///
  /// Implementations never throw; errors are returned as [HazardsFailure].
  Future<HazardsResult> nearby(LatLngPoint center, double radiusM);
}
