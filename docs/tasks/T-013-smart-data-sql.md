# T-013 5-device confirmation threshold and smart-data schema (migration 0003)
- Status: Done
- Milestone: M3
- Suggested worker: Chief (SQL/RLS is Chief-owned per `00-roles.md`) + owner action
- Branch: task/T-013-smart-data-sql
- Depends on: T-003 (Supabase hardening)

## Goal
Enforce the owner's 5-device confirmation rule in PostgreSQL/PostGIS and add community confirmation ("still there?" / "fixed") RPC support in `supabase/migrations/0003_smart_data.sql`.

## Context / links
- `supabase/migrations/0001_init.sql`, `supabase/migrations/0002_hardening.sql` (never edit applied migrations)
- `.agents/rules/04-supabase-sql.md`, `docs/DECISIONS.md` (2026-12-12 5-device rule)

## Owner action
1. Run `supabase/migrations/0003_smart_data.sql` in the Supabase Dashboard SQL Editor.

## Allowed files (only these may change)
- `supabase/migrations/0003_smart_data.sql` (new)
- `supabase/README.md` (document migration 0003 and updated contract)

## Acceptance criteria
- [x] `public.hazards.status` check constraint allows `('unconfirmed', 'active', 'possibly_fixed', 'fixed')` with default `'unconfirmed'`. Existing non-fixed rows with `unique_devices < 5` are backfilled to `'unconfirmed'`.
- [x] `merge_report_into_hazard()` creates new hazards as `'unconfirmed'` (`unique_devices = 1`, `confidence = 0.2`) and promotes a hazard to `'active'` once `unique_devices >= 5` (updating `confidence = least(1.0, unique_devices / 5.0)` and `last_seen = now()`).
- [x] `nearby_hazards(lat, lng, radius_m)` returns `unique_devices int` alongside `id, type, lat, lng, confidence, status`, includes `'unconfirmed'`, `'active'`, and `'possibly_fixed'` (excludes `'fixed'`), and keeps the 10 km / 500 row cap.
- [x] `public.hazard_votes` table (with RLS ON, default deny) + `SECURITY DEFINER` RPC `vote_hazard(p_hazard_id uuid, p_verdict text)` (`'still_there'` or `'fixed'`), 1 vote per `(hazard_id, device_id)` (upsert), promoting to `'fixed'` when >= 3 unique devices vote `'fixed'`, and refreshing `last_seen` on `'still_there'`.
- [x] Explicit `revoke all` / `grant execute` so clients only interact via RPCs.

## Out of scope
- Flutter client UI (T-014, T-015).

## Questions for Chief

## Worker report
Written by the Chief (SQL/RLS is Chief-owned per `00-roles.md`).
- Added `supabase/migrations/0003_smart_data.sql`: adds `'unconfirmed'` status as default, backfills existing hazards with `unique_devices < 5`, updates `merge_report_into_hazard()` to keep hazards `'unconfirmed'` until `unique_devices >= 5` then promote to `'active'`, adds `unique_devices` to `nearby_hazards()`, adds `public.hazard_votes` (RLS ON, default deny) + `vote_hazard(p_hazard_id, p_verdict)` RPC (`'still_there'` / `'fixed'`, 3 `'fixed'` votes -> `'fixed'`), and updates `delete_my_reports()` to also clear `hazard_votes`.
- Updated `supabase/README.md` with migration 0003 and updated client RPC contract.

## Chief review
- Decision: **Done** (approved and merged).
- Owner applied `0003_smart_data.sql` cleanly in Supabase SQL Editor. 5-device confirmation rule (`unconfirmed` -> `active`), `unique_devices` in `nearby_hazards`, and `vote_hazard()` RPC are live.
