# T-018 Navigation drawer menu, live auto-detection feedback, and instant map markers
- Status: Backlog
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
- [ ] `DetectionRepository` exposes `Stream<DetectedHazardEvent> get detectedEventsStream` (implemented by `DetectionEngine` and forwarded by `ForegroundDetectionRepository`).
- [ ] `HazardsController` adds `recordLocalHazard(Hazard hazard)` (immediately shows an optimistic `unconfirmed` road-sign marker on the map, invalidates the 60 s memory cache, and schedules a viewport refresh) and `removeLocalHazard(String localId)` (removes an optimistic marker on manual Undo).
- [ ] When auto-detection emits a `DetectedHazardEvent`, the UI immediately adds the passive road-sign marker to the map, increments the session detected counter, and shows a non-blocking, auto-dismissing (3 s) localized banner (`"Otomatik algılandı: Çukur eklendi"` / `"Otomatik algılandı: Tümsek eklendi"`).
- [ ] When a manual report is enqueued in `ManualReportBar`, it immediately adds a passive road-sign marker on the map (`recordLocalHazard`), and tapping **"Geri al"** removes it (`removeLocalHazard`).
- [ ] `MapScreen` includes a clean Material 3 `Drawer` (`MapNavigationDrawer`) opened from the standard `AppBar` menu icon (`☰`) containing: Map, Auto-Detection (live status + session detected count), Report Queue (live pending/uploaded count + "Sync now" action), Settings & KVKK (`/settings`), and Language switcher (TR/EN).
- [ ] Unit and widget tests cover: `detectedEventsStream` emission, `recordLocalHazard` / `removeLocalHazard` optimistic map markers + cache invalidation, live auto-detected banner rendering & auto-dismiss, and `MapNavigationDrawer` items/navigation.
- [ ] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- New pubspec dependencies, SQL schema changes, M5 release builds.

## Questions for Chief

## Worker report

## Chief review
