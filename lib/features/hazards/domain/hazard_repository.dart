import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_verdict.dart';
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

/// Outcome of a community hazard vote that never throws across layers.
sealed class HazardVoteResult {
  /// Base constructor for [HazardVoteResult].
  const HazardVoteResult();

  /// Whether the vote succeeded.
  bool get isSuccess => this is HazardVoteSuccess;

  /// Resulting hazard status when [isSuccess] is `true`, or `null` when
  /// the hazard transitioned to `fixed` or when the vote failed.
  HazardStatus? get resultingStatusOrNull => switch (this) {
    HazardVoteSuccess(:final HazardStatus? resultingStatus) => resultingStatus,
    HazardVoteFailure() => null,
  };

  /// Typed [Failure] when the vote failed, otherwise `null`.
  Failure? get failureOrNull => switch (this) {
    HazardVoteSuccess() => null,
    HazardVoteFailure(:final Failure failure) => failure,
  };
}

/// Successful community hazard vote result.
final class HazardVoteSuccess extends HazardVoteResult {
  /// Creates a [HazardVoteSuccess].
  ///
  /// [resultingStatus] is `null` when the hazard transitioned to `'fixed'`
  /// and is removed from active map hazards.
  const HazardVoteSuccess(this.resultingStatus);

  /// Resulting status returned by the backend, or `null` if `'fixed'`.
  final HazardStatus? resultingStatus;

  /// Whether the vote transitioned the hazard to `'fixed'`.
  bool get isFixed => resultingStatus == null;
}

/// Failed community hazard vote result carrying a typed [Failure].
final class HazardVoteFailure extends HazardVoteResult {
  /// Creates a [HazardVoteFailure].
  const HazardVoteFailure(this.failure);

  /// Typed failure explaining why the vote did not succeed.
  final Failure failure;
}

/// Pure-Dart contract for querying and voting on road hazards.
abstract interface class HazardRepository {
  /// Fetches hazards within [radiusM] meters of [center].
  ///
  /// Implementations never throw; errors are returned as [HazardsFailure].
  Future<HazardsResult> nearby(LatLngPoint center, double radiusM);

  /// Submits a community [verdict] for the hazard identified by [hazardId].
  ///
  /// Implementations never throw; errors are returned as [HazardVoteFailure].
  Future<HazardVoteResult> vote(String hazardId, HazardVerdict verdict);
}
