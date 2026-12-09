# T-008 Manual report buttons with driver-safety warning
- Status: Backlog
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
- [ ] Two buttons at the bottom of the map, each at least 64 dp tall, with high contrast, an icon plus a localized label, and reachable with one thumb.
- [ ] The first tap ever shows the localized safety dialog. After "Anladım" it is never shown again (stored in `shared_preferences`).
- [ ] A tap reads the current position (one-shot, no tracking). It enqueues a `Report(source: manual)` and shows a short localized snackbar with "Geri al" (undo, 5 s), which removes the queued report.
- [ ] Without location permission or a fix, the buttons are shown disabled with a localized hint, and tapping opens the T-005 permission rationale.
- [ ] Throttle: the same type cannot be reported again within 10 s on the client (the server limit from T-003 still applies).
- [ ] Widget tests with fakes cover: first-use dialog shown once, successful enqueue plus undo, disabled state without location, throttle.
- [ ] `flutter analyze` and `flutter test` pass.

## Out of scope
- Voice reporting, auto detection (M2), "still there?" confirmation (M3).

## Questions for Chief

## Worker report

## Chief review
