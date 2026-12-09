# T-011 Android foreground service for background detection
- Status: Done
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
- [x] Android manifest declares `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, and the foreground service entry with `foregroundServiceType="location"`.
- [x] `DetectionServiceRunner` interface + `ForegroundTaskDetectionRunner` starts/stops the foreground service with a clear ongoing notification ("YolGöz" / localized title & body passed from UI) and exposes reactive running state.
- [x] Service starts `DetectionEngine` (T-010) on start, stops all sensor/GPS streams immediately on stop or task removal, and acquires no wake locks when stopped.
- [x] Graceful no-op/unsupported handling on non-Android platforms (Windows/web/iOS) so tests and desktop builds never crash.
- [x] Unit tests with a fake `DetectionServiceRunner` cover start, idempotent double-start, stop cleanup, and error recovery.
- [x] `flutter analyze` and `flutter test` pass.

## Out of scope
- iOS background sensing (not supported in M2), UI controls and permission rationale sheets (T-012).

## Questions for Chief

## Worker report
- Added `flutter_foreground_task` (`^11.0.3`) via `flutter pub add flutter_foreground_task`.
- Updated `android/app/src/main/AndroidManifest.xml` with `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, and `com.pravera.flutter_foreground_task.service.ForegroundService` (`foregroundServiceType="location"`, `exported="false"`, `stopWithTask="true"`).
- Added `lib/features/detection/data/detection_service_runner.dart` with `DetectionNotificationConfig`, `DetectionServiceRunner` (including `isRunningStream`), and `ForegroundTaskDetectionRunner` (silent low-importance `yolgoz_detection` channel, no boot/update auto-start, no wake/Wi-Fi locks, `stopWithTask: true`, graceful no-op on non-Android platforms).
- Added `lib/features/detection/data/foreground_detection_repository.dart` composing `DetectionRepository` (`DetectionEngine`) and `DetectionServiceRunner` with ordered start/stop, idempotent double-start/stop, error recovery, and `DetectionStatus.unsupported` on unsupported platforms.
- Updated `lib/features/detection/data/detection_providers.dart` to expose `detectionServiceRunnerProvider` and wire `detectionRepositoryProvider` through `ForegroundDetectionRepository`.
- Added 9 unit tests in `test/features/detection/data/foreground_detection_repository_test.dart` and updated `test/features/detection/data/detection_engine_test.dart` Riverpod wiring test with a fake `DetectionServiceRunner`.
- Verified `dart format lib test` (0 changed), `flutter analyze` (0 issues), and `flutter test` (138/138 passing).

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (only `flutter_foreground_task` added, `AndroidManifest.xml`, `lib/features/detection/data/**`, `test/features/detection/data/**`), Android foreground service permissions + `foregroundServiceType="location"` + `stopWithTask="true"`, zero wake/Wi-Fi locks, idempotent start/stop + error rollback, graceful non-Android unsupported state, `dart format` (0 changed), `flutter analyze` (0 issues), and `flutter test` (138/138 passed).
