# T-012 Auto-detection toggle UI, permission rationale, and field-test recorder
- Status: Done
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
- [x] Compact, high-contrast auto-detection toggle chip on `MapScreen` showing active/paused/off state (off by default on fresh install).
- [x] Tapping to enable first shows a localized rationale sheet explaining: only runs while driving, no route history stored, persistent notification shown while active.
- [x] If permissions are denied, stays off with a non-blocking localized message; manual reporting continues working normally.
- [x] All UI strings localized in `app_tr.arb` (default) and `app_en.arb` with regenerated `lib/app/l10n/generated/**`.
- [x] Debug-only (`kDebugMode`) field-test capture toggle writes anonymized accelerometer + speed samples (no raw coordinates) to a local temp JSONL file so the owner can record real car rides for threshold tuning.
- [x] Widget tests with fakes cover: off-by-default state, rationale sheet before start, start/stop toggle transitions, denied-permission fallback, and TR/EN strings.
- [x] `flutter analyze` and `flutter test` pass.

## Out of scope
- Proximity alerts (M4), KVKK settings screen / delete-my-data UI (M4), threshold tuning UI.

## Questions for Chief

## Worker report
Implemented the automatic detection UI controls, permission rationale flow, TR/EN localizations, and debug-only anonymized field-test recorder:
- `lib/features/detection/presentation/detection_ui_providers.dart`: `DetectionUiController`, `DetectionUiState`, sealed `DetectionToggleOutcome`, lazy `detectionRepositoryProvider` read (so `MapScreen` stays lightweight and existing tests need no extra overrides), location + notification permission checks, and `ForegroundDetectionRepository.startWithNotification(...)` wiring.
- `lib/features/detection/presentation/detection_rationale_sheet.dart`: `DetectionRationaleSheet` modal explaining driving-only (`≥ 15 km/h`), no route history stored, and persistent notification before enabling.
- `lib/features/detection/presentation/detection_toggle_chip.dart`: compact high-contrast `DetectionToggleChip` showing off/active/paused/unsupported states with non-blocking snackbars on permission denial or failure.
- `lib/features/detection/presentation/field_test_recorder.dart`: `kDebugMode`-gated `FieldTestRecorder`, `FieldTestRecorderController`, and `FieldTestRecorderChip` writing anonymized JSONL (`t_ms`, `ax`, `ay`, `az`, `speed_kmh` — no coordinates) to `Directory.systemTemp`.
- `lib/features/map/presentation/map_screen.dart`: placed `DetectionToggleChip` and `FieldTestRecorderChip` in the top overlay row alongside `OfflineStatusChip` without blocking map or manual report controls.
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`: added TR/EN copy and regenerated localizations via `flutter gen-l10n`.
- `test/features/detection/presentation/detection_toggle_chip_test.dart` & `field_test_recorder_test.dart`: added 11 unit/widget tests covering all acceptance criteria.

Verification:
- `flutter gen-l10n`: succeeded.
- `dart format lib test`: 0 files changed.
- `flutter analyze`: 0 issues.
- `flutter test`: 149/149 passed (138 existing + 11 new).

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only, no new dependencies), off-by-default toggle chip with localized rationale sheet before permission/start, graceful denied-permission fallback, `kDebugMode`-gated anonymized JSONL field-test recorder (no coordinates), TR/EN l10n up to date, `dart format` (0 changed), `flutter analyze` (0 issues), and `flutter test` (149/149 passed).
