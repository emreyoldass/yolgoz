import 'dart:math' as math;

import 'package:yolgoz/core/config/detection_config.dart';
import 'package:yolgoz/features/detection/domain/accel_sample.dart';

/// Immutable filtered sample projected onto the world vertical axis.
final class FilteredAccelSample {
  /// Creates a [FilteredAccelSample].
  const FilteredAccelSample({
    required this.verticalAccelMs2,
    required this.linearNormMs2,
    required this.timestamp,
  });

  /// Gravity-free acceleration projected onto the upward world vertical axis (m/s²).
  ///
  /// Positive values correspond to upward acceleration (e.g., climbing a speed
  /// bump or rebounding out of a pothole); negative values correspond to downward
  /// acceleration (e.g., wheel dropping into a pothole or descending a bump).
  final double verticalAccelMs2;

  /// Euclidean magnitude of the 3-axis linear acceleration vector (m/s²).
  final double linearNormMs2;

  /// Sample capture timestamp (UTC).
  final DateTime timestamp;
}

/// Removes gravity and projects 3-axis acceleration onto the vertical axis.
///
/// Uses an exponential low-pass filter to track the gravity vector regardless
/// of how the phone is oriented in the vehicle, then computes the dot product
/// of linear acceleration with the unit gravity vector.
final class VerticalAccelFilter {
  /// Creates a [VerticalAccelFilter] configured by [config].
  VerticalAccelFilter({this.config = DetectionConfig.defaults});

  /// Detection thresholds supplying `gravityFilterAlpha` and `minGravityNormMs2`.
  final DetectionConfig config;

  double? _gx;
  double? _gy;
  double? _gz;

  /// Processes a raw [AccelSample] and returns its vertical projection.
  ///
  /// Returns `null` if the sample contains non-finite values or the estimated
  /// gravity vector norm is below [DetectionConfig.minGravityNormMs2].
  FilteredAccelSample? apply(AccelSample sample) {
    if (!sample.x.isFinite || !sample.y.isFinite || !sample.z.isFinite) {
      return null;
    }

    final double gx;
    final double gy;
    final double gz;
    if (_gx == null || _gy == null || _gz == null) {
      gx = sample.x;
      gy = sample.y;
      gz = sample.z;
    } else {
      final double alpha = config.gravityFilterAlpha;
      final double beta = 1.0 - alpha;
      gx = alpha * _gx! + beta * sample.x;
      gy = alpha * _gy! + beta * sample.y;
      gz = alpha * _gz! + beta * sample.z;
    }
    _gx = gx;
    _gy = gy;
    _gz = gz;

    final double gravityNorm = math.sqrt(gx * gx + gy * gy + gz * gz);
    if (!gravityNorm.isFinite || gravityNorm < config.minGravityNormMs2) {
      return null;
    }

    final double lx = sample.x - gx;
    final double ly = sample.y - gy;
    final double lz = sample.z - gz;

    final double ux = gx / gravityNorm;
    final double uy = gy / gravityNorm;
    final double uz = gz / gravityNorm;

    final double vertical = lx * ux + ly * uy + lz * uz;
    final double linearNorm = math.sqrt(lx * lx + ly * ly + lz * lz);

    return FilteredAccelSample(
      verticalAccelMs2: vertical,
      linearNormMs2: linearNorm,
      timestamp: sample.timestamp.toUtc(),
    );
  }

  /// Clears the internal gravity estimate (for example, when restarting a trip).
  void reset() {
    _gx = null;
    _gy = null;
    _gz = null;
  }
}
