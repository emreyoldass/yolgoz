# T-009 Detection config, domain models, and pure-Dart signal pipeline
- Status: Done
- Milestone: M2
- Suggested worker: Chief (algorithm owned by Chief per `00-roles.md` and `03-sensor-detection.md`)
- Branch: task/T-009-detection-pipeline
- Depends on: T-007 (`HazardType`, `ReportSource`, `EnqueueReport`)

## Goal
Build the pure-Dart, orientation-independent pothole and speed-bump detection pipeline with centralized configuration thresholds and replay-data unit tests. No Flutter or platform plugin imports in `domain/`.

## Context / links
- `.agents/rules/03-sensor-detection.md` (pipeline stages, thresholds, debounce, GPS accuracy gate, replay tests)
- `.agents/rules/01-architecture.md` (`domain` is pure Dart)
- `lib/features/hazards/domain/hazard_type.dart`

## Allowed files (only these may change)
- `lib/core/config/detection_config.dart` (new)
- `lib/features/detection/domain/**` (new)
- `tools/replay_data/**` (new)
- `test/features/detection/domain/**` (new)

## Acceptance criteria
- [x] `core/config/detection_config.dart`: immutable `DetectionConfig` holding all thresholds (min speed `15 km/h`, max GPS accuracy `25 m`, target sample rate `50 Hz`, gravity low-pass alpha, analysis window `1.0 s`, pothole downward+rebound thresholds, bump upward+drop thresholds, debounce `2 s` and `10 m`). Zero inline magic numbers in the pipeline.
- [x] `detection/domain`: immutable `AccelSample`, `GpsFix` (coordinate-redacted `toString()`), `DetectedHazardEvent` (`type`, `magnitude`, `speedKmh`, `latitude`, `longitude`, `accuracyM`, `timestamp`, coordinate-redacted `toString()`), `DetectionStatus`, and `DetectionRepository` interface. Pure Dart.
- [x] `detection/domain/filters/`: gravity estimator (low-pass) -> linear acceleration (gravity removed) -> projection onto vertical axis using the estimated gravity unit vector (orientation-independent).
- [x] `detection/domain/classifier/`: sliding ~1 s window feature extractor + rule-based classifier distinguishing `HazardType.pothole` (sharp downward spike followed by rebound) vs `HazardType.bump` (upward spike followed by drop), plus speed (`>= 15 km/h`), GPS accuracy (`<= 25 m`), and spatial/temporal debounce (`2 s` and `10 m`) gates.
- [x] `tools/replay_data/`: deterministic fixture datasets (smooth road, pothole, speed bump, phone-handling noise, low-speed/poor-GPS).
- [x] Unit tests in `test/features/detection/domain/**` replay every fixture dataset and verify expected detections, zero false positives on smooth road/noise, debounce suppression, and speed/accuracy gating.
- [x] `flutter analyze` and `flutter test` pass.

## Out of scope
- Platform sensor plugins (`sensors_plus`), GPS streams, Android foreground service (T-010, T-011), UI (T-012).

## Questions for Chief

## Worker report
Written by the Chief (detection algorithm is Chief-owned per `00-roles.md` and `03-sensor-detection.md`).
- Added `lib/core/config/detection_config.dart` (`DetectionConfig` with all tunable thresholds).
- Added pure-Dart domain models (`AccelSample`, `GpsFix`, `DetectedHazardEvent`, `DetectionStatus`, `DetectionRepository`), `VerticalAccelFilter` (low-pass gravity removal + unit-gravity vertical projection), `HazardWindowClassifier` (pothole downward+rebound vs bump upward+drop + phone-drop shock rejection), and `DetectionPipeline` (1 s sliding window, `>= 15 km/h`, `<= 25 m` GPS accuracy, 5 s GPS freshness, `2 s` & `10 m` Haversine debounce).
- Added 5 deterministic JSONL replay fixtures in `tools/replay_data/` and unit/replay tests in `test/features/detection/domain/`.

## Chief review
- Decision: **Done** (Chief-implemented and verified: `dart format`, `flutter analyze` 0 issues, `flutter test` all passing).
