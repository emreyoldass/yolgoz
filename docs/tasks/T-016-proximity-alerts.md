# T-016 Proximity hazard warning engine and driver-safe alert banner
- Status: Backlog
- Milestone: M4
- Suggested worker: strong coder worker
- Branch: task/T-016-proximity-alerts
- Depends on: T-006 (hazards), T-010 (GPS stream), T-014 (road-sign markers)

## Goal
Warn drivers non-intrusively when approaching a confirmed (`active`) pothole or speed bump ahead while driving (`>= 15 km/h`), using a pure-Dart proximity/bearing engine, haptic/system-sound chime, and an auto-dismissing glanceable banner that requires zero screen interaction.

## Context / links
- `.agents/rules/05-security-privacy.md` (driver safety: no interaction requiring looking at screen while moving; no route history stored)
- `.agents/rules/01-architecture.md` (`domain` is pure Dart)
- `lib/features/hazards/domain/hazard.dart`, `lib/features/detection/domain/gps_fix.dart`

## Allowed files (only these may change)
- `lib/core/config/alert_config.dart` (new)
- `lib/features/alerts/**` (new)
- `lib/features/map/presentation/map_screen.dart` (only to mount `ProximityAlertBanner`)
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/alerts/**` (new)

## Acceptance criteria
- [ ] `lib/core/config/alert_config.dart`: immutable `AlertConfig` holding `alertRadiusM = 200.0`, `minSpeedKmh = 15.0`, `maxHeadingDeltaDeg = 45.0`, `cooldownDuration = Duration(seconds: 30)`, and `onlyConfirmedHazards = true`.
- [ ] `alerts/domain`: pure-Dart immutable `ProximityAlert` (`hazard`, `distanceMeters`, `triggeredAt`, coordinate-redacted `toString()`) and `ProximityAlertEngine`:
  - Triggers only when `speedKmh >= minSpeedKmh` and `hazard.status == HazardStatus.active` (never spams on passive `unconfirmed` hazards).
  - Computes Haversine distance (`<= alertRadiusM`) and forward bearing (when heading is known, only alerts for hazards within `±maxHeadingDeltaDeg` ahead).
  - Picks the closest eligible hazard and suppresses repeat alerts for the same `hazard.id` for `cooldownDuration` (30 s).
- [ ] `alerts/presentation`:
  - `alertsEnabledProvider` backed by `shared_preferences` (key `'yolgoz_proximity_alerts_enabled'`, default `true`, graceful fallback in tests).
  - `ProximityAlertBanner`: high-contrast, auto-dismissing (4 s) non-blocking banner showing the triangular road-sign icon + localized text (`"İleride Çukur — 150 m"` / `"Pothole ahead — 150 m"`) + optional system sound (`SystemSound.play(SystemSoundType.alert)`) & haptic feedback (`HapticFeedback.heavyImpact()`), requiring zero taps.
- [ ] Unit tests cover distance gating, speed gating, forward-cone heading filter, `unconfirmed` suppression, and 30 s per-hazard cooldown; widget tests cover banner rendering, auto-dismiss, and TR/EN strings.
- [ ] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Text-to-speech voice packs, turn-by-turn routing, Settings screen UI (T-017).

## Questions for Chief

## Worker report

## Chief review
