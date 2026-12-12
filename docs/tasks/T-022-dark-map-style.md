# T-022 Dark map style synced with dark theme (night driving)
- Status: Done
- Milestone: M6
- Suggested worker: fast/cheap worker (UI)
- Branch: task/T-022-dark-map-style
- Depends on: T-005 (map screen), T-020 (dark theme & themeModeProvider)

## Goal
Automatically switch the MapLibre map style between the free light style (OpenFreeMap `liberty`) and a free, API-keyless dark map style (CARTO `dark-matter-gl-style`) whenever the active app theme brightness changes between light and dark, making night driving comfortable without blinding white map tiles.

## Context / links
- `lib/features/map/domain/map_constants.dart`
- `lib/features/map/presentation/map_screen.dart`
- `lib/features/map/presentation/map_view_builder.dart`
- `lib/app/theme/app_theme.dart`

## Allowed files (only these may change)
- `lib/features/map/domain/map_constants.dart`
- `lib/features/map/presentation/map_screen.dart`
- `lib/features/map/presentation/map_view_builder.dart`
- `test/features/map/presentation/**`

## Acceptance criteria
- [x] `MapConstants` defines `darkMapStyleUrl = 'https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json'` alongside `openFreeMapStyleUrl` (free, zero API key).
- [x] `MapScreen` selects `MapConstants.darkMapStyleUrl` when `Theme.of(context).brightness == Brightness.dark`, and `MapConstants.openFreeMapStyleUrl` when light.
- [x] `_MapLibreMapHost` (`map_view_builder.dart`) handles `styleUrl` changes in `didUpdateWidget` cleanly (for example via `ValueKey<String>(widget.config.styleUrl)` or `setStyle` if supported, while preserving camera position & re-rendering hazards on style load).
- [x] Widget tests verify light theme passes `openFreeMapStyleUrl`, dark theme passes `darkMapStyleUrl`, and switching theme mode dynamically updates `MapViewConfig.styleUrl`.
- [x] `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Custom hosted tile servers, offline vector tile packs, new pubspec dependencies.

## Questions for Chief

## Worker report
- **Goal / scope**: Sync the MapLibre map style with the active light/dark theme brightness using OpenFreeMap `liberty` (light) and CARTO `dark-matter-gl-style` (dark), switching styles smoothly without recreating the map view.
- **Changes**:
  - `lib/features/map/domain/map_constants.dart`: Added `darkMapStyleUrl` and pure-Dart helper `styleUrlForBrightness(bool isDark)`.
  - `lib/features/map/presentation/map_screen.dart`: Computed `isDark = theme.brightness == Brightness.dark` and passed `MapConstants.styleUrlForBrightness(isDark)` to `MapViewConfig.styleUrl`.
  - `lib/features/map/presentation/map_view_builder.dart`: Verified `MapLibreMapController.setStyle(String)` exists in `maplibre_gl 0.28.1`; added `MapLibreViewportController.setStyle(String)` (marking `_styleLoaded = false` before delegating so `onStyleLoadedCallback` cleanly re-syncs hazard symbols) and invoked it from `_MapLibreMapHostState.didUpdateWidget` whenever `widget.config.styleUrl` changes, preserving camera position.
  - `test/features/map/presentation/map_screen_test.dart`: Wired `_ThemedMapApp` to `themeModeProvider` with `AppTheme.light`/`AppTheme.dark` and added 3 widget tests covering light theme, dark theme, and dynamic toggling via `themeModeProvider`.
  - `test/features/map/presentation/map_view_builder_test.dart`: Added unit test for `MapConstants.darkMapStyleUrl` and `MapConstants.styleUrlForBrightness`.
- **Verification**: `dart format lib test`, `flutter analyze` (0 issues), `flutter test` (216/216 passed).
- **Known limits**: Native MapLibre tile rendering on physical devices should be visually smoke-tested on Android when convenient; widget tests exercise the `MapViewBuilder` seam.

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only, zero new deps), pure-Dart `MapConstants.darkMapStyleUrl` / `styleUrlForBrightness`, dynamic `Theme.of(context).brightness == Brightness.dark` wiring in `MapScreen`, smooth `MapLibreViewportController.setStyle(...)` reload preserving camera position and re-syncing hazard markers on style load, `dart format` (0 changed), `flutter analyze` (0 issues), and passing widget/unit tests.
