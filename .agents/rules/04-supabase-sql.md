---
trigger: glob
globs: "supabase/**"
description: Database and backend rules
---
# Supabase / PostGIS
- All schema changes are new numbered files in `supabase/migrations/`. Never edit an applied migration.
- Use `geography(point, 4326)` and GiST indexes for every spatial column.
- Row Level Security ON for every table. Default deny; add explicit policies.
- Clients may only INSERT into `reports` (own `device_id = auth.uid()`) and SELECT from `hazards`.
- Distances in meters. Cluster radius 15 m (config in SQL function, documented).
- Stay inside the free tier: avoid unbounded tables; add a retention job for old `reports`.
- The service-role key never appears in the repo or the app.
