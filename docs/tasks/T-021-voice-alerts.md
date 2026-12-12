# T-021 Spoken Turkish/English proximity voice alerts (`flutter_tts`)
- Status: Done
- Milestone: M6
- Suggested worker: strong coder worker
- Branch: task/T-021-voice-alerts
- Depends on: T-016 (proximity alerts), T-017 (SettingsScreen)

## Goal
Speak concise, driver-safe Turkish/English voice warnings (*"İleride çukur var"* / *"İleride tümsek var"*; EN: *"Pothole ahead"* / *"Speed bump ahead"*) when `ProximityAlertsController` triggers an alert, using free on-device `flutter_tts` with a persistent voice-alerts toggle in Settings and graceful fallback when TTS is unavailable.

## Context / links
- `.agents/rules/05-security-privacy.md` (driver safety: eyes-free audio alerts while driving)
- `lib/features/alerts/presentation/alerts_providers.dart`
- `lib/features/settings/presentation/settings_screen.dart`

## Dependencies to add (only these)
- `flutter_tts`

## Allowed files (only these may change)
- `pubspec.yaml`, `pubspec.lock` (only `flutter_tts`)
- `lib/features/alerts/**`
- `lib/features/settings/presentation/settings_screen.dart` (only to add voice alerts switch)
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/alerts/**`
- `test/features/settings/presentation/settings_screen_test.dart`

## Acceptance criteria
- [x] `VoiceAlertSpeaker` interface + `FlutterTtsVoiceAlertSpeaker` using `flutter_tts` (sets `tr-TR` or `en-US` matching active locale, cancels/replaces overlapping utterances cleanly, never throws on unsupported platforms or missing TTS engines).
- [x] `voiceAlertsEnabledProvider` persisted in `shared_preferences` under `'yolgoz_voice_alerts_enabled'` (default `true`, graceful in-memory fallback in tests).
- [x] `ProximityAlertsController` speaks the localized warning (*"İleride çukur var"* / *"İleride tümsek var"*, or EN equivalents) when both proximity alerts and voice alerts are enabled, without blocking UI or requiring screen interaction.
- [x] `SettingsScreen` adds a localized **"Sesli Uyarılar" / "Voice Alerts"** `SwitchListTile` under the Proximity Alerts section (disabled when proximity alerts are off).
- [x] Unit and widget tests with a fake `VoiceAlertSpeaker` cover: Turkish & English spoken prompts, voice-off suppression, proximity-off suppression, Settings switch toggle + persistence, and graceful error handling.
- [x] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Custom voice packs, background-isolate TTS audio ducking, turn-by-turn navigation.

## Questions for Chief

## Worker report
- **What changed:**
  - Added `flutter_tts` dependency (`pubspec.yaml`, `pubspec.lock`).
  - Created `VoiceAlertSpeaker` interface and lazy-initialized `FlutterTtsVoiceAlertSpeaker` (`lib/features/alerts/data/voice_alert_speaker.dart`) that cancels overlapping speech via `stop()`, sets the BCP-47 language tag (`tr-TR` / `en-US`), speaks the text, and catches all platform/missing-engine errors gracefully.
  - Added `voiceAlertSpeakerProvider`, `VoiceAlertsEnabledController` / `voiceAlertsEnabledProvider` (persisted in `SharedPreferences` under `'yolgoz_voice_alerts_enabled'`, default `true`, in-memory fallback), and localized spoken prompt resolution in `lib/features/alerts/presentation/alerts_providers.dart`.
  - Wired `ProximityAlertsController` to speak localized pothole/bump warnings concurrently alongside the existing chime/haptic feedback when both proximity alerts and voice alerts are enabled, and to stop speech when disabled.
  - Added localized TR/EN voice alert strings and Settings switch copy to `app_tr.arb` / `app_en.arb` and regenerated l10n.
  - Added a localized **"Sesli Uyarılar" / "Voice Alerts"** `SwitchListTile` in `SettingsScreen` inside the Proximity Alerts card, disabled when proximity alerts are off.
- **Files touched:**
  - `pubspec.yaml`, `pubspec.lock`
  - `lib/features/alerts/data/voice_alert_speaker.dart`
  - `lib/features/alerts/presentation/alerts_providers.dart`
  - `lib/features/settings/presentation/settings_screen.dart`
  - `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/*`
  - `test/features/alerts/voice_alert_speaker_test.dart`
  - `test/features/settings/presentation/settings_screen_test.dart`
  - `docs/tasks/T-021-voice-alerts.md`
- **Tests added & verification:**
  - Added 7 unit tests in `test/features/alerts/voice_alert_speaker_test.dart` and 2 widget tests in `test/features/settings/presentation/settings_screen_test.dart` (9 new tests).
  - `flutter gen-l10n`, `dart format lib test`, `flutter analyze` (0 issues), and `flutter test` (221 passed) all succeeded.
- **Known limits:**
  - Uses default on-device TTS engine; custom voice packs and background-isolate audio ducking are out of scope per the task card.

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (only `flutter_tts` added; allowed files only), lazy-initialized `FlutterTtsVoiceAlertSpeaker` with graceful error handling and overlapping-utterance cancellation, `voiceAlertsEnabledProvider` persisted in `shared_preferences`, TR/EN spoken prompts wired into `ProximityAlertsController`, Settings **"Sesli Uyarılar"** switch disabled when proximity alerts are off, `flutter gen-l10n` (0 diff), `dart format` (0 changed), `flutter analyze` (0 issues), and `flutter test` (all passing).
