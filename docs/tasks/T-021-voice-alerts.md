# T-021 Spoken Turkish/English proximity voice alerts (`flutter_tts`)
- Status: Backlog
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
- [ ] `VoiceAlertSpeaker` interface + `FlutterTtsVoiceAlertSpeaker` using `flutter_tts` (sets `tr-TR` or `en-US` matching active locale, cancels/replaces overlapping utterances cleanly, never throws on unsupported platforms or missing TTS engines).
- [ ] `voiceAlertsEnabledProvider` persisted in `shared_preferences` under `'yolgoz_voice_alerts_enabled'` (default `true`, graceful in-memory fallback in tests).
- [ ] `ProximityAlertsController` speaks the localized warning (*"İleride çukur var"* / *"İleride tümsek var"*, or EN equivalents) when both proximity alerts and voice alerts are enabled, without blocking UI or requiring screen interaction.
- [ ] `SettingsScreen` adds a localized **"Sesli Uyarılar" / "Voice Alerts"** `SwitchListTile` under the Proximity Alerts section (disabled when proximity alerts are off).
- [ ] Unit and widget tests with a fake `VoiceAlertSpeaker` cover: Turkish & English spoken prompts, voice-off suppression, proximity-off suppression, Settings switch toggle + persistence, and graceful error handling.
- [ ] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Custom voice packs, background-isolate TTS audio ducking, turn-by-turn navigation.

## Questions for Chief

## Worker report

## Chief review
