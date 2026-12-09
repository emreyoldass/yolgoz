# T-005 Map screen (MapLibre + OpenFreeMap) with location permission
- Status: Done
- Milestone: M1
- Suggested worker: strong coder worker (native map + permissions)
- Branch: task/T-005-map-screen
- Depends on: T-001 (Done). Can run in parallel with T-002, T-003, T-004.

## Goal
Replace the placeholder home screen with a full-screen map. Ask for foreground location permission with a clear in-app explanation first. Center on the user when allowed, and fall back to a default view of Türkiye when denied. The app must stay fully usable without location permission.

## Context / links
- `docs/ARCHITECTURE.md` (map feature), `docs/DECISIONS.md`
- `.agents/rules/05-security-privacy.md` (permission explanation first; manual mode if denied)
- Free tiles, no API key: OpenFreeMap style `https://tiles.openfreemap.org/styles/liberty`

## Dependencies to add (only these)
- `maplibre_gl` (latest stable)
- `geolocator` (latest stable)

## Allowed files (only these may change)
- `pubspec.yaml`, `pubspec.lock`
- `lib/features/map/**`
- `lib/app/router/app_router.dart`
- `lib/app/screens/home_placeholder_screen.dart` (delete)
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `android/app/src/main/AndroidManifest.xml` (`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `INTERNET` only)
- `ios/Runner/Info.plist` (`NSLocationWhenInUseUsageDescription` only)
- `test/features/map/**`, `test/app/app_test.dart`

## Acceptance criteria
- [x] Structure: `map/domain` holds `LatLngPoint` and a `LocationRepository` interface (pure Dart). `map/data` holds `GeolocatorLocationRepository`. `map/presentation` holds `MapScreen` and its providers.
- [x] Before the system dialog, a localized rationale sheet explains that location is used only to show nearby hazards and is never stored as a route.
- [x] Permission denied or permanently denied: the map opens centered on Türkiye (39.0, 35.0, zoom 5.5) with a small localized banner that can open app settings.
- [x] Permission granted: the camera centers on the user (zoom 15) and shows the user-location layer. A "my location" FAB re-centers.
- [x] The router's `/` route shows `MapScreen`. The TR/EN language toggle stays reachable (app bar action or overflow).
- [x] No coordinates are logged (`print`/`debugPrint`) anywhere.
- [x] Widget tests use a fake `LocationRepository` for the granted and denied paths. The MapLibre widget is behind a seam so tests do not need a platform view.
- [ ] Manual check: runs on the `phone_2` emulator, map tiles load, and location works with the emulator's location controls.
- [x] `flutter analyze` and `flutter test` pass.

## Out of scope
- Hazard markers (T-006), report buttons (T-008), background location (M2).

## Questions for Chief

## Worker report
- **Start summary:**
  - **Goal:** Replace the placeholder home screen with a full-screen MapLibre map (OpenFreeMap liberty style) using a localized location permission rationale sheet, centering on the user (zoom 15) when granted and falling back to Türkiye (39.0, 35.0, zoom 5.5) with a settings banner when denied.
  - **Allowed files:** `pubspec.yaml`, `pubspec.lock`, `lib/features/map/**`, `lib/app/router/app_router.dart`, deleting `lib/app/screens/home_placeholder_screen.dart`, `lib/app/l10n/{app_tr.arb,app_en.arb,generated/**}`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`, `test/features/map/**`, `test/app/app_test.dart`.
  - **Acceptance criteria:** Clean `map/{domain,data,presentation}` separation (`LatLngPoint` & `LocationRepository` pure Dart), rationale sheet before OS dialog, granted/denied map behaviors + my-location FAB, `/` route + reachable TR/EN toggle, no coordinate logging, fake-backed widget tests behind a `MapViewBuilder` seam, `flutter analyze` & `flutter test` green, debug APK build check (emulator manual check left for Chief).
- **What changed:**
  - Added `maplibre_gl` (`^0.28.1`) and `geolocator` (`^14.2.0`) and declared Android (`INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`) and iOS (`NSLocationWhenInUseUsageDescription`) foreground permissions.
  - Added pure-Dart `map/domain` (`LatLngPoint` with redacted `toString()`, `LocationPermissionStatus`, `LocationFixResult`/`LocationFailureReason`, `LocationRepository`, `MapConstants` for Türkiye `39.0, 35.0` zoom `5.5`, user zoom `15.0`, and OpenFreeMap `liberty` style URL).
  - Implemented `GeolocatorLocationRepository` in `map/data` mapping Geolocator permissions, explicit typed failures (`UnexpectedFailure`), and timeout fallback to last known position without logging coordinates.
  - Implemented `map/presentation` with `MapViewBuilder`/`MapViewportController` seam (`buildMapLibreMapView`), `MapController`/`MapViewState` Riverpod providers, `LocationRationaleSheet` shown prior to OS permission request, compact `LocationDeniedBanner` with Open Settings action, lifecycle permission refresh on resume, and `MapScreen` with full-screen map, My Location FAB, and reachable TR/EN language toggle in the `AppBar`.
  - Replaced `HomePlaceholderScreen` with `MapScreen` on `/` in `app_router.dart`, deleted `home_placeholder_screen.dart`, and updated `app_tr.arb`, `app_en.arb`, and generated localization files via `flutter gen-l10n`.
- **Files touched:**
  - `pubspec.yaml`, `pubspec.lock`
  - `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`
  - `lib/features/map/domain/{lat_lng_point.dart,location_permission_status.dart,location_repository.dart,map_constants.dart}`
  - `lib/features/map/data/geolocator_location_repository.dart`
  - `lib/features/map/presentation/{map_view_builder.dart,map_providers.dart,location_rationale_sheet.dart,location_denied_banner.dart,map_screen.dart}`
  - `lib/app/router/app_router.dart`, deleted `lib/app/screens/home_placeholder_screen.dart` (and populated `.gitkeep` files in `map/**`)
  - `lib/app/l10n/{app_tr.arb,app_en.arb,generated/**}`
  - `test/features/map/domain/lat_lng_point_test.dart`, `test/features/map/data/geolocator_location_repository_test.dart`, `test/features/map/presentation/map_screen_test.dart`, `test/app/app_test.dart`
- **Tests added & verified:**
  - `lat_lng_point_test.dart`: equality, hashCode, redacted `toString()` (2 tests).
  - `geolocator_location_repository_test.dart`: permission mapping, concurrent request handling, position fetch success/serviceDisabled/permissionDenied/timeout fallback, `openAppSettings` (7 tests).
  - `map_screen_test.dart`: rationale before OS prompt + accept -> user zoom 15, rationale dismiss -> Türkiye fallback + settings banner, OS deny -> Türkiye fallback + settings banner, permanent deny -> skips rationale + settings banner, already granted -> skips rationale + FAB re-center, denied FAB tap -> re-opens rationale, serviceDisabled non-blocking feedback (7 tests).
  - `app_test.dart`: root route renders `MapScreen` in Turkish by default and toggles TR/EN cleanly (2 tests).
  - Verified after final code edits: `dart format lib test` (0 changed), `flutter analyze` (0 issues), `flutter test` (20/20 passed), and `flutter build apk --debug --target-platform android-x64` (`app-debug.apk` built cleanly; `flutter.minSdkVersion` is already 24 so `build.gradle.kts` needed no change).
- **Known limits:**
  - Manual emulator check on `phone_2` (live OpenFreeMap tile loading and emulator GPS controls) is left unticked for Chief device verification.
  - `iOS` build was not executed on Windows (to be verified on macOS CI).

## Chief review
**Decision: Done — approved for merge (2026-12-09).**

Verified: `flutter analyze` 0 issues, `flutter test` 20/20 passed, `flutter build apk --debug --target-platform android-x64` built cleanly without `minSdk` changes. Scope strictly within allowed files, `LatLngPoint.toString()` redacted, zero coordinate logging, foreground-only permissions, localized rationale sheet before OS dialog, and clean `MapViewBuilder` seam. Reconciled `pubspec.yaml` / `pubspec.lock` with T-004 on merge to `main`. Live emulator tile/GPS verification can be run directly in VS Code on `phone_2`.
