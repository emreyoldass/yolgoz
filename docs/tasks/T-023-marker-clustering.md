# T-023 Client-side map marker clustering for dense areas
- Status: Backlog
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
- [ ] Pure-Dart `HazardCluster` (`center`, `hazards`, `count`, `isSingle`, `dominantType`, coordinate-redacted `toString()`) and `HazardClusterer.cluster(List<Hazard> hazards, {required double zoom})`:
  - At `zoom >= 14.0`, returns every hazard individually (no clustering).
  - Below `zoom 14.0`, groups hazards into zoom-scaled geographic grid cells (larger cell at lower zoom), computing cell centroid and preserving all hazards inside each cluster.
- [ ] `MapLibreViewportController` renders single-hazard items with `symbolOptionsForHazard`, and multi-hazard clusters (`count >= 2`) with a clear count label (`textField: '${cluster.count}'`, high-contrast white halo/badge) on top of the dominant road-sign icon; tapping a cluster animates the camera to `cluster.center` at `(currentZoom + 2.0).clamp(14.0, 17.0)`.
- [ ] Unit tests cover: `zoom >= 14` unclustered pass-through, dense cluster grouping at zoom 11–13, centroid computation, single-item preservation, and `symbolOptionsForCluster` text/icon options.
- [ ] `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Server-side PostGIS clustering changes, new pubspec dependencies, custom native MapLibre GeoJSON layers.

## Questions for Chief

## Worker report

## Chief review
