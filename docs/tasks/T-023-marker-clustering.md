# T-023 Client-side map marker clustering for dense areas
- Status: Done
- Milestone: M6
- Suggested worker: strong coder worker
- Branch: task/T-023-marker-clustering
- Depends on: T-006 (hazards display), T-014 (road-sign markers)

## Goal
Group nearby hazard markers into clean count clusters when zoomed out (`zoom < 14`) so dense neighborhoods stay readable without overlapping road signs, and zoom smoothly into the cluster when tapped.

## Context / links
- `lib/features/hazards/domain/hazard.dart`
- `lib/features/map/presentation/map_view_builder.dart`

## Allowed files (only these may change)
- `lib/features/hazards/domain/hazard_cluster.dart` (new)
- `lib/features/map/presentation/map_view_builder.dart`
- `test/features/hazards/domain/hazard_cluster_test.dart` (new)
- `test/features/map/presentation/map_view_builder_test.dart`

## Acceptance criteria
- [x] Pure-Dart `HazardCluster` (`center`, `hazards`, `count`, `isSingle`, `dominantType`, coordinate-redacted `toString()`) and `HazardClusterer.cluster(List<Hazard> hazards, {required double zoom})`:
  - At `zoom >= 14.0`, returns every hazard individually (no clustering).
  - Below `zoom 14.0`, groups hazards into zoom-scaled geographic grid cells (larger cell at lower zoom), computing cell centroid and preserving all hazards inside each cluster.
- [x] `MapLibreViewportController` renders single-hazard items with `symbolOptionsForHazard`, and multi-hazard clusters (`count >= 2`) with a clear count label (`textField: '${cluster.count}'`, high-contrast white halo/badge) on top of the dominant road-sign icon; tapping a cluster animates the camera to `cluster.center` at `(currentZoom + 2.0).clamp(14.0, 17.0)`.
- [x] Unit tests cover: `zoom >= 14` unclustered pass-through, dense cluster grouping at zoom 11–13, centroid computation, single-item preservation, and `symbolOptionsForCluster` text/icon options.
- [x] `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Server-side PostGIS clustering changes, new pubspec dependencies, custom native MapLibre GeoJSON layers.

## Questions for Chief

## Worker report
- **Goal & scope**: Implemented client-side spatial grid clustering for hazard markers at `zoom < 14.0`, cluster symbol rendering with count badges, and tap-to-zoom on multi-hazard clusters, staying strictly within the 4 allowed source/test files plus this card.
- **What changed**:
  - Added pure-Dart `HazardCluster` (immutable, unmodifiable `hazards`, `count`, `isSingle`, `dominantType` with pothole tie-break, `hasActive`, value equality, coordinate-redacted `toString()`) and `HazardClusterer` (`unclusteredMinZoom = 14.0`, zoom-scaled `cellSizeDegrees`, grid bucketing with arithmetic centroid computation).
  - Added `symbolOptionsForCluster(HazardCluster)` delegating single-hazard clusters to `symbolOptionsForHazard` and rendering multi-hazard clusters with dominant road-sign icon, opacity (`1.0` active / `0.65` passive), `iconSize: 1.15`, high-contrast white count label (`textField: '${cluster.count}'`, `#B71C1C` halo), and `zIndex: 3`.
  - Updated `MapLibreViewportController` to track `_currentZoom` (initialized from `config.initialZoom`, updated in `animateTo` and `readViewportSnapshot`), cluster symbols via `HazardClusterer.cluster`, re-sync symbols on zoom changes, enable symbol text overlap/ignore-placement on style load, and smoothly animate to `cluster.center` at `(_currentZoom + 2.0).clamp(14.0, 17.0)` when a multi-hazard cluster is tapped.
- **Files touched**:
  - `lib/features/hazards/domain/hazard_cluster.dart` (new)
  - `lib/features/map/presentation/map_view_builder.dart`
  - `test/features/hazards/domain/hazard_cluster_test.dart` (new)
  - `test/features/map/presentation/map_view_builder_test.dart`
  - `docs/tasks/T-023-marker-clustering.md`
- **Tests & checks**:
  - Added 8 unit tests in `test/features/hazards/domain/hazard_cluster_test.dart` and 1 unit test (covering single-hazard delegation, active pothole cluster, and passive bump cluster) in `test/features/map/presentation/map_view_builder_test.dart`.
  - `dart format lib test`: 0 formatting issues.
  - `flutter analyze`: 0 issues.
  - `flutter test`: 234/234 tests passed.
- **Known limits**: Grid-cell boundaries are axis-aligned in degrees, so two very close hazards on opposite sides of a grid line can remain separate until zooming out one level.

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only), pure-Dart `HazardCluster` / `HazardClusterer` (`zoom >= 14` pass-through, zoom-scaled grid bucketing, centroid computation, redacted `toString()`), `symbolOptionsForCluster` count badge + tap-to-zoom animation in `MapLibreViewportController`, `dart format` (0 changed), `flutter analyze` (0 issues), and passing unit tests.
