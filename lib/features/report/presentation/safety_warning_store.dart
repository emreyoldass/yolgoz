import 'package:shared_preferences/shared_preferences.dart';

/// Persistence contract for the one-time driver-safety warning flag.
abstract interface class SafetyWarningStore {
  /// Returns `true` if the user has already acknowledged the safety warning.
  Future<bool> hasSeenWarning();

  /// Marks the driver-safety warning as acknowledged.
  Future<void> markWarningSeen();
}

/// [SafetyWarningStore] backed by [SharedPreferences].
///
/// Falls back to an in-memory flag if platform channels are unavailable
/// (for example, in widget tests that do not mock `shared_preferences`).
final class SharedPreferencesSafetyWarningStore implements SafetyWarningStore {
  /// Creates a [SharedPreferencesSafetyWarningStore].
  SharedPreferencesSafetyWarningStore({
    this.preferenceKey = defaultPreferenceKey,
  });

  /// Storage key used in [SharedPreferences].
  static const String defaultPreferenceKey =
      'yolgoz_manual_report_safety_warning_seen';

  /// Preference key storing the boolean acknowledgment flag.
  final String preferenceKey;

  bool _fallbackSeen = false;

  @override
  Future<bool> hasSeenWarning() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(preferenceKey) ?? _fallbackSeen;
    } on Object {
      return _fallbackSeen;
    }
  }

  @override
  Future<void> markWarningSeen() async {
    _fallbackSeen = true;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(preferenceKey, true);
    } on Object {
      // Fallback flag already updated in memory.
    }
  }
}
