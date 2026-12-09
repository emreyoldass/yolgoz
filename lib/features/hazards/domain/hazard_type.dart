/// Kind of road surface hazard detected or reported.
enum HazardType {
  /// A pothole or sharp road depression (`çukur`).
  pothole('pothole'),

  /// A speed bump or raised road hump (`tümsek`).
  bump('bump');

  const HazardType(this.wireValue);

  /// Canonical database string representation (`'pothole'` or `'bump'`).
  final String wireValue;

  /// Parses [raw] into a [HazardType], or returns `null` if unknown.
  static HazardType? tryParse(String? raw) => switch (raw) {
    'pothole' => HazardType.pothole,
    'bump' => HazardType.bump,
    _ => null,
  };
}
