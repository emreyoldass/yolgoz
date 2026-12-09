/// Lifecycle state of automatic sensor-based hazard detection.
enum DetectionStatus {
  /// Automatic detection is turned off.
  stopped,

  /// Actively sampling and classifying while moving in a vehicle.
  running,

  /// Enabled by user, temporarily paused while stationary to save battery.
  pausedStationary,

  /// Automatic background detection is not supported on this platform.
  unsupported,
}
