# T-020 Driving dark/light theme, theme selector, and drawer polish
- Status: Done
- Milestone: M4
- Suggested worker: fast/cheap worker (UI)
- Branch: task/T-020-theme-and-drawer-polish
- Depends on: T-017 (SettingsScreen), T-018 (MapNavigationDrawer)

## Goal
Upgrade `AppTheme` with a night-driving-friendly dark palette and crisp light palette, add a persistent Theme Mode selector (System / Light / Dark) in `SettingsScreen` and `MapNavigationDrawer`, and polish `MapNavigationDrawer` with a branded YolGöz header and clear section groupings (*Sürüş*, *Bildirimler*, *Uygulama*).

## Context / links
- `lib/app/theme/app_theme.dart`, `lib/app/app.dart`
- `lib/features/settings/presentation/settings_screen.dart`
- `lib/features/map/presentation/map_navigation_drawer.dart`
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`

## Allowed files (only these may change)
- `lib/app/theme/app_theme.dart`
- `lib/app/theme/theme_mode_provider.dart` (new)
- `lib/app/app.dart`
- `lib/features/settings/presentation/settings_screen.dart`
- `lib/features/map/presentation/map_navigation_drawer.dart`
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/settings/presentation/settings_screen_test.dart`
- `test/features/map/presentation/map_navigation_drawer_test.dart`
- `test/app/app_test.dart`

## Acceptance criteria
- [x] `AppTheme.light` and `AppTheme.dark` define refined Material 3 driving palettes (dark scaffold `#121417`, elevated surfaces `#1C2026`, crisp card/dialog shapes, high-contrast traffic red/amber tones).
- [x] `themeModeProvider` persists `ThemeMode` (`system`, `light`, `dark`) in `shared_preferences` under `'yolgoz_theme_mode'` (default `ThemeMode.system`, graceful in-memory fallback in tests) and is wired into `MaterialApp.router(themeMode: ...)`.
- [x] `SettingsScreen` includes a localized Theme selector (`SegmentedButton<ThemeMode>` or clean 3-option control: Sistem / Açık / Koyu).
- [x] `MapNavigationDrawer` features a polished YolGöz branded header card, grouped section titles (*Sürüş / Driving*, *Veri / Data*, *Uygulama / App*), and a Theme mode item cycling/showing current theme.
- [x] Widget tests verify theme mode switching & persistence, drawer section headers & theme item, and TR/EN strings.
- [x] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- AppBar removal, bottom dock / detail sheet / launcher icon (T-019).

## Questions for Chief

## Worker report
- **What changed**:
  - Upgraded `AppTheme.light` and `AppTheme.dark` in `lib/app/theme/app_theme.dart` with refined Material 3 driving palettes: traffic orange seed (`#E65100`), rounded `CardThemeData` (radius 16) and `DialogThemeData` (radius 20), clean `AppBarTheme`, and a night-driving dark palette (`#121417` scaffold, `#1C2026` elevated card/dialog surface, `#EF5350` traffic red, `#FFB300` traffic amber).
  - Added `lib/app/theme/theme_mode_provider.dart` with `ThemeModeStore`, `SharedPreferencesThemeModeStore` (`'yolgoz_theme_mode'`, graceful in-memory fallback), `ThemeModeController` (`setThemeMode`, `cycleThemeMode`), and `themeModeProvider`, wired into `MaterialApp.router(themeMode: ...)` in `lib/app/app.dart`.
  - Added a localized Theme card with `SegmentedButton<ThemeMode>` (Sistem / Açık / Koyu; EN: System / Light / Dark) at the top of `SettingsScreen`.
  - Polished `MapNavigationDrawer` with a branded gradient header banner, clear section headers (*Sürüş / Driving*, *Veri / Data*, *Uygulama / App*), and a Theme mode item (`themeItemKey`) displaying and cycling the active theme while preserving all existing widget keys.
  - Added all TR/EN localization strings and regenerated `lib/app/l10n/generated/**`.
- **Files touched**:
  - `lib/app/theme/app_theme.dart`
  - `lib/app/theme/theme_mode_provider.dart` (new)
  - `lib/app/app.dart`
  - `lib/features/settings/presentation/settings_screen.dart`
  - `lib/features/map/presentation/map_navigation_drawer.dart`
  - `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
  - `test/features/settings/presentation/settings_screen_test.dart`
  - `test/features/map/presentation/map_navigation_drawer_test.dart`
  - `test/app/app_test.dart`
  - `docs/tasks/T-020-theme-and-drawer-polish.md`
- **Tests & verification**:
  - Added/updated tests for TR/EN theme selector labels, `SharedPreferences` theme persistence across `ProviderScope` restarts, drawer section headers & theme cycling, and `YolGozApp` `themeMode` + dark palette wiring.
  - `flutter gen-l10n`, `dart format lib test`, `flutter analyze` (0 issues), and `flutter test` (212/212 passed).
- **Known limits**: None.

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only), night-driving dark/light `AppTheme` (`#121417`/`#1C2026`, traffic red/amber accents), `themeModeProvider` persisted in `shared_preferences` wired into `YolGozApp`, localized `SegmentedButton<ThemeMode>` in `SettingsScreen`, branded gradient header + grouped sections (*Sürüş / Veri / Uygulama*) + theme switcher in `MapNavigationDrawer`, `flutter gen-l10n` (0 diff), `dart format` (0 changed), `flutter analyze` (0 issues), and `flutter test` (212/212 passed).
