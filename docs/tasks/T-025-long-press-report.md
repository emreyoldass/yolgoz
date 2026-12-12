# T-025 Long-press map pin manual reporting (when stationary)
- Status: Backlog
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
- [ ] `MapViewConfig` adds optional `void Function(LatLngPoint point)? onMapLongPressed;` wired to `MapLibreMap.onMapLongClick`.
- [ ] Long-pressing the map opens a compact localized `MapPinReportSheet` (*"Seçilen noktada ne var?"* — large **Çukur** and **Tümsek** buttons, plus Cancel).
- [ ] Selecting a type honors the one-time driver-safety warning (reusing `SafetyWarningStore`), enqueues `Report(source: ReportSource.manual)` at the tapped coordinate (with 10 s per-type throttle), immediately shows the passive road-sign marker on the map, and shows a 5 s (`persist: false`) Undo snackbar.
- [ ] Widget tests verify long-press sheet opening, enqueue at tapped coordinate (without needing GPS fix), Undo removal, and TR/EN strings.
- [ ] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Moving-vehicle GPS lockouts beyond the one-time safety warning, drag-to-adjust pin.

## Questions for Chief

## Worker report

## Chief review
