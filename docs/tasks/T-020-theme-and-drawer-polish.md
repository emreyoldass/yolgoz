# T-020 Driving dark/light theme, theme selector, and drawer polish
- Status: Backlog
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
- [ ] `AppTheme.light` and `AppTheme.dark` define refined Material 3 driving palettes (dark scaffold `#121417`, elevated surfaces `#1C2026`, crisp card/dialog shapes, high-contrast traffic red/amber tones).
- [ ] `themeModeProvider` persists `ThemeMode` (`system`, `light`, `dark`) in `shared_preferences` under `'yolgoz_theme_mode'` (default `ThemeMode.system`, graceful in-memory fallback in tests) and is wired into `MaterialApp.router(themeMode: ...)`.
- [ ] `SettingsScreen` includes a localized Theme selector (`SegmentedButton<ThemeMode>` or clean 3-option control: Sistem / Açık / Koyu).
- [ ] `MapNavigationDrawer` features a polished YolGöz branded header card, grouped section titles (*Sürüş / Driving*, *Veri / Data*, *Uygulama / App*), and a Theme mode item cycling/showing current theme.
- [ ] Widget tests verify theme mode switching & persistence, drawer section headers & theme item, and TR/EN strings.
- [ ] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- AppBar removal, bottom dock / detail sheet / launcher icon (T-019).

## Questions for Chief

## Worker report

## Chief review
