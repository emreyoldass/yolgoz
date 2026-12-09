# T-010 Sensor and GPS stream adapters with report queue wiring
- Status: Backlog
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
- [ ] `SensorStreamSource` interface + `SensorsPlusStreamSource` sampling accelerometer at `DetectionConfig.sampleRateHz` (~50 Hz) and cancelling subscription cleanly on stop.
- [ ] `GpsStreamSource` interface + `GeolocatorGpsStreamSource` providing latest `GpsFix` in memory only (never written to disk or logged) and cancelling cleanly on stop.
- [ ] `ActivityGate` interface (in-vehicle / moving check) + default speed/stationary gate that pauses high-rate processing when stationary and resumes when moving (`>= 15 km/h`).
- [ ] `DetectionEngine` / `DetectionRepositoryImpl` runs the T-009 pipeline on incoming streams and calls `EnqueueReport(type, source: ReportSource.sensor, latitude, longitude, magnitude, speedKmh)` for each confirmed event.
- [ ] Riverpod providers in `lib/features/detection/data/detection_providers.dart`.
- [ ] Unit tests with fake sensor/GPS/activity streams and fake `ReportRepository` verify: pothole & bump end-to-end enqueue with `source: sensor`, stationary pause, GPS > 25 m drop, and clean stream disposal.
- [ ] `flutter analyze` and `flutter test` pass.

## Out of scope
- Android foreground service / notification (T-011), UI toggle (T-012), ML classifier.

## Questions for Chief

## Worker report

## Chief review
