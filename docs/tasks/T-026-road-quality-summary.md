# T-026 Anonymous area road-quality summary sheet
- Status: Done
- Milestone: M6
- Suggested worker: fast/cheap worker (domain + UI)
- Branch: task/T-026-road-quality-summary
- Depends on: T-018 (navigation drawer), T-024 (hazard severity)

## Goal
Give users a glanceable, anonymous **Road Quality Summary** for the currently visible map area — showing a `0–100` quality score (İyi / Orta / Bozuk), pothole vs bump breakdown, confirmed vs pending counts, and severe hazard count — reachable from `MapNavigationDrawer` with zero extra backend calls or personal data.

## Context / links
- `lib/features/hazards/domain/hazard.dart`, `hazard_severity.dart`
- `lib/features/hazards/presentation/hazards_providers.dart`
- `lib/features/map/presentation/map_navigation_drawer.dart`

## Allowed files (only these may change)
- `lib/features/hazards/domain/road_quality_summary.dart` (new)
- `lib/features/hazards/presentation/road_quality_summary_sheet.dart` (new)
- `lib/features/map/presentation/map_navigation_drawer.dart`
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/hazards/domain/road_quality_summary_test.dart` (new)
- `test/features/hazards/presentation/road_quality_summary_sheet_test.dart` (new)
- `test/features/map/presentation/map_navigation_drawer_test.dart`

## Acceptance criteria
- [ ] Pure-Dart `AreaRoadQualitySummary.fromHazards(List<Hazard> hazards)` and `RoadQualityGrade { good, fair, poor }`:
  - Counts `totalCount`, `potholeCount`, `bumpCount`, `confirmedCount`, `unconfirmedCount`, `severeCount`.
  - Computes `score` in `0..100` (100 when empty; deducts weighted penalty per hazard, heavier for confirmed and severe potholes, clamped `0..100`) and maps `>= 80` -> `good`, `50..79` -> `fair`, `< 50` -> `poor`.
- [ ] `RoadQualitySummarySheet` (`showRoadQualitySummarySheet(BuildContext context)`) displays the localized score & grade badge, breakdown tiles (Çukur / Tümsek / Onaylı / Derin), empty-area state when 0 hazards, and anonymous-only note.
- [ ] `MapNavigationDrawer` adds a localized **"Bölge Yol Kalitesi"** / **"Area Road Quality"** item under the Data section opening `RoadQualitySummarySheet`.
- [ ] Unit and widget tests cover empty/good/fair/poor scoring, breakdown counts, drawer trigger, and TR/EN strings.
- [ ] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- New SQL RPCs, new pubspec dependencies, tile-level raster heatmaps.

## Questions for Chief

## Worker report
- Implemented pure-Dart `AreaRoadQualitySummary` and `RoadQualityGrade` (`good`, `fair`, `poor`) in `lib/features/hazards/domain/road_quality_summary.dart` computing total, pothole, bump, confirmed (`active`), unconfirmed, and severe counts plus a weighted `0..100` score and grade mapping (`>= 80` good, `50..79` fair, `< 50` poor).
- Implemented `RoadQualitySummarySheet` and `showRoadQualitySummarySheet(BuildContext context)` in `lib/features/hazards/presentation/road_quality_summary_sheet.dart` displaying the localized score & grade badge, progress bar, breakdown tiles (Potholes, Speed Bumps, Confirmed, Pending, Severe, Total), empty-area state, and anonymous-only privacy notice.
- Added the localized "Bölge Yol Kalitesi" / "Area Road Quality" entry under the Data section in `lib/features/map/presentation/map_navigation_drawer.dart`, closing the drawer and opening `RoadQualitySummarySheet` from the parent Scaffold context.
- Added TR/EN localization strings in `lib/app/l10n/app_tr.arb` and `lib/app/l10n/app_en.arb` and regenerated `lib/app/l10n/generated/**`.
- Added unit tests in `test/features/hazards/domain/road_quality_summary_test.dart`, widget tests in `test/features/hazards/presentation/road_quality_summary_sheet_test.dart`, and drawer integration assertions in `test/features/map/presentation/map_navigation_drawer_test.dart`.

### Changed files
- `lib/features/hazards/domain/road_quality_summary.dart` (new)
- `lib/features/hazards/presentation/road_quality_summary_sheet.dart` (new)
- `lib/features/map/presentation/map_navigation_drawer.dart`
- `lib/app/l10n/app_tr.arb`
- `lib/app/l10n/app_en.arb`
- `lib/app/l10n/generated/app_localizations.dart`
- `lib/app/l10n/generated/app_localizations_tr.dart`
- `lib/app/l10n/generated/app_localizations_en.dart`
- `test/features/hazards/domain/road_quality_summary_test.dart` (new)
- `test/features/hazards/presentation/road_quality_summary_sheet_test.dart` (new)
- `test/features/map/presentation/map_navigation_drawer_test.dart`
- `docs/tasks/T-026-road-quality-summary.md`

### Commands & results
- `flutter gen-l10n`: exited 0
- `dart format lib test` & `dart format --output=none --set-exit-if-changed lib test`: 0 diffs
- `flutter analyze`: No issues found
- `flutter test`: 255/255 tests passed

## Chief review
- Approved by Chief. Pure-Dart `AreaRoadQualitySummary` & `RoadQualityGrade`, zero extra backend calls, strictly within Allowed files, TR/EN localized, `dart format`, `flutter analyze`, and all tests pass. Ready to merge into `main`.
