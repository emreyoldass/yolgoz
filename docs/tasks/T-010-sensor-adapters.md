# T-010 Sensor and GPS stream adapters with report queue wiring
- Status: Done
- Milestone: M2
- Suggested worker: strong coder worker
- Branch: task/T-010-sensor-adapters
- Depends on: T-007 (report queue), T-009 (detection pipeline)

## Goal
Connect real device accelerometer and GPS streams to the T-009 detection pipeline, add a vehicle-motion/stationary battery gate, and forward confirmed detections into T-007's `EnqueueReport(source: ReportSource.sensor)`.

## Context / links
- `.agents/rules/03-sensor-detection.md` (vehicle gate, battery discipline, stop when stationary)
- `.agents/rules/05-security-privacy.md` (discrete events only; never persist continuous GPS traces)
- `lib/features/detection/domain/**` (T-009)
- `lib/features/report/domain/enqueue_report.dart` (T-007)

## Dependencies to add (only these)
- `sensors_plus`

## Allowed files (only these may change)
- `pubspec.yaml`, `pubspec.lock` (only `sensors_plus`)
- `lib/features/detection/data/**` (new)
- `test/features/detection/data/**` (new)

## Acceptance criteria
- [x] `SensorStreamSource` interface + `SensorsPlusStreamSource` sampling accelerometer at `DetectionConfig.sampleRateHz` (~50 Hz) and cancelling subscription cleanly on stop.
- [x] `GpsStreamSource` interface + `GeolocatorGpsStreamSource` providing latest `GpsFix` in memory only (never written to disk or logged) and cancelling cleanly on stop.
- [x] `ActivityGate` interface (in-vehicle / moving check) + default speed/stationary gate that pauses high-rate processing when stationary and resumes when moving (`>= 15 km/h`).
- [x] `DetectionEngine` / `DetectionRepositoryImpl` runs the T-009 pipeline on incoming streams and calls `EnqueueReport(type, source: ReportSource.sensor, latitude, longitude, magnitude, speedKmh)` for each confirmed event.
- [x] Riverpod providers in `lib/features/detection/data/detection_providers.dart`.
- [x] Unit tests with fake sensor/GPS/activity streams and fake `ReportRepository` verify: pothole & bump end-to-end enqueue with `source: sensor`, stationary pause, GPS > 25 m drop, and clean stream disposal.
- [x] `flutter analyze` and `flutter test` pass.

## Out of scope
- Android foreground service / notification (T-011), UI toggle (T-012), ML classifier.

## Questions for Chief

## Worker report
- **Goal & scope:** Added `sensors_plus` and implemented the data-layer sensor/GPS adapters, stationary battery gate, `DetectionEngine` (`DetectionRepository`), and Riverpod providers wiring T-009 `DetectionPipeline` into T-007 `EnqueueReport(source: ReportSource.sensor)`.
- **Files changed:**
  - `pubspec.yaml`, `pubspec.lock` (added `sensors_plus: ^7.1.1`)
  - `lib/features/detection/data/sensor_stream_source.dart` (`SensorStreamSource`, `SensorsPlusStreamSource` sampling at `DetectionConfig.sampleRateHz` = 20 ms / 50 Hz)
  - `lib/features/detection/data/gps_stream_source.dart` (`GpsStreamSource`, `GeolocatorGpsStreamSource` converting m/s -> km/h via `* 3.6`, clamping negative/non-finite speeds to `0.0`, in-memory only)
  - `lib/features/detection/data/activity_gate.dart` (`ActivityGate`, `SpeedStationaryActivityGate` pausing after configurable stationary idle window below `minSpeedKmh` and resuming at `>= minSpeedKmh`)
  - `lib/features/detection/data/detection_engine.dart` (`DetectionEngine` implementing `DetectionRepository`, cancelling accelerometer stream when stationary, resetting pipeline, forwarding confirmed events to `EnqueueReport(source: ReportSource.sensor)`)
  - `lib/features/detection/data/detection_providers.dart` (Riverpod providers: `detectionConfigProvider`, `sensorStreamSourceProvider`, `gpsStreamSourceProvider`, `activityGateProvider`, `detectionEngineProvider`, `detectionRepositoryProvider`, `detectionStatusProvider`)
  - `test/features/detection/data/sensor_and_gps_sources_test.dart`
  - `test/features/detection/data/activity_gate_test.dart`
  - `test/features/detection/data/detection_engine_test.dart`
- **Verification:** `dart format lib test` (0 changes), `flutter analyze` (0 issues), `flutter test` (129/129 passed, including 11 new tests under `test/features/detection/data/`).
- **Known limits:** Default `ActivityGate` uses GPS speed + stationary idle window; OS-level Activity Recognition and Android foreground service lifecycle are deferred to T-011 as scoped.

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (only `sensors_plus` added; `lib/features/detection/data/**` and `test/features/detection/data/**`), in-memory transient GPS handling without trace persistence, stationary accelerometer pause/resume battery discipline, end-to-end `EnqueueReport(source: ReportSource.sensor)` wiring, `dart format` (0 changed), `flutter analyze` (0 issues), and `flutter test` (129/129 passed).
