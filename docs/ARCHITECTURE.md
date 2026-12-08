# Architecture

```
[Phone app: Flutter]
  detection/ (accelerometer + gyro + GPS, foreground service)
  report/    (manual Pothole / Bump buttons)
  map/       (MapLibre, hazard markers)
  alerts/    (proximity warning)
        | HTTPS (supabase client, anonymous auth)
[Supabase]
  Postgres + PostGIS: reports -> trigger clusters -> hazards
  RLS: insert own reports, read hazards
```

## Data flow
1. Detection or manual button creates a `Report` -> local queue.
2. Queue syncs to `reports` (online).
3. DB trigger merges reports within 15 m (same type) into one `hazard`, updates `unique_devices` and `confidence`.
4. App loads hazards in the visible map bounds (`nearby_hazards`).
5. Hazards not re-confirmed for a long time become `possibly_fixed`.

## Layers
presentation (widgets, Riverpod providers) -> domain (entities, use cases, repository interfaces) -> data (Supabase, local DB, sensors).

## Free stack
Flutter, MapLibre + free tile source (OpenFreeMap/MapTiler free/Protomaps), Supabase free tier, GitHub + Actions/Codemagic, Crashlytics.

## Platform notes
Android first (APK via GitHub Releases). iOS later: cloud macOS CI; iOS starts with map + manual reports because background sensing is restricted.
