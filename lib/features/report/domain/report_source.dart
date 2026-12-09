/// Origin of a road hazard report.
enum ReportSource {
  /// Automatically detected from phone motion sensors.
  sensor('sensor'),

  /// Manually submitted by the user.
  manual('manual');

  const ReportSource(this.wireValue);

  /// Canonical database string representation (`'sensor'` or `'manual'`).
  final String wireValue;

  /// Parses [raw] into a [ReportSource], or returns `null` if unknown.
  static ReportSource? tryParse(String? raw) => switch (raw) {
    'sensor' => ReportSource.sensor,
    'manual' => ReportSource.manual,
    _ => null,
  };
}
