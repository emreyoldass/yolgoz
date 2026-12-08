---
trigger: glob
globs: "lib/features/detection/**"
description: Sensor-based pothole/bump detection rules
---
# Detection rules (algorithm owned by Chief)
- Only run while the user is in a vehicle (activity recognition) AND speed >= 15 km/h.
- Pipeline: raw accel -> remove gravity (high-pass) -> project to vertical axis using device orientation -> window (~1 s) -> features -> classify.
- Pothole = sharp downward spike followed by rebound; Bump = upward spike followed by drop. Thresholds live in `core/config/detection_config.dart`, never inline.
- Debounce: ignore new events within 2 s and 10 m of the previous one.
- Every event carries: type, magnitude, speed, lat/lng, accuracy, timestamp. Drop events with GPS accuracy > 25 m.
- Battery: sample at the lowest rate that works, stop when stationary, no wake locks outside a trip.
- Pure functions in `filters/` and `classifier/` MUST have unit tests using recorded data from `tools/replay_data/`.
- Do not change thresholds or the algorithm without a Chief-approved card.
