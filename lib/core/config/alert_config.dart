/// Immutable configuration for proximity hazard warnings while driving.
///
/// All tunable thresholds live here so alert engines and banners contain no
/// inline magic numbers.
final class AlertConfig {
  /// Creates an [AlertConfig] with tunable proximity-alert thresholds.
  const AlertConfig({
    this.alertRadiusM = 200.0,
    this.minSpeedKmh = 15.0,
    this.maxHeadingDeltaDeg = 45.0,
    this.cooldownDuration = const Duration(seconds: 30),
    this.bannerDuration = const Duration(seconds: 4),
    this.onlyConfirmedHazards = true,
  });

  /// Default thresholds for driver-safe proximity alerts.
  static const AlertConfig defaults = AlertConfig();

  /// Maximum great-circle distance in meters to trigger a warning.
  final double alertRadiusM;

  /// Minimum vehicle speed in km/h required to trigger a warning.
  final double minSpeedKmh;

  /// Maximum angular deviation in degrees from the current heading (`±deg`).
  final double maxHeadingDeltaDeg;

  /// Minimum duration before the same hazard id can trigger another alert.
  final Duration cooldownDuration;

  /// Duration the non-blocking alert banner stays visible before auto-dismiss.
  final Duration bannerDuration;

  /// Whether only confirmed (`active`) hazards may trigger warnings.
  final bool onlyConfirmedHazards;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AlertConfig &&
          runtimeType == other.runtimeType &&
          alertRadiusM == other.alertRadiusM &&
          minSpeedKmh == other.minSpeedKmh &&
          maxHeadingDeltaDeg == other.maxHeadingDeltaDeg &&
          cooldownDuration == other.cooldownDuration &&
          bannerDuration == other.bannerDuration &&
          onlyConfirmedHazards == other.onlyConfirmedHazards;

  @override
  int get hashCode => Object.hash(
    alertRadiusM,
    minSpeedKmh,
    maxHeadingDeltaDeg,
    cooldownDuration,
    bannerDuration,
    onlyConfirmedHazards,
  );
}
