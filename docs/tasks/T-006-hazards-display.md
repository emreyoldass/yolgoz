# T-006 Hazards: load and display nearby hazards
- Status: Done
- Milestone: M1
- Suggested worker: strong coder worker
- Branch: task/T-006-hazards-display
- Depends on: T-004 (Supabase client) and T-005 (map screen). T-003 must be applied for the manual check.

## Goal
Load hazards around the visible map area through the `nearby_hazards` RPC and show them as markers: pothole and bump get different icons, and `possibly_fixed` hazards are dimmed. Tapping a marker shows a small sheet with the type, confidence, and status.

## Context / links
- `supabase/migrations/0001_init.sql`: `nearby_hazards(lat, lng, radius_m)` returns `id, type, lat, lng, confidence, status`
- `docs/ARCHITECTURE.md`, data flow step 4

## Allowed files (only these may change)
- `lib/features/hazards/**`
- `lib/features/map/presentation/**` (only to add the hazard layer and wire the provider)
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `assets/icons/**`, `pubspec.yaml` (assets section only)
- `test/features/hazards/**`, `test/features/map/**`

## Acceptance criteria
- [x] `hazards/domain`: immutable `Hazard` (`id`, `HazardType {pothole, bump}`, `LatLngPoint`, `confidence`, `HazardStatus {active, possiblyFixed}`) and a `HazardRepository` interface with `nearby(center, radiusM)`. Pure Dart.
- [x] `hazards/data`: `SupabaseHazardRepository` calls the RPC and maps rows defensively (unknown type or status rows are skipped, not crashed on). Errors map to typed `Failure`s.
- [x] Fetching is debounced (500 ms after the camera goes idle) and skipped below zoom 11. The radius comes from the visible bounds, capped at 10 km.
- [x] Results are cached in memory by a rounded center (about 500 m) for 60 s to save free-tier quota.
- [x] When the backend is unavailable (from T-004), the map still works and shows a small localized "offline" chip. No error dialogs.
- [x] Unit tests: row mapping including bad rows, debounce/zoom gating logic, cache hit/miss. All tests use a fake repository.
- [x] `flutter analyze` and `flutter test` pass.

## Out of scope
- Clustering markers on the client, confirmation flow (M3), alerts (M4).

## Questions for Chief

## Worker report
- **Start summary:**
  - **Goal:** Load hazards for the visible map area via `nearby_hazards` RPC, cache ~500 m buckets for 60 s, gate/debounce fetches (500 ms after camera idle, zoom >= 11, radius capped at 10 km), render pothole & bump markers (dimming `possiblyFixed`), show a detail bottom sheet on tap, and show a compact localized offline chip when backend is unavailable.
  - **Allowed files:** `lib/features/hazards/**`, `lib/features/map/presentation/**`, `lib/app/l10n/{app_tr.arb,app_en.arb,generated/**}`, `assets/icons/**`, `pubspec.yaml` (assets section only), `test/features/hazards/**`, `test/features/map/**`, plus this task card.
  - **Acceptance criteria:** Pure-Dart `hazards/domain`, defensive `SupabaseHazardRepository` + typed `Failure` mapping, debounced/zoom-gated/bounds-derived fetching + 500 m / 60 s cache, offline chip without error dialogs, fake-backed unit/widget tests, clean `flutter analyze` & `flutter test`.
- **What changed:**
  - Added pure-Dart `hazards/domain`: `HazardType` (in standalone `hazard_type.dart` for reuse by T-007), `HazardStatus`, immutable `Hazard` (with coordinate-redacted `toString()`), `HazardsResult`/`HazardRepository`, `GeoBounds` (visible bounds Haversine radius capped at 10 km), and `HazardMemoryCache` (~500 m grid buckets with 60 s TTL and bounded LRU eviction).
  - Added `hazards/data`: injectable `HazardRpcClient`/`SupabaseHazardRpcClient` seam, `SupabaseHazardRepository` calling `rpc('nearby_hazards', params: {'lat': ..., 'lng': ..., 'radius_m': ...})` with defensive row skipping and typed `Failure` mapping (`ValidationFailure`, `NetworkFailure`, `AuthFailure`, `UnexpectedFailure`), and `UnavailableHazardRepository`.
  - Added `hazards/presentation`: `HazardsController` / `hazardsControllerProvider` (500 ms idle debouncing, zoom `< 11` gating, bounds radius, 500 m / 60 s caching, stale in-flight discard, non-blocking offline behavior), `OfflineStatusChip`, and `HazardDetailSheet` (localized type, confidence %, status, and `possiblyFixed` hint using `package:material_ui/material_ui.dart`).
  - Added crisp 1x/2x/3x PNG marker icons (`assets/icons/hazard_pothole.png` and `assets/icons/hazard_bump.png` + `2.0x/`, `3.0x/`) registered in `pubspec.yaml` `flutter.assets`.
  - Extended `MapViewportController`, `MapViewConfig`, and `MapLibreViewportController` in `map_view_builder.dart` to expose camera idle snapshots (`center`, `zoom`, visible `GeoBounds`), render distinct pothole/bump `Symbol`s (dimming `possiblyFixed` markers to 0.45 opacity), and dispatch marker taps; wired `hazardsControllerProvider`, `OfflineStatusChip`, and `HazardDetailSheet` in `MapScreen`.
  - Added Turkish and English l10n entries in `app_tr.arb` / `app_en.arb` and regenerated `lib/app/l10n/generated/**` via `flutter gen-l10n`.
- **Files touched:**
  - `pubspec.yaml`, `assets/icons/{hazard_pothole.png,hazard_bump.png,2.0x/*,3.0x/*}`
  - `lib/features/hazards/domain/{hazard_type.dart,hazard_status.dart,hazard.dart,hazard_repository.dart,geo_bounds.dart,hazard_cache.dart}`
  - `lib/features/hazards/data/{hazard_rpc_client.dart,supabase_hazard_repository.dart,unavailable_hazard_repository.dart}`
  - `lib/features/hazards/presentation/{hazards_providers.dart,hazard_detail_sheet.dart,offline_status_chip.dart}`
  - `lib/features/map/presentation/{map_view_builder.dart,map_screen.dart}`
  - `lib/app/l10n/{app_tr.arb,app_en.arb,generated/app_localizations*.dart}`
  - `test/features/hazards/domain/hazard_test.dart`, `test/features/hazards/data/supabase_hazard_repository_test.dart`, `test/features/hazards/presentation/hazards_controller_test.dart`, `test/features/map/presentation/{map_screen_test.dart,map_view_builder_test.dart,map_hazards_integration_test.dart}`
  - `docs/tasks/T-006-hazards-display.md`
- **Tests added & verified:**
  - `hazard_test.dart`: `Hazard` equality/redacted `toString()`, `GeoBounds` radius calculation + 10 km cap + zero-bounds fallback, `HazardMemoryCache` 500 m hit/miss + 60 s TTL + zoom-out miss + LRU eviction (9 tests).
  - `supabase_hazard_repository_test.dart`: RPC param passing, valid row mapping + confidence clamping, defensive skipping of malformed/unknown/fixed rows, non-list payload `UnexpectedFailure`, `PostgrestException`/`SocketException`/`TimeoutException`/`AuthException` failure mapping, coordinate/radius validation, `UnavailableHazardRepository` (6 tests).
  - `hazards_controller_test.dart`: zoom `< 11` skip + clear, rapid camera-idle debouncing + 10 km radius cap, 500 m / 60 s cache hit/miss, offline gating & stale response discard, non-blocking RPC failures (5 tests).
  - `map_view_builder_test.dart`: `symbolOptionsForHazard` icon distinction & `possiblyFixed` dimming (1 test).
  - `map_hazards_integration_test.dart`: offline chip + zero dialogs + zero fetches, 500 ms debounce + zoom gating + marker rendering + TR/EN `HazardDetailSheet` without raw coordinates + error-dialog-free RPC failure handling (3 tests).
  - Verified: `dart format lib test` (0 changed), `flutter analyze` (0 issues), `flutter test` (67/67 passed).
- **Known limits:**
  - Live `nearby_hazards` RPC rendering and `MapLibreMap` native symbol taps/icon rendering on an Android emulator/device were not executed here (T-003 live project credentials and emulator manual check stay with Chief).
  - Marker clustering on the client is intentionally out of scope (future milestone).

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only), pure-Dart `hazards/domain`, defensive `SupabaseHazardRepository` row mapping and typed `Failure`s, 500 ms idle debounce + zoom < 11 skip + 10 km bounds radius cap + ~500 m / 60 s memory cache, localized TR/EN offline chip and detail sheet without error dialogs or raw coordinates, `flutter analyze` (0 issues), and `flutter test` (67/67 passed).
- Rebased onto `main` after T-007, retaining T-007's `HazardType` (`wireValue`, `tryParse`) and merging `pubspec.yaml` dependencies + assets.
