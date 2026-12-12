import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_verdict.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Fallback [HazardRepository] used when Supabase is unconfigured or offline.
final class UnavailableHazardRepository implements HazardRepository {
  /// Creates an [UnavailableHazardRepository].
  const UnavailableHazardRepository([
    this.failure = const BackendUnavailableFailure(
      'Supabase backend is unavailable.',
    ),
  ]);

  /// Typed failure returned when queries run in offline mode.
  final Failure failure;

  @override
  Future<HazardsResult> nearby(LatLngPoint center, double radiusM) async {
    return HazardsFailure(failure);
  }

  @override
  Future<HazardVoteResult> vote(String hazardId, HazardVerdict verdict) async {
    return HazardVoteFailure(failure);
  }
}
