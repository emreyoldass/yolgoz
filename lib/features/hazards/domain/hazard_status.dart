/// Lifecycle status of an aggregated road hazard.
enum HazardStatus {
  /// Confirmed or recently reported hazard still present on the road.
  active,

  /// Hazard not re-confirmed recently and possibly repaired.
  possiblyFixed,
}
