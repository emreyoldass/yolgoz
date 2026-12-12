# Supabase backend

## Apply migrations
Run the files in `migrations/` **in order**, either in the Supabase Dashboard SQL Editor or with `supabase db push`:
1. `0001_init.sql`: tables, PostGIS, the 15 m merge trigger, `nearby_hazards`, RLS.
2. `0002_hardening.sql`: rate limit, input bounds, retention and aging (pg_cron), grants, `delete_my_reports()`.
3. `0003_smart_data.sql`: 5-device confirmation rule (`unconfirmed` until `unique_devices >= 5`, then `active`), `unique_devices` in `nearby_hazards`, and `vote_hazard()` RPC (`still_there` / `fixed`).

Never edit a migration that has already been applied. Add a new numbered file instead.

## Project settings
- Authentication, then Sign In / Providers: **Anonymous sign-ins = ON**.
- Database, then Extensions: `postgis` and `pg_cron` are enabled by the migrations.

## Keys
| Key | Where it goes |
|---|---|
| Project URL | `env/dev.json` → `SUPABASE_URL` (git-ignored) |
| anon / publishable key | `env/dev.json` → `SUPABASE_ANON_KEY` (git-ignored). Only key allowed in the app |
| service_role / secret key | **Never** in the repo, the app, CI logs or chat |

## Client contract
- `insert` into `reports` with `device_id = auth.uid()`. Do **not** chain `.select()`: clients have no SELECT on `reports`.
- Errors `rate_limit_exceeded` / `duplicate_report` (SQLSTATE `P0001`) are final. Drop the report and do not retry.
- Read hazards only via `rpc('nearby_hazards', {lat, lng, radius_m})`. Returns `id, type, lat, lng, confidence, status, unique_devices` (radius capped at 10 km, max 500 rows). Hazards with `< 5` unique devices have `status = 'unconfirmed'`; once `>= 5` unique devices report the same spot, `status` becomes `'active'`.
- Community confirmation: `rpc('vote_hazard', {p_hazard_id, p_verdict})` where `p_verdict` is `'still_there'` or `'fixed'` (3 `'fixed'` votes mark the hazard `'fixed'`).
- Delete-my-data: `rpc('delete_my_reports')` (deletes the caller's `reports` and `hazard_votes`).

## Manual check (SQL Editor, runs as `postgres`)
```sql
-- two devices, same type, ~4 m apart -> expect 1 hazard with unique_devices = 2
insert into public.reports (device_id, type, source, geom)
values (gen_random_uuid(), 'pothole', 'manual', st_point(32.85000, 39.92)::geography);
insert into public.reports (device_id, type, source, geom)
values (gen_random_uuid(), 'pothole', 'manual', st_point(32.85005, 39.92)::geography);

select type, report_count, unique_devices, confidence, status from public.hazards;
select * from public.nearby_hazards(39.92, 32.85, 1000);

-- rate limit / dedupe: same device twice at the same spot -> second insert fails with duplicate_report
-- cleanup
delete from public.reports; delete from public.hazards;
```
