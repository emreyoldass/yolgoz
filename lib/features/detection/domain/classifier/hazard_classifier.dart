import 'package:yolgoz/core/config/detection_config.dart';
import 'package:yolgoz/features/detection/domain/filters/vertical_accel_filter.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

/// Extracted vertical-acceleration summary over a single sliding window.
final class WindowFeatures {
  /// Creates a [WindowFeatures] snapshot.
  const WindowFeatures({
    required this.minVertical,
    required this.minAt,
    required this.maxVertical,
    required this.maxAt,
    required this.peakToPeak,
    required this.maxLinearNorm,
    required this.sampleCount,
  });

  /// Minimum vertical acceleration in the window (m/s²).
  final double minVertical;

  /// Timestamp of [minVertical].
  final DateTime minAt;

  /// Maximum vertical acceleration in the window (m/s²).
  final double maxVertical;

  /// Timestamp of [maxVertical].
  final DateTime maxAt;

  /// Difference `maxVertical - minVertical` (m/s²).
  final double peakToPeak;

  /// Maximum 3-axis linear acceleration magnitude in the window (m/s²).
  final double maxLinearNorm;

  /// Number of samples evaluated in the window.
  final int sampleCount;
}

/// Classification output for a single analysis window.
final class HazardClassification {
  /// Creates a [HazardClassification].
  const HazardClassification({required this.type, required this.magnitude});

  /// Classified road hazard type.
  final HazardType type;

  /// Peak-to-peak vertical acceleration magnitude in m/s².
  final double magnitude;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HazardClassification &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          magnitude == other.magnitude;

  @override
  int get hashCode => Object.hash(type, magnitude);
}

/// Pure rule-based classifier for vertical acceleration windows.
///
/// - Pothole: sharp downward spike followed by upward rebound.
/// - Speed bump: upward spike followed by downward drop.
final class HazardWindowClassifier {
  /// Creates a [HazardWindowClassifier] using [config].
  const HazardWindowClassifier({this.config = DetectionConfig.defaults});

  /// Threshold configuration for pothole vs bump classification.
  final DetectionConfig config;

  /// Extracts peak features from a non-empty [window], or returns `null` if empty.
  WindowFeatures? extractFeatures(List<FilteredAccelSample> window) {
    if (window.isEmpty) {
      return null;
    }

    FilteredAccelSample minSample = window.first;
    FilteredAccelSample maxSample = window.first;
    double maxLinearNorm = window.first.linearNormMs2;

    for (int i = 1; i < window.length; i++) {
      final FilteredAccelSample sample = window[i];
      if (sample.verticalAccelMs2 < minSample.verticalAccelMs2) {
        minSample = sample;
      }
      if (sample.verticalAccelMs2 > maxSample.verticalAccelMs2) {
        maxSample = sample;
      }
      if (sample.linearNormMs2 > maxLinearNorm) {
        maxLinearNorm = sample.linearNormMs2;
      }
    }

    return WindowFeatures(
      minVertical: minSample.verticalAccelMs2,
      minAt: minSample.timestamp,
      maxVertical: maxSample.verticalAccelMs2,
      maxAt: maxSample.timestamp,
      peakToPeak: maxSample.verticalAccelMs2 - minSample.verticalAccelMs2,
      maxLinearNorm: maxLinearNorm,
      sampleCount: window.length,
    );
  }

  /// Classifies [window] into a [HazardClassification], or `null` if road is normal.
  HazardClassification? classifyWindow(List<FilteredAccelSample> window) {
    if (window.length < 2) {
      return null;
    }

    final WindowFeatures? features = extractFeatures(window);
    if (features == null) {
      return null;
    }

    if (features.maxLinearNorm > config.maxHandlingAccelMs2) {
      return null;
    }

    if (features.minAt.isBefore(features.maxAt)) {
      final Duration gap = features.maxAt.difference(features.minAt);
      if (gap <= config.maxPeakOrderGap &&
          features.minVertical <= -config.potholeDownwardThresholdMs2 &&
          features.maxVertical >= config.potholeReboundThresholdMs2 &&
          features.peakToPeak >= config.potholeMinPeakToPeakMs2) {
        return HazardClassification(
          type: HazardType.pothole,
          magnitude: features.peakToPeak,
        );
      }
    } else if (features.maxAt.isBefore(features.minAt)) {
      final Duration gap = features.minAt.difference(features.maxAt);
      if (gap <= config.maxPeakOrderGap &&
          features.maxVertical >= config.bumpUpwardThresholdMs2 &&
          features.minVertical <= -config.bumpDropThresholdMs2 &&
          features.peakToPeak >= config.bumpMinPeakToPeakMs2) {
        return HazardClassification(
          type: HazardType.bump,
          magnitude: features.peakToPeak,
        );
      }
    }

    return null;
  }
}
