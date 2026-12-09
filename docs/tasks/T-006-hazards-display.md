# T-006 Hazards: load and display nearby hazards
- Status: Backlog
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
- [ ] `hazards/domain`: immutable `Hazard` (`id`, `HazardType {pothole, bump}`, `LatLngPoint`, `confidence`, `HazardStatus {active, possiblyFixed}`) and a `HazardRepository` interface with `nearby(center, radiusM)`. Pure Dart.
- [ ] `hazards/data`: `SupabaseHazardRepository` calls the RPC and maps rows defensively (unknown type or status rows are skipped, not crashed on). Errors map to typed `Failure`s.
- [ ] Fetching is debounced (500 ms after the camera goes idle) and skipped below zoom 11. The radius comes from the visible bounds, capped at 10 km.
- [ ] Results are cached in memory by a rounded center (about 500 m) for 60 s to save free-tier quota.
- [ ] When the backend is unavailable (from T-004), the map still works and shows a small localized "offline" chip. No error dialogs.
- [ ] Unit tests: row mapping including bad rows, debounce/zoom gating logic, cache hit/miss. All tests use a fake repository.
- [ ] `flutter analyze` and `flutter test` pass.

## Out of scope
- Clustering markers on the client, confirmation flow (M3), alerts (M4).

## Questions for Chief

## Worker report

## Chief review
