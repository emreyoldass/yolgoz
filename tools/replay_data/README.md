# Replay datasets for detection tests

Each `.jsonl` file contains newline-delimited 50 Hz sensor samples used by unit tests in `test/features/detection/domain/detection_pipeline_replay_test.dart`.

## Schema
```json
{"t_ms": 0, "ax": 0.0, "ay": 0.0, "az": 9.81, "speed_kmh": 45.0, "accuracy_m": 6.0, "lat": 39.92000, "lng": 32.85000}
```

- `t_ms`: milliseconds since start of clip.
- `ax`, `ay`, `az`: raw accelerometer readings in m/s² (including gravity).
- `speed_kmh`: ground speed in km/h.
- `accuracy_m`: horizontal GPS accuracy radius in meters.
- `lat`, `lng`: synthetic test coordinates (never real user locations).
