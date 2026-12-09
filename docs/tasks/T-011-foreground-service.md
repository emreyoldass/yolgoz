# T-011 Android foreground service for background detection
- Status: Backlog
- Milestone: M2
- Suggested worker: strong coder worker
- Branch: task/T-011-foreground-service
- Depends on: T-010 (sensor adapters)

## Goal
Run automatic hazard detection inside an Android foreground service so detection continues reliably while the screen is off or another navigation app is in front, with a clear ongoing notification and strict battery/privacy discipline.

## Context / links
- `.agents/rules/01-architecture.md` (detection runs independently of UI via foreground service)
- `.agents/rules/03-sensor-detection.md` (no wake locks outside a trip, stop when stationary)
- `.agents/rules/05-security-privacy.md` (clear notification and permission rationale)
- `android/app/src/main/AndroidManifest.xml`

## Dependencies to add (only these)
- `flutter_foreground_task`

## Allowed files (only these may change)
- `pubspec.yaml`, `pubspec.lock` (only `flutter_foreground_task`)
- `android/app/src/main/AndroidManifest.xml`
- `lib/features/detection/data/**`
- `test/features/detection/data/**`

## Acceptance criteria
- [ ] Android manifest declares `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, and the foreground service entry with `foregroundServiceType="location"`.
- [ ] `DetectionServiceRunner` interface + `ForegroundTaskDetectionRunner` starts/stops the foreground service with a clear ongoing notification ("YolGöz" / localized title & body passed from UI) and exposes reactive running state.
- [ ] Service starts `DetectionEngine` (T-010) on start, stops all sensor/GPS streams immediately on stop or task removal, and acquires no wake locks when stopped.
- [ ] Graceful no-op/unsupported handling on non-Android platforms (Windows/web/iOS) so tests and desktop builds never crash.
- [ ] Unit tests with a fake `DetectionServiceRunner` cover start, idempotent double-start, stop cleanup, and error recovery.
- [ ] `flutter analyze` and `flutter test` pass.

## Out of scope
- iOS background sensing (not supported in M2), UI controls and permission rationale sheets (T-012).

## Questions for Chief

## Worker report

## Chief review
