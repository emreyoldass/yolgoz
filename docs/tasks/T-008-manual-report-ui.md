# T-008 Manual report buttons with driver-safety warning
- Status: Done
- Milestone: M1
- Suggested worker: fast/cheap worker (UI)
- Branch: task/T-008-manual-report-ui
- Depends on: T-005 (map screen) and T-007 (report queue)

## Goal
Add two large, glanceable buttons to the map screen, **Çukur** and **Tümsek**. A single tap files a manual report at the user's current GPS position through `EnqueueReport`. On first use, a one-time safety warning tells drivers to let a passenger report, or to report only when stopped.

## Context / links
- `.agents/rules/05-security-privacy.md` (driver safety: large buttons, first-use warning, manual mode if location denied)
- T-005 `LocationRepository`, T-007 `EnqueueReport`

## Allowed files (only these may change)
- `lib/features/report/presentation/**`
- `lib/features/map/presentation/**` (only to place the report buttons)
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `pubspec.yaml`, `pubspec.lock` (only `shared_preferences`, for the "warning seen" flag)
- `test/features/report/**`

## Acceptance criteria
- [x] Two buttons at the bottom of the map, each at least 64 dp tall, with high contrast, an icon plus a localized label, and reachable with one thumb.
- [x] The first tap ever shows the localized safety dialog. After "Anladım" it is never shown again (stored in `shared_preferences`).
- [x] A tap reads the current position (one-shot, no tracking). It enqueues a `Report(source: manual)` and shows a short localized snackbar with "Geri al" (undo, 5 s), which removes the queued report.
- [x] Without location permission or a fix, the buttons are shown disabled with a localized hint, and tapping opens the T-005 permission rationale.
- [x] Throttle: the same type cannot be reported again within 10 s on the client (the server limit from T-003 still applies).
- [x] Widget tests with fakes cover: first-use dialog shown once, successful enqueue plus undo, disabled state without location, throttle.
- [x] `flutter analyze` and `flutter test` pass.

## Out of scope
- Voice reporting, auto detection (M2), "still there?" confirmation (M3).

## Questions for Chief

## Worker report
- **Goal & scope**: Placed two high-contrast, >= 64 dp thumb-reachable manual report buttons (**Çukur Bildir** / **Tümsek Bildir**) at the bottom of `MapScreen` wired to one-shot `LocationRepository.getCurrentPosition()`, `EnqueueReport`, a one-time `shared_preferences`-backed driver safety warning dialog, a 5-second floating Undo snackbar, disabled-state rationale trigger, and 10-second per-type client throttle. All changes stayed strictly inside the Allowed files list.
- **Files changed**:
  - `lib/features/report/presentation/safety_warning_store.dart`: `SafetyWarningStore` interface + `SharedPreferencesSafetyWarningStore` (with graceful in-memory fallback when platform channels are absent in tests).
  - `lib/features/report/presentation/manual_report_providers.dart`: `ManualReportController`, `ManualReportState`, `ManualReportOutcome`, `safetyWarningStoreProvider`, and injectable `manualReportClockProvider`.
  - `lib/features/report/presentation/driver_safety_warning_dialog.dart`: localized one-time safety warning `AlertDialog` with "Anladım" / "I Understand".
  - `lib/features/report/presentation/manual_report_bar.dart`: two >= 64 dp high-contrast buttons, disabled-state localized hint + rationale/retry handler, and 5 s floating snackbar with "Geri al" undo.
  - `lib/features/map/presentation/map_screen.dart`: placed `ManualReportBar` at the bottom of the map stack below the My Location FAB.
  - `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`: added localized Turkish/English strings and regenerated l10n files.
  - `pubspec.yaml`, `pubspec.lock`: added `shared_preferences`.
  - `test/features/report/presentation/manual_report_bar_test.dart`: added 6 widget tests covering button size/localization, first-use dialog persistence in `SharedPreferences`, one-shot enqueue + 5 s Undo removal, disabled state + T-005 rationale sheet, GPS fix failure disabled state, and 10 s per-type throttle.
- **Verification**: `flutter gen-l10n`, `dart format lib test`, `flutter analyze` (0 issues), `flutter test` (103/103 passing).
- **Known limits**: Client-side 10 s throttle is held in memory per app session (server-side rate limit from T-003 remains authoritative across restarts).

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only, `shared_preferences` only), driver-safety rules (>= 64 dp high-contrast buttons, one-time warning persisted in `shared_preferences`, disabled state opening T-005 rationale), one-shot GPS lookup + `EnqueueReport` + 5 s Undo snackbar, 10 s per-type client throttle, TR/EN localization, `flutter analyze` (0 issues), and `flutter test` (103/103 passed).
