# Decisions log
| Date | Decision | Reason |
|---|---|---|
| 2026-12-08 | Flutter + Supabase + MapLibre | Free, Android+iOS from one code base, PostGIS for geo queries |
| 2026-12-08 | Android first | No Mac; background sensing more reliable on Android |
| 2026-12-09 | App name `YolGöz`, package `yolgoz`, applicationId `com.emreyoldas.yolgoz` | Owner decision |
| 2026-12-09 | Map tiles: OpenFreeMap (`liberty` style) | Free, no API key, no usage quota |
| 2026-12-09 | Local report queue: `sqflite` (not drift) | No code generation, small single-table queue, easy ffi tests |
| 2026-12-09 | Config via `--dart-define-from-file=env/dev.json` (git-ignored) | Keeps keys out of the repo; only the anon key ships |
| 2026-12-09 | Generated l10n is committed; CI checks it is up to date | CI works without a codegen step, and drift is still caught |
| 2026-12-09 | Server rate limit: 30 reports/device/hour + 60 s same-spot dedupe | Protects free-tier quota and data quality (T-003) |
| 2026-12-09 | Retention: reports 180 days; hazards unseen 90 days become `possibly_fixed` | Free-tier storage + data freshness (T-003) |
| 2026-12-09 | Clients have no SELECT/DELETE on `reports`; delete-my-data via `delete_my_reports()` RPC | A DELETE with a WHERE clause needs SELECT and would expose other devices' rows (T-003) |
| 2026-12-12 | 5-device confirmation rule + road-sign icons | Owner decision: hazards start as `unconfirmed` (visible but passive/dimmed) until 5 unique devices report the same spot (`unique_devices >= 5`), then become `active` with full road-sign icon (M3) |
| 2026-12-12 | v2 Route hazard summary via OpenRouteService free tier (no turn-by-turn nav) | Owner decision: keep v1 0-cost/quota-free; add RAM-only A→B route pothole/bump summary in M7 without storing any route history |
