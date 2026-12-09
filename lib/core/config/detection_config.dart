/// Immutable configuration for sensor-based pothole and speed-bump detection.
///
/// All tunable thresholds live here so filters and classifiers contain no inline
/// magic numbers. Changes to thresholds require a Chief-approved task card.
final class DetectionConfig {
  /// Creates a [DetectionConfig] with tunable pipeline thresholds.
  const DetectionConfig({
    this.minSpeedKmh = 15.0,
    this.maxGpsAccuracyM = 25.0,
    this.sampleRateHz = 50,
    this.gravityFilterAlpha = 0.9,
    this.minGravityNormMs2 = 1.0,
    this.windowDuration = const Duration(milliseconds: 1000),
    this.potholeDownwardThresholdMs2 = 3.5,
    this.potholeReboundThresholdMs2 = 2.5,
    this.potholeMinPeakToPeakMs2 = 7.0,
    this.bumpUpwardThresholdMs2 = 3.2,
    this.bumpDropThresholdMs2 = 2.2,
    this.bumpMinPeakToPeakMs2 = 6.0,
    this.maxPeakOrderGap = const Duration(milliseconds: 600),
    this.maxHandlingAccelMs2 = 35.0,
    this.debounceDuration = const Duration(seconds: 2),
    this.debounceDistanceM = 10.0,
    this.maxGpsAge = const Duration(seconds: 5),
  });

  /// Default calibrated thresholds for vehicle-mounted Android phones.
  static const DetectionConfig defaults = DetectionConfig();

  /// Minimum vehicle speed in km/h required before emitting hazard events.
  final double minSpeedKmh;

  /// Maximum allowed horizontal GPS accuracy radius in meters.
  final double maxGpsAccuracyM;

  /// Target accelerometer sampling frequency in Hertz.
  final int sampleRateHz;

  /// Exponential low-pass filter factor used to estimate the gravity vector.
  final double gravityFilterAlpha;

  /// Minimum gravity vector magnitude in m/s² required for vertical projection.
  final double minGravityNormMs2;

  /// Sliding analysis window duration for peak extraction.
  final Duration windowDuration;

  /// Minimum downward vertical acceleration magnitude (m/s²) for a pothole drop.
  final double potholeDownwardThresholdMs2;

  /// Minimum upward vertical rebound acceleration (m/s²) after a pothole drop.
  final double potholeReboundThresholdMs2;

  /// Minimum peak-to-peak vertical swing (m/s²) required for a pothole.
  final double potholeMinPeakToPeakMs2;

  /// Minimum upward vertical acceleration (m/s²) for a speed-bump climb.
  final double bumpUpwardThresholdMs2;

  /// Minimum downward vertical drop magnitude (m/s²) after a speed-bump crest.
  final double bumpDropThresholdMs2;

  /// Minimum peak-to-peak vertical swing (m/s²) required for a speed bump.
  final double bumpMinPeakToPeakMs2;

  /// Maximum elapsed time between primary impact peak and rebound/drop peak.
  final Duration maxPeakOrderGap;

  /// Upper bound on linear acceleration norm (m/s²) to reject phone drops.
  final double maxHandlingAccelMs2;

  /// Minimum elapsed time between two emitted hazard events.
  final Duration debounceDuration;

  /// Minimum travel distance in meters between two emitted hazard events.
  final double debounceDistanceM;

  /// Maximum age of the latest GPS fix before it is treated as stale.
  final Duration maxGpsAge;
}
