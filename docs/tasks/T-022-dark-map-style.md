# T-022 Dark map style synced with dark theme (night driving)
- Status: Backlog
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
- [ ] `MapConstants` defines `darkMapStyleUrl = 'https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json'` alongside `openFreeMapStyleUrl` (free, zero API key).
- [ ] `MapScreen` selects `MapConstants.darkMapStyleUrl` when `Theme.of(context).brightness == Brightness.dark`, and `MapConstants.openFreeMapStyleUrl` when light.
- [ ] `_MapLibreMapHost` (`map_view_builder.dart`) handles `styleUrl` changes in `didUpdateWidget` cleanly (for example via `ValueKey<String>(widget.config.styleUrl)` or `setStyle` if supported, while preserving camera position & re-rendering hazards on style load).
- [ ] Widget tests verify light theme passes `openFreeMapStyleUrl`, dark theme passes `darkMapStyleUrl`, and switching theme mode dynamically updates `MapViewConfig.styleUrl`.
- [ ] `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Custom hosted tile servers, offline vector tile packs, new pubspec dependencies.

## Questions for Chief

## Worker report

## Chief review
