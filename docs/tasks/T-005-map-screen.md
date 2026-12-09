# T-005 Map screen (MapLibre + OpenFreeMap) with location permission
- Status: Backlog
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
- [ ] Structure: `map/domain` holds `LatLngPoint` and a `LocationRepository` interface (pure Dart). `map/data` holds `GeolocatorLocationRepository`. `map/presentation` holds `MapScreen` and its providers.
- [ ] Before the system dialog, a localized rationale sheet explains that location is used only to show nearby hazards and is never stored as a route.
- [ ] Permission denied or permanently denied: the map opens centered on Türkiye (39.0, 35.0, zoom 5.5) with a small localized banner that can open app settings.
- [ ] Permission granted: the camera centers on the user (zoom 15) and shows the user-location layer. A "my location" FAB re-centers.
- [ ] The router's `/` route shows `MapScreen`. The TR/EN language toggle stays reachable (app bar action or overflow).
- [ ] No coordinates are logged (`print`/`debugPrint`) anywhere.
- [ ] Widget tests use a fake `LocationRepository` for the granted and denied paths. The MapLibre widget is behind a seam so tests do not need a platform view.
- [ ] Manual check: runs on the `phone_2` emulator, map tiles load, and location works with the emulator's location controls.
- [ ] `flutter analyze` and `flutter test` pass.

## Out of scope
- Hazard markers (T-006), report buttons (T-008), background location (M2).

## Questions for Chief

## Worker report

## Chief review
