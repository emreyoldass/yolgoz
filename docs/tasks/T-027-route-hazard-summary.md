# T-027 v2 Route hazard summary (OpenRouteService free tier, RAM-only)
- Status: Done
- Milestone: M7
- Suggested worker: strong coder worker
- Branch: task/T-027-route-hazard-summary
- Depends on: T-006 (HazardRepository), T-018 (MapNavigationDrawer), T-024 (HazardSeverity)

## Goal
Let users check *"Bu rotada kaç çukur/tümsek var?"* for an A→B trip using OpenRouteService's free tier (optional `ORS_API_KEY` via `--dart-define-from-file=env/dev.json`), matching nearby hazards along the route corridor entirely in RAM (never saving route history to disk or backend).

## Context / links
- `.agents/rules/05-security-privacy.md` (never store trips, routes, or continuous location traces)
- `docs/DECISIONS.md` (2026-12-12 OpenRouteService free tier, RAM-only)
- `lib/core/config/app_config.dart`, `env/example.json`
- `lib/app/router/app_router.dart`, `lib/features/map/presentation/map_navigation_drawer.dart`

## Allowed files (only these may change)
- `lib/core/config/app_config.dart` (add optional `orsApiKey` from `String.fromEnvironment('ORS_API_KEY')`)
- `env/example.json` (document optional `ORS_API_KEY`)
- `lib/features/route/**` (new: `domain/`, `data/`, `presentation/`)
- `lib/app/router/app_router.dart` (add `/route-summary` route)
- `lib/features/map/presentation/map_navigation_drawer.dart` (add "Rota Çukur Özeti" item)
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/route/**` (new)

## Acceptance criteria
- [x] `route/domain` (pure Dart, zero Flutter/HTTP imports):
  - Immutable `PlaceSuggestion` (`label`, `position`, redacted `toString()`), `RoutePath` (`points`, `distanceKm`, `durationMinutes`, redacted `toString()`), `RouteHazardSummary` (`route`, `hazardsAlongRoute`, `potholeCount`, `bumpCount`, `confirmedCount`, `severeCount`), and `RouteRepository` interface (`searchPlaces`, `fetchDrivingRoute`).
  - `RouteHazardAnalyzer.findHazardsAlongRoute(RoutePath route, List<Hazard> hazards, {double corridorMeters = 35.0})`: pure point-to-segment distance in meters selecting hazards within `corridorMeters` of the route polyline.
- [x] `route/data`: `OpenRouteServiceRepository` calling free OpenRouteService Geocode Search + Driving-Car Directions via `dart:io` `HttpClient` (injectable HTTP callback for tests, zero new pubspec packages!), mapping errors cleanly to typed `Failure`s (`BackendUnavailableFailure` when `ORS_API_KEY` is empty, `NetworkFailure`, `UnexpectedFailure`).
- [x] `route/presentation`: `RouteSummaryScreen` at `/route-summary` (opened from `MapNavigationDrawer` **"Rota Çukur Özeti"** / **"Route Hazard Summary"**):
  - Destination search input + suggestion list (start uses current GPS or map center).
  - Queries `RouteRepository.fetchDrivingRoute` + `HazardRepository.nearby` covering the route bounds (capped at 10 km) + `RouteHazardAnalyzer`.
  - Displays clear localized summary (*"Bu rotada X çukur, Y tümsek var"*, distance km, duration min, confirmed/severe counts, and RAM-only privacy notice).
  - Gracefully shows a helpful localized hint when `ORS_API_KEY` is not configured.
- [x] Unit & widget tests with fakes cover: polyline corridor matching (inside/outside 35 m), `OpenRouteServiceRepository` JSON parsing & error mapping, `RouteSummaryScreen` search -> analyze -> summary & unconfigured-key fallback in TR/EN.
- [x] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Turn-by-turn navigation, saving/bookmarking routes, new pubspec dependencies.

## Questions for Chief

## Worker report
- **Changed / added files**:
  - `lib/core/config/app_config.dart`, `env/example.json`: Added optional `orsApiKey` (`String.fromEnvironment('ORS_API_KEY')`) and `hasOrsKey`.
  - `lib/features/route/domain/`: Added pure-Dart `PlaceSuggestion`, `RoutePath`, `RouteHazardSummary` (all with coordinate-redacted `toString()`), `RouteRepository` (`searchPlaces`, `fetchDrivingRoute` + sealed result types), and `RouteHazardAnalyzer` (point-to-segment geodesic corridor matching at 35 m + bounded 10 km query circle planner).
  - `lib/features/route/data/open_route_service_repository.dart`: Added OpenRouteService free-tier client (`/geocode/autocomplete` + `/v2/directions/driving-car/geojson`) using `dart:io` `HttpClient` with injectable `RouteHttpExecutor` (zero new pubspec dependencies) and typed `Failure` mapping.
  - `lib/features/route/presentation/route_providers.dart`, `route_summary_screen.dart`: Added RAM-only Riverpod controller and `/route-summary` Material 3 screen with destination search, GPS/map-center origin, hazard corridor summary card, missing-API-key notice, driver safety reminder, and RAM-only privacy notice.
  - `lib/app/router/app_router.dart`, `lib/features/map/presentation/map_navigation_drawer.dart`: Wired `/route-summary` and added **"Rota Çukur Özeti"** / **"Route Hazard Summary"** drawer entry.
  - `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`: Added TR/EN localizations and regenerated l10n files.
  - `test/features/route/`: Added unit and widget tests (`route_hazard_analyzer_test.dart`, `open_route_service_repository_test.dart`, `route_summary_screen_test.dart`).
- **Verification commands & results**:
  - `flutter gen-l10n`: exited 0
  - `dart format lib test` / `dart format --output=none --set-exit-if-changed lib test`: 0 diffs
  - `flutter analyze`: No issues found!
  - `flutter test`: All 262 tests passed!

## Chief review
- Approved by Chief. Pure-Dart `RouteHazardAnalyzer` & immutable redacted domain models, zero new dependencies (`dart:io` `HttpClient` with injectable executor), strictly RAM-only (no route persistence), graceful unconfigured `ORS_API_KEY` handling, TR/EN localized, strictly within Allowed files. Rebased onto `main` (post T-026) and verified with `flutter gen-l10n`, `dart format`, `flutter analyze`, and full `flutter test`.
