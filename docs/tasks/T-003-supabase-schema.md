# T-003 Supabase project and schema hardening (migration 0002)
- Status: Backlog
- Milestone: M0
- Suggested worker: Chief (SQL/RLS is Chief-owned per `00-roles.md`) + owner action
- Branch: task/T-003-supabase-schema
- Depends on: none (can run in parallel with T-002 and T-005)

## Goal
Stand up the free-tier Supabase project, apply `0001_init.sql`, and add `0002_hardening.sql`. The new migration closes the gaps between `0001` and `04-supabase-sql.md` / `05-security-privacy.md`: rate limiting, a retention job, input bounds, and explicit grants.

## Context / links
- `supabase/migrations/0001_init.sql` (must NOT be edited)
- `.agents/rules/04-supabase-sql.md`, `.agents/rules/05-security-privacy.md`

## Owner action
1. Create a free Supabase project. Region: closest EU region (e.g. Frankfurt).
2. Turn on Authentication, then Sign In / Providers, then **Anonymous sign-ins**.
3. Run `0001_init.sql`, then `0002_hardening.sql`, in the SQL Editor (or with `supabase db push`).
4. Share the **Project URL** and the **anon/publishable key** with the team privately. Never commit them. The service-role key is never shared.

## Allowed files (only these may change)
- `supabase/migrations/0002_hardening.sql` (new)
- `supabase/README.md` (new: how to apply migrations, which keys go where)

## Acceptance criteria
- [ ] Rate limit: a `before insert` trigger on `reports` rejects more than 30 reports per `device_id` per rolling hour, and a second report of the same type within 10 m of the device's previous one in under 60 s.
- [ ] Input bounds: `magnitude` and `speed_kmh` get `check` constraints (non-negative, `speed_kmh <= 250`).
- [ ] Retention: function `purge_old_reports()` deletes `reports` older than 180 days. It is scheduled daily with `pg_cron` if the free tier has it; otherwise this is documented as a manual/Edge-cron step.
- [ ] Hazard aging: function `mark_stale_hazards()` sets `status = 'possibly_fixed'` when `last_seen` is older than 90 days. Scheduled together with the retention job.
- [ ] Explicit grants: `revoke all` on both tables from `anon` and `authenticated`, then grant only `insert, delete` on `reports` to `authenticated` and `select` on `hazards` to `anon, authenticated`. `execute` on `nearby_hazards` goes to `anon, authenticated`.
- [ ] `nearby_hazards` caps `radius_m` at 10 km and returns at most 500 rows.
- [ ] Manual test in the SQL Editor (documented in `supabase/README.md`): inserting 2 reports from 2 devices within 15 m produces 1 hazard with `unique_devices = 2`.

## Out of scope
- Confidence model changes and "still there?" confirmations (M3).
- Delete-my-data UI (M4). The RLS delete policy already exists.

## Questions for Chief

## Worker report

## Chief review
