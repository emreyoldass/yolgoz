# T-026 Anonymous area road-quality summary sheet
- Status: Backlog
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

## Chief review
