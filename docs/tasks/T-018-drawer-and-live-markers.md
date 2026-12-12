# T-018 Navigation drawer menu, live auto-detection feedback, and instant map markers
- Status: Done
- Milestone: M4
- Suggested worker: strong coder worker
- Branch: task/T-018-drawer-and-live-markers
- Depends on: T-008 (manual report), T-012 (detection UI), T-014 (road-sign markers), T-017 (settings)

## Goal
Add a clean Material 3 navigation drawer menu (`☰`) to `MapScreen` (with Map, Auto-Detection status/count, Report Queue sync status, Settings & KVKK, and Language), and make newly reported hazards — both **auto-detected** and **manual** — appear **instantly** on the map as passive (`unconfirmed`) road-sign markers with a non-blocking auto-detected feedback banner and automatic cache refresh.

## Context / links
- `.agents/rules/05-security-privacy.md` (driver safety: non-blocking feedback, no screen interaction required while moving)
- `lib/features/detection/domain/detection_repository.dart`, `lib/features/detection/data/detection_engine.dart`, `foreground_detection_repository.dart`
- `lib/features/hazards/presentation/hazards_providers.dart`
- `lib/features/report/presentation/manual_report_bar.dart`
- `lib/features/map/presentation/map_screen.dart`

## Allowed files (only these may change)
- `lib/features/detection/domain/detection_repository.dart`
- `lib/features/detection/data/detection_engine.dart`
- `lib/features/detection/data/foreground_detection_repository.dart`
- `lib/features/detection/presentation/**`
- `lib/features/hazards/presentation/hazards_providers.dart`
- `lib/features/report/presentation/manual_report_bar.dart`
- `lib/features/map/presentation/map_screen.dart`
- `lib/features/map/presentation/map_navigation_drawer.dart` (new)
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/detection/**`
- `test/features/hazards/presentation/hazards_controller_test.dart`
- `test/features/map/presentation/**`
- `test/features/report/presentation/manual_report_bar_test.dart`

## Acceptance criteria
- [x] `DetectionRepository` exposes `Stream<DetectedHazardEvent> get detectedEventsStream` (implemented by `DetectionEngine` and forwarded by `ForegroundDetectionRepository`).
- [x] `HazardsController` adds `recordLocalHazard(Hazard hazard)` (immediately shows an optimistic `unconfirmed` road-sign marker on the map, invalidates the 60 s memory cache, and schedules a viewport refresh) and `removeLocalHazard(String localId)` (removes an optimistic marker on manual Undo).
- [x] When auto-detection emits a `DetectedHazardEvent`, the UI immediately adds the passive road-sign marker to the map, increments the session detected counter, and shows a non-blocking, auto-dismissing (3 s) localized banner (`"Otomatik algılandı: Çukur eklendi"` / `"Otomatik algılandı: Tümsek eklendi"`).
- [x] When a manual report is enqueued in `ManualReportBar`, it immediately adds a passive road-sign marker on the map (`recordLocalHazard`), and tapping **"Geri al"** removes it (`removeLocalHazard`).
- [x] `MapScreen` includes a clean Material 3 `Drawer` (`MapNavigationDrawer`) opened from the standard `AppBar` menu icon (`☰`) containing: Map, Auto-Detection (live status + session detected count), Report Queue (live pending/uploaded count + "Sync now" action), Settings & KVKK (`/settings`), and Language switcher (TR/EN).
- [x] Unit and widget tests cover: `detectedEventsStream` emission, `recordLocalHazard` / `removeLocalHazard` optimistic map markers + cache invalidation, live auto-detected banner rendering & auto-dismiss, and `MapNavigationDrawer` items/navigation.
- [x] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- New pubspec dependencies, SQL schema changes, M5 release builds.

## Questions for Chief

## Worker report
- **What changed**:
  - Added `Stream<DetectedHazardEvent> get detectedEventsStream` to `DetectionRepository`, implemented broadcast emission in `DetectionEngine`, and forwarded it through `ForegroundDetectionRepository`.
  - Added `recordLocalHazard(Hazard, {bool immediateRefresh})` and `removeLocalHazard(String)` (plus overridable `hazardsLocalRefreshDelayProvider`, default `1500 ms`) to `HazardsController` to immediately render optimistic `unconfirmed` markers, invalidate the 60 s memory cache, and schedule a viewport refresh.
  - Subscribed `DetectionUiController` to `detectedEventsStream` to increment `sessionDetectedCount`, push an optimistic `unconfirmed` hazard marker onto the map, and show a 3 s auto-dismissing, non-blocking (`IgnorePointer`) `AutoDetectedBanner` on `MapScreen`.
  - Updated `ManualReportBar` to immediately add an optimistic `unconfirmed` marker on `ManualReportQueued` and remove it when the user taps **"Geri al"** (Undo).
  - Created Material 3 `MapNavigationDrawer` attached to `MapScreen`'s `Scaffold.drawer` (standard `☰` AppBar icon) with Map, Auto-Detection (live status + session count + shared rationale toggle), Report Queue (lazily reading `reportSyncStateProvider` only when open, plus "Şimdi senkronize et" / "Sync now"), Settings & KVKK (`/settings`), and Language switcher (TR / EN).
  - Added TR/EN localization strings and regenerated `app_localizations*.dart`.
- **Files touched**:
  - `lib/features/detection/domain/detection_repository.dart`
  - `lib/features/detection/data/detection_engine.dart`
  - `lib/features/detection/data/foreground_detection_repository.dart`
  - `lib/features/detection/presentation/detection_ui_providers.dart`
  - `lib/features/detection/presentation/detection_toggle_chip.dart`
  - `lib/features/detection/presentation/auto_detected_banner.dart` (new)
  - `lib/features/hazards/presentation/hazards_providers.dart`
  - `lib/features/report/presentation/manual_report_bar.dart`
  - `lib/features/map/presentation/map_navigation_drawer.dart` (new)
  - `lib/features/map/presentation/map_screen.dart`
  - `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/*`
  - `test/features/detection/data/detection_engine_test.dart`
  - `test/features/detection/data/foreground_detection_repository_test.dart`
  - `test/features/detection/presentation/detection_toggle_chip_test.dart`
  - `test/features/detection/presentation/auto_detected_banner_test.dart` (new)
  - `test/features/hazards/presentation/hazards_controller_test.dart`
  - `test/features/report/presentation/manual_report_bar_test.dart`
  - `test/features/map/presentation/map_navigation_drawer_test.dart` (new)
- **Tests & verification**:
  - `flutter gen-l10n` passed.
  - `dart format lib test` clean (0 formatting diffs).
  - `flutter analyze` passed with 0 issues.
  - `flutter test` passed: **209 / 209 tests green** (+6 new tests covering `detectedEventsStream`, `ForegroundDetectionRepository` forwarding, `recordLocalHazard`/`removeLocalHazard` + cache invalidation, `AutoDetectedBanner` TR/EN + auto-dismiss, manual report optimistic marker + Undo removal, and `MapNavigationDrawer` items/actions/navigation).
- **Known limits**: None.

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only), `DetectionRepository.detectedEventsStream` forwarding, `HazardsController.recordLocalHazard`/`removeLocalHazard` optimistic passive markers + 60 s cache invalidation + 1500 ms refresh, non-blocking `IgnorePointer` `AutoDetectedBanner` (3 s auto-dismiss), `ManualReportBar` instant marker + Undo removal, Material 3 `MapNavigationDrawer` (lazy `reportSyncStateProvider`, Map, Auto-Detection, Report Queue + Sync now, Settings & KVKK, Language), `dart format` (0 changed), `flutter gen-l10n` (0 diff), `flutter analyze` (0 issues), and `flutter test` (209/209 passed).
