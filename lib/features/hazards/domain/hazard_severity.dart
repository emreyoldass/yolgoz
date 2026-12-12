/// Severity level of a road hazard derived from impact magnitude or confidence.
enum HazardSeverity {
  /// Low-impact or low-confidence hazard.
  mild,

  /// Medium-impact or moderate-confidence hazard.
  moderate,

  /// High-impact or high-confidence hazard.
  severe;

  /// Sensor peak impact magnitude threshold (`m/s²`) for [moderate] severity.
  static const double moderateMagnitudeThreshold = 9.0;

  /// Sensor peak impact magnitude threshold (`m/s²`) for [severe] severity.
  static const double severeMagnitudeThreshold = 14.0;

  /// Confidence threshold for [moderate] severity when magnitude is absent.
  static const double moderateConfidenceThreshold = 0.4;

  /// Confidence threshold for [severe] severity when magnitude is absent.
  static const double severeConfidenceThreshold = 0.8;

  /// Classifies severity deterministically from optional [maxMagnitude] and
  /// [confidence].
  ///
  /// When [maxMagnitude] is provided, finite, and non-negative, it takes
  /// precedence:
  /// - `< 9.0` -> [mild]
  /// - `9.0..13.99` -> [moderate]
  /// - `>= 14.0` -> [severe]
  ///
  /// Otherwise falls back to [confidence]:
  /// - `< 0.4` -> [mild]
  /// - `0.4..0.79` -> [moderate]
  /// - `>= 0.8` -> [severe]
  static HazardSeverity fromMetrics({
    double? maxMagnitude,
    required double confidence,
  }) {
    if (maxMagnitude != null && maxMagnitude.isFinite && maxMagnitude >= 0.0) {
      if (maxMagnitude < moderateMagnitudeThreshold) {
        return HazardSeverity.mild;
      }
      if (maxMagnitude < severeMagnitudeThreshold) {
        return HazardSeverity.moderate;
      }
      return HazardSeverity.severe;
    }

    if (!confidence.isFinite || confidence < moderateConfidenceThreshold) {
      return HazardSeverity.mild;
    }
    if (confidence < severeConfidenceThreshold) {
      return HazardSeverity.moderate;
    }
    return HazardSeverity.severe;
  }
}
