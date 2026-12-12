import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/locale_provider.dart';
import 'package:yolgoz/core/config/alert_config.dart';
import 'package:yolgoz/features/alerts/data/voice_alert_speaker.dart';
import 'package:yolgoz/features/alerts/domain/proximity_alert.dart';
import 'package:yolgoz/features/alerts/domain/proximity_alert_engine.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

/// SharedPreferences key storing the voice-alerts enabled preference.
const String voiceAlertsPreferenceKey = 'yolgoz_voice_alerts_enabled';

/// Persistence contract for the proximity-alerts enabled preference.
abstract interface class AlertsPreferenceStore {
  /// Returns `true` when proximity alerts are enabled (defaults to `true`).
  Future<bool> isEnabled();

  /// Persists whether proximity alerts are [enabled].
  Future<void> setEnabled(bool enabled);
}

/// [AlertsPreferenceStore] backed by [SharedPreferences].
///
/// Falls back to an in-memory boolean if platform channels are unavailable
/// (for example, in widget tests that do not mock `shared_preferences`).
final class SharedPreferencesAlertsPreferenceStore
    implements AlertsPreferenceStore {
  /// Creates a [SharedPreferencesAlertsPreferenceStore].
  SharedPreferencesAlertsPreferenceStore({
    this.preferenceKey = defaultPreferenceKey,
  });

  /// Storage key used in [SharedPreferences].
  static const String defaultPreferenceKey = 'yolgoz_proximity_alerts_enabled';

  /// Preference key storing the boolean enabled flag.
  final String preferenceKey;

  bool _fallbackEnabled = true;

  @override
  Future<bool> isEnabled() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(preferenceKey) ?? _fallbackEnabled;
    } on Object {
      return _fallbackEnabled;
    }
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    _fallbackEnabled = enabled;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(preferenceKey, enabled);
    } on Object {
      // Fallback flag already updated in memory.
    }
  }
}

/// Side-effect callback invoked when a [ProximityAlert] fires.
typedef AlertFeedbackCallback = Future<void> Function(ProximityAlert alert);

/// Default non-intrusive audio + haptic chime for proximity warnings.
Future<void> defaultAlertFeedback(ProximityAlert _) async {
  try {
    await SystemSound.play(SystemSoundType.alert);
  } on Object {
    // Ignore when platform sound channels are unavailable (e.g. headless tests).
  }
  try {
    await HapticFeedback.heavyImpact();
  } on Object {
    // Ignore when platform haptics are unavailable.
  }
}

/// Provides the immutable [AlertConfig] thresholds.
final Provider<AlertConfig> alertConfigProvider = Provider<AlertConfig>((
  Ref ref,
) {
  return AlertConfig.defaults;
});

/// Provides the [AlertsPreferenceStore] backing proximity-alert persistence.
final Provider<AlertsPreferenceStore> alertsPreferenceStoreProvider =
    Provider<AlertsPreferenceStore>((Ref ref) {
      return SharedPreferencesAlertsPreferenceStore();
    });

/// Provides the audio/haptic feedback callback invoked when an alert fires.
final Provider<AlertFeedbackCallback> alertFeedbackProvider =
    Provider<AlertFeedbackCallback>((Ref ref) {
      return defaultAlertFeedback;
    });

/// Provides the on-device [VoiceAlertSpeaker] for spoken proximity alerts.
final Provider<VoiceAlertSpeaker> voiceAlertSpeakerProvider =
    Provider<VoiceAlertSpeaker>((Ref ref) {
      final VoiceAlertSpeaker speaker = FlutterTtsVoiceAlertSpeaker();
      ref.onDispose(() {
        unawaited(speaker.dispose());
      });
      return speaker;
    });

/// Controls whether spoken voice alerts are enabled, persisted in
/// [SharedPreferences] under [voiceAlertsPreferenceKey].
///
/// Defaults to `true` and falls back to in-memory state when platform channels
/// are unavailable (for example, in tests without mocked preferences).
final class VoiceAlertsEnabledController extends Notifier<bool> {
  bool _hasUserOverride = false;

  @override
  bool build() {
    _hasUserOverride = false;
    unawaited(_loadPersistedValue());
    return true;
  }

  Future<void> _loadPersistedValue() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final bool? stored = prefs.getBool(voiceAlertsPreferenceKey);
      if (stored != null && ref.mounted && !_hasUserOverride) {
        state = stored;
      }
    } on Object {
      // Keep default in-memory value when SharedPreferences is unavailable.
    }
  }

  /// Updates and persists whether voice alerts are [enabled].
  Future<void> setEnabled(bool enabled) async {
    _hasUserOverride = true;
    state = enabled;
    if (!enabled) {
      unawaited(_stopVoiceSafely());
    }
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(voiceAlertsPreferenceKey, enabled);
    } on Object {
      // Fallback state already updated in memory.
    }
  }

  Future<void> _stopVoiceSafely() async {
    try {
      await ref.read(voiceAlertSpeakerProvider).stop();
    } on Object {
      // Voice stop is best-effort.
    }
  }
}

/// Exposes whether spoken proximity voice alerts are enabled (default `true`).
final NotifierProvider<VoiceAlertsEnabledController, bool>
voiceAlertsEnabledProvider =
    NotifierProvider<VoiceAlertsEnabledController, bool>(
      VoiceAlertsEnabledController.new,
    );

/// Resolves the BCP-47 TTS language tag for the active [locale].
String voiceAlertLanguageTagForLocale(Locale locale) {
  return locale.languageCode == 'en' ? 'en-US' : 'tr-TR';
}

/// Resolves the concise, localized spoken warning for [alert] in [locale].
String voiceAlertMessageForAlert(ProximityAlert alert, Locale locale) {
  final Locale resolved = locale.languageCode == 'en'
      ? const Locale('en')
      : const Locale('tr');
  final AppLocalizations l10n = lookupAppLocalizations(resolved);
  return switch (alert.hazard.type) {
    HazardType.pothole => l10n.voiceAlertPotholeAhead,
    HazardType.bump => l10n.voiceAlertBumpAhead,
  };
}

/// Provides the pure-Dart [ProximityAlertEngine].
final Provider<ProximityAlertEngine> proximityAlertEngineProvider =
    Provider<ProximityAlertEngine>((Ref ref) {
      final AlertConfig config = ref.watch(alertConfigProvider);
      return ProximityAlertEngine(config: config);
    });

/// Immutable UI state for proximity hazard warnings.
final class ProximityAlertsState {
  /// Creates a [ProximityAlertsState].
  const ProximityAlertsState({this.isEnabled = true, this.activeAlert});

  /// Whether proximity hazard alerts are currently enabled.
  final bool isEnabled;

  /// Currently displayed alert banner, or `null` when idle.
  final ProximityAlert? activeAlert;

  /// Returns a copy of this state with updated fields.
  ProximityAlertsState copyWith({
    bool? isEnabled,
    ProximityAlert? activeAlert,
    bool clearActiveAlert = false,
  }) {
    return ProximityAlertsState(
      isEnabled: isEnabled ?? this.isEnabled,
      activeAlert: clearActiveAlert ? null : (activeAlert ?? this.activeAlert),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProximityAlertsState &&
          runtimeType == other.runtimeType &&
          isEnabled == other.isEnabled &&
          activeAlert == other.activeAlert;

  @override
  int get hashCode => Object.hash(isEnabled, activeAlert);
}

/// Manages proximity alert preference state, active banner, and auto-dismiss.
///
/// Intentionally does not spin up GPS streams during initial map render so
/// map/report/hazards flows remain lightweight when driving mode is inactive.
final class ProximityAlertsController extends Notifier<ProximityAlertsState> {
  Timer? _dismissTimer;
  bool _hasExplicitToggle = false;

  @override
  ProximityAlertsState build() {
    ref.onDispose(_cancelDismissTimer);
    unawaited(_loadPreference());
    return const ProximityAlertsState();
  }

  /// Updates whether proximity alerts are [enabled] and persists the setting.
  Future<void> setEnabled(bool enabled) async {
    _hasExplicitToggle = true;
    if (!enabled) {
      _cancelDismissTimer();
      unawaited(_stopVoiceSafely());
    }
    state = state.copyWith(isEnabled: enabled, clearActiveAlert: !enabled);
    await ref.read(alertsPreferenceStoreProvider).setEnabled(enabled);
  }

  /// Evaluates [position] against [hazards] and displays a banner if triggered.
  ProximityAlert? evaluatePosition({
    required GpsFix position,
    required List<Hazard> hazards,
    double? headingDeg,
  }) {
    if (!state.isEnabled) {
      return null;
    }
    final ProximityAlertEngine engine = ref.read(proximityAlertEngineProvider);
    final ProximityAlert? alert = engine.evaluate(
      position: position,
      hazards: hazards,
      headingDeg: headingDeg,
    );
    if (alert != null) {
      showAlert(alert);
    }
    return alert;
  }

  /// Displays [alert], triggers audio/haptic feedback, and schedules auto-dismiss.
  void showAlert(ProximityAlert alert) {
    if (!state.isEnabled) {
      return;
    }
    _cancelDismissTimer();
    state = state.copyWith(activeAlert: alert);
    unawaited(_triggerFeedback(alert));

    final Duration duration = ref.read(alertConfigProvider).bannerDuration;
    _dismissTimer = Timer(duration, () {
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(clearActiveAlert: true);
    });
  }

  /// Immediately clears any active alert banner and cancels its dismiss timer.
  void dismissAlert() {
    _cancelDismissTimer();
    if (state.activeAlert != null) {
      state = state.copyWith(clearActiveAlert: true);
    }
  }

  Future<void> _loadPreference() async {
    final bool enabled = await ref
        .read(alertsPreferenceStoreProvider)
        .isEnabled();
    if (!ref.mounted || _hasExplicitToggle) {
      return;
    }
    if (state.isEnabled != enabled) {
      if (!enabled) {
        _cancelDismissTimer();
      }
      state = state.copyWith(isEnabled: enabled, clearActiveAlert: !enabled);
    }
  }

  Future<void> _triggerFeedback(ProximityAlert alert) async {
    await Future.wait<void>(<Future<void>>[
      _playChimeAndHaptics(alert),
      _speakAlert(alert),
    ]);
  }

  Future<void> _playChimeAndHaptics(ProximityAlert alert) async {
    try {
      await ref.read(alertFeedbackProvider)(alert);
    } on Object {
      // Feedback is best-effort and must never break UI state.
    }
  }

  Future<void> _speakAlert(ProximityAlert alert) async {
    if (!ref.mounted || !state.isEnabled) {
      return;
    }
    if (!ref.read(voiceAlertsEnabledProvider)) {
      return;
    }
    try {
      final Locale locale = ref.read(localeProvider);
      final String languageTag = voiceAlertLanguageTagForLocale(locale);
      final String message = voiceAlertMessageForAlert(alert, locale);
      await ref
          .read(voiceAlertSpeakerProvider)
          .speak(message, languageTag: languageTag);
    } on Object {
      // Voice feedback is best-effort and must never break UI state.
    }
  }

  Future<void> _stopVoiceSafely() async {
    try {
      await ref.read(voiceAlertSpeakerProvider).stop();
    } on Object {
      // Voice stop is best-effort.
    }
  }

  void _cancelDismissTimer() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
  }
}

/// Provides the [ProximityAlertsController] and its [ProximityAlertsState].
final NotifierProvider<ProximityAlertsController, ProximityAlertsState>
proximityAlertsControllerProvider =
    NotifierProvider<ProximityAlertsController, ProximityAlertsState>(
      ProximityAlertsController.new,
    );

/// Reactive boolean indicating whether proximity alerts are enabled.
final Provider<bool> alertsEnabledProvider = Provider<bool>((Ref ref) {
  return ref.watch(
    proximityAlertsControllerProvider.select(
      (ProximityAlertsState state) => state.isEnabled,
    ),
  );
});
