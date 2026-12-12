# T-025 Long-press map pin manual reporting (when stationary)
- Status: Done
- Milestone: M6
- Suggested worker: fast/cheap worker (UI)
- Branch: task/T-025-long-press-report
- Depends on: T-008 (manual report), T-018 (instant map markers)

## Goal
Allow users (passengers or stationary users) to long-press any point on the map to report a pothole or speed bump at that exact tapped coordinate through a compact localized bottom sheet, immediately placing a passive road-sign marker on the map with a 5-second Undo option.

## Context / links
- `.agents/rules/05-security-privacy.md` (driver safety: show one-time driver-safety warning if not yet seen; never store raw traces)
- `lib/features/map/presentation/map_view_builder.dart`, `map_screen.dart`
- `lib/features/report/presentation/manual_report_providers.dart`

## Allowed files (only these may change)
- `lib/features/map/presentation/map_view_builder.dart`
- `lib/features/map/presentation/map_screen.dart`
- `lib/features/report/presentation/map_pin_report_sheet.dart` (new)
- `lib/features/report/presentation/manual_report_providers.dart`
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/report/presentation/map_pin_report_sheet_test.dart` (new)
- `test/features/map/presentation/map_screen_test.dart`

## Acceptance criteria
- [x] `MapViewConfig` adds optional `void Function(LatLngPoint point)? onMapLongPressed;` wired to `MapLibreMap.onMapLongClick`.
- [x] Long-pressing the map opens a compact localized `MapPinReportSheet` (*"Seçilen noktada ne var?"* — large **Çukur** and **Tümsek** buttons, plus Cancel).
- [x] Selecting a type honors the one-time driver-safety warning (reusing `SafetyWarningStore`), enqueues `Report(source: ReportSource.manual)` at the tapped coordinate (with 10 s per-type throttle), immediately shows the passive road-sign marker on the map, and shows a 5 s (`persist: false`) Undo snackbar.
- [x] Widget tests verify long-press sheet opening, enqueue at tapped coordinate (without needing GPS fix), Undo removal, and TR/EN strings.
- [x] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Moving-vehicle GPS lockouts beyond the one-time safety warning, drag-to-adjust pin.

## Questions for Chief

## Worker report
- **Goal & scope:** Enabled stationary/passenger long-press manual hazard reporting at any tapped map coordinate via a compact localized bottom sheet, with one-time driver-safety warning, 10 s per-type throttle, instant passive map marker, and 5 s Undo snackbar.
- **What changed:**
  - `lib/features/map/presentation/map_view_builder.dart`: Added optional `onMapLongPressed` callback to `MapViewConfig` and wired `MapLibreMap.onMapLongClick` (guarded on finite coordinates).
  - `lib/features/report/presentation/manual_report_providers.dart`: Added `ManualReportController.submitManualReportAt(HazardType, LatLngPoint)` honoring the `isSubmitting` guard and 10 s per-type throttle without requiring a GPS fix.
  - `lib/features/report/presentation/map_pin_report_sheet.dart`: Added `showMapPinReportSheet` and `MapPinReportSheet` with localized TR/EN copy, >= 64 dp high-contrast Pothole/Bump buttons with road-sign PNG assets and icon fallbacks, and Cancel action.
  - `lib/features/map/presentation/map_screen.dart`: Wired `onMapLongPressed` to open `MapPinReportSheet`, enforce one-time `DriverSafetyWarningDialog`, call `submitManualReportAt`, record the immediate local passive marker via `hazardsControllerProvider`, and show a 5 s (`persist: false`) floating Undo snackbar.
  - `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`: Added TR/EN localization strings (`mapPinReportTitle`, `mapPinReportSubtitle`, `mapPinReportCancel`) and regenerated l10n files.
  - `test/features/report/presentation/map_pin_report_sheet_test.dart`, `test/features/map/presentation/map_screen_test.dart`: Added 4 widget tests covering TR/EN sheet strings & selection, long-press flow with safety warning and no GPS fix, instant passive marker + 5 s Undo removal, cancel behavior, and 10 s throttle.
- **Verification:** `flutter gen-l10n`, `dart format lib test`, `flutter analyze` (0 issues), `flutter test` (245/245 passed).
- **Known limits:** No drag-to-adjust pin or moving-vehicle speed lockout (explicitly out of scope).

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only), `MapLibreMap.onMapLongClick` finite-coordinate guard, `ManualReportController.submitManualReportAt` (no GPS fix required, 10 s per-type throttle), one-time `DriverSafetyWarningDialog` enforcement, instant passive road-sign marker + 5 s (`persist: false`) Undo snackbar removing both marker and queued report, TR/EN `MapPinReportSheet`, `flutter gen-l10n` (0 diff), `dart format` (0 changed), `flutter analyze` (0 issues), and passing widget tests.
