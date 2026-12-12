import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_severity.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

/// Qualitative road-quality grade derived from [AreaRoadQualitySummary.score].
enum RoadQualityGrade {
  /// Score `>= 80`: good road surface condition.
  good,

  /// Score `50..79`: fair road surface condition with noticeable hazards.
  fair,

  /// Score `< 50`: poor road surface condition with many or severe hazards.
  poor;

  /// Minimum score (inclusive) for [good] road quality.
  static const int goodThreshold = 80;

  /// Minimum score (inclusive) for [fair] road quality.
  static const int fairThreshold = 50;

  /// Maps a numeric [score] (`0..100`) to its [RoadQualityGrade].
  static RoadQualityGrade fromScore(int score) {
    if (score >= goodThreshold) {
      return RoadQualityGrade.good;
    }
    if (score >= fairThreshold) {
      return RoadQualityGrade.fair;
    }
    return RoadQualityGrade.poor;
  }
}

/// Immutable, anonymous road-quality summary computed from the hazards
/// currently loaded in the visible map viewport.
final class AreaRoadQualitySummary {
  /// Creates an [AreaRoadQualitySummary].
  const AreaRoadQualitySummary({
    required this.totalCount,
    required this.potholeCount,
    required this.bumpCount,
    required this.confirmedCount,
    required this.unconfirmedCount,
    required this.severeCount,
    required this.score,
    required this.grade,
  });

  /// Computes a deterministic [AreaRoadQualitySummary] from [hazards].
  ///
  /// Starts at a perfect score of `100` when [hazards] is empty and deducts a
  /// weighted penalty per hazard:
  /// - Base weight: pothole `5.0`, speed bump `2.5`
  /// - Severity multiplier: mild `0.75`, moderate `1.0`, severe `1.6`
  /// - Status multiplier: active (confirmed) `1.4`, unconfirmed `0.7`,
  ///   possibly fixed `0.4`
  ///
  /// The resulting score is rounded and clamped to `[0, 100]`.
  factory AreaRoadQualitySummary.fromHazards(List<Hazard> hazards) {
    if (hazards.isEmpty) {
      return const AreaRoadQualitySummary(
        totalCount: 0,
        potholeCount: 0,
        bumpCount: 0,
        confirmedCount: 0,
        unconfirmedCount: 0,
        severeCount: 0,
        score: 100,
        grade: RoadQualityGrade.good,
      );
    }

    int potholeCount = 0;
    int bumpCount = 0;
    int confirmedCount = 0;
    int unconfirmedCount = 0;
    int severeCount = 0;
    double totalPenalty = 0.0;

    for (final Hazard hazard in hazards) {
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

      final HazardSeverity severity = hazard.severity;
      if (severity == HazardSeverity.severe) {
        severeCount += 1;
      }

      totalPenalty += _penaltyFor(hazard, severity);
    }

    final int score = (100.0 - totalPenalty).round().clamp(0, 100);
    return AreaRoadQualitySummary(
      totalCount: hazards.length,
      potholeCount: potholeCount,
      bumpCount: bumpCount,
      confirmedCount: confirmedCount,
      unconfirmedCount: unconfirmedCount,
      severeCount: severeCount,
      score: score,
      grade: RoadQualityGrade.fromScore(score),
    );
  }

  /// Total number of hazards in the visible viewport.
  final int totalCount;

  /// Number of potholes (`çukur`) in the visible viewport.
  final int potholeCount;

  /// Number of speed bumps (`tümsek`) in the visible viewport.
  final int bumpCount;

  /// Number of confirmed active hazards (`HazardStatus.active`).
  final int confirmedCount;

  /// Number of pending unconfirmed hazards (`HazardStatus.unconfirmed`).
  final int unconfirmedCount;

  /// Number of severe hazards (`HazardSeverity.severe`).
  final int severeCount;

  /// Aggregated road-quality score in `[0, 100]`.
  final int score;

  /// Qualitative grade corresponding to [score].
  final RoadQualityGrade grade;

  /// Whether there are no hazards in the summarized viewport.
  bool get isEmpty => totalCount == 0;

  /// Whether at least one hazard is present in the summarized viewport.
  bool get isNotEmpty => totalCount > 0;

  static double _penaltyFor(Hazard hazard, HazardSeverity severity) {
    final double typeWeight = switch (hazard.type) {
      HazardType.pothole => 5.0,
      HazardType.bump => 2.5,
    };
    final double severityMultiplier = switch (severity) {
      HazardSeverity.mild => 0.75,
      HazardSeverity.moderate => 1.0,
      HazardSeverity.severe => 1.6,
    };
    final double statusMultiplier = switch (hazard.status) {
      HazardStatus.active => 1.4,
      HazardStatus.unconfirmed => 0.7,
      HazardStatus.possiblyFixed => 0.4,
    };
    return typeWeight * severityMultiplier * statusMultiplier;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AreaRoadQualitySummary &&
          runtimeType == other.runtimeType &&
          totalCount == other.totalCount &&
          potholeCount == other.potholeCount &&
          bumpCount == other.bumpCount &&
          confirmedCount == other.confirmedCount &&
          unconfirmedCount == other.unconfirmedCount &&
          severeCount == other.severeCount &&
          score == other.score &&
          grade == other.grade;

  @override
  int get hashCode => Object.hash(
    totalCount,
    potholeCount,
    bumpCount,
    confirmedCount,
    unconfirmedCount,
    severeCount,
    score,
    grade,
  );

  @override
  String toString() =>
      'AreaRoadQualitySummary(total: $totalCount, potholes: $potholeCount, '
      'bumps: $bumpCount, confirmed: $confirmedCount, '
      'unconfirmed: $unconfirmedCount, severe: $severeCount, '
      'score: $score, grade: $grade)';
}
