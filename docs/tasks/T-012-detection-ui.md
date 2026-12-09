# T-012 Auto-detection toggle UI, permission rationale, and field-test recorder
- Status: Backlog
- Milestone: M2
- Suggested worker: fast/cheap worker (UI)
- Branch: task/T-012-detection-ui
- Depends on: T-011 (foreground service), T-005 (map screen)

## Goal
Add a clear, glanceable auto-detection toggle on the map screen (off by default) with an in-app Turkish/English rationale explaining background sensing and battery/privacy guarantees before requesting notification/location permissions. Include a debug-only field-test recorder to capture real road samples for `tools/replay_data/`.

## Context / links
- `.agents/rules/05-security-privacy.md` (ask location & notification permission with in-app explanation first; app works in manual mode if denied; driver safety)
- `lib/features/map/presentation/map_screen.dart`
- `lib/features/detection/data/**` (T-011)

## Allowed files (only these may change)
- `lib/features/detection/presentation/**` (new)
- `lib/features/map/presentation/map_screen.dart` (only to place the detection toggle chip)
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/detection/presentation/**` (new)

## Acceptance criteria
- [ ] Compact, high-contrast auto-detection toggle chip on `MapScreen` showing active/paused/off state (off by default on fresh install).
- [ ] Tapping to enable first shows a localized rationale sheet explaining: only runs while driving, no route history stored, persistent notification shown while active.
- [ ] If permissions are denied, stays off with a non-blocking localized message; manual reporting continues working normally.
- [ ] All UI strings localized in `app_tr.arb` (default) and `app_en.arb` with regenerated `lib/app/l10n/generated/**`.
- [ ] Debug-only (`kDebugMode`) field-test capture toggle writes anonymized accelerometer + speed samples (no raw coordinates) to a local temp JSONL file so the owner can record real car rides for threshold tuning.
- [ ] Widget tests with fakes cover: off-by-default state, rationale sheet before start, start/stop toggle transitions, denied-permission fallback, and TR/EN strings.
- [ ] `flutter analyze` and `flutter test` pass.

## Out of scope
- Proximity alerts (M4), KVKK settings screen / delete-my-data UI (M4), threshold tuning UI.

## Questions for Chief

## Worker report

## Chief review
