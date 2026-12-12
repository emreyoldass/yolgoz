import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences key storing the user's selected [ThemeMode].
const String themeModePreferenceKey = 'yolgoz_theme_mode';

/// Persistence contract for reading and writing the selected [ThemeMode].
abstract interface class ThemeModeStore {
  /// Reads the persisted [ThemeMode], or returns `null` if none is stored.
  Future<ThemeMode?> read();

  /// Persists [mode].
  Future<void> write(ThemeMode mode);
}

/// [ThemeModeStore] backed by [SharedPreferences] with graceful fallback
/// when platform channels are unavailable (e.g. in isolated widget tests).
final class SharedPreferencesThemeModeStore implements ThemeModeStore {
  /// Creates a [SharedPreferencesThemeModeStore].
  const SharedPreferencesThemeModeStore();

  @override
  Future<ThemeMode?> read() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return _decodeThemeMode(prefs.getString(themeModePreferenceKey));
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(ThemeMode mode) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(themeModePreferenceKey, _encodeThemeMode(mode));
    } on Object {
      // Fallback state is already updated in memory.
    }
  }
}

ThemeMode? _decodeThemeMode(String? raw) {
  return switch (raw) {
    'system' => ThemeMode.system,
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => null,
  };
}

String _encodeThemeMode(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => 'system',
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
  };
}

/// Provides the [ThemeModeStore] used to persist theme preferences.
final Provider<ThemeModeStore> themeModeStoreProvider =
    Provider<ThemeModeStore>((Ref ref) {
      return const SharedPreferencesThemeModeStore();
    });

/// Controls the active application [ThemeMode] and persists changes via
/// [themeModeStoreProvider].
final class ThemeModeController extends Notifier<ThemeMode> {
  bool _hasUserOverride = false;

  @override
  ThemeMode build() {
    _hasUserOverride = false;
    unawaited(_loadPersistedThemeMode());
    return ThemeMode.system;
  }

  Future<void> _loadPersistedThemeMode() async {
    final ThemeMode? stored = await ref.read(themeModeStoreProvider).read();
    if (stored != null && ref.mounted && !_hasUserOverride) {
      state = stored;
    }
  }

  /// Updates the active [ThemeMode] to [mode] and persists it.
  Future<void> setThemeMode(ThemeMode mode) async {
    _hasUserOverride = true;
    state = mode;
    await ref.read(themeModeStoreProvider).write(mode);
  }

  /// Cycles through `system -> light -> dark -> system` and persists the choice.
  Future<void> cycleThemeMode() {
    final ThemeMode next = switch (state) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    return setThemeMode(next);
  }
}

/// Provides the active [ThemeMode] and its [ThemeModeController].
final NotifierProvider<ThemeModeController, ThemeMode> themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);
