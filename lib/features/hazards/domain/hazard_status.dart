/// Lifecycle status of an aggregated road hazard.
enum HazardStatus {
  /// Reported by fewer than 5 unique devices; shown passively until confirmed.
  unconfirmed,

  /// Confirmed by 5 or more unique devices and actively present on the road.
  active,

  /// Hazard not re-confirmed recently and possibly repaired.
  possiblyFixed,
}
