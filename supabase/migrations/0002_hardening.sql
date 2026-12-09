-- 0002_hardening.sql
-- Closes gaps between 0001_init.sql and .agents/rules/04-supabase-sql.md / 05-security-privacy.md:
-- server-side rate limiting, input bounds, retention, hazard aging, explicit grants,
-- a bounded nearby_hazards(), and a delete-my-data RPC.
-- Never edit this file after it has been applied; add 0003_*.sql instead.

-- ---------------------------------------------------------------------------
-- 1. Input bounds
-- ---------------------------------------------------------------------------
alter table public.reports
  add constraint reports_magnitude_range check (magnitude is null or magnitude >= 0),
  add constraint reports_speed_range check (speed_kmh is null or (speed_kmh >= 0 and speed_kmh <= 250));

-- ---------------------------------------------------------------------------
-- 2. Rate limiting + server timestamps (runs BEFORE the 0001 merge trigger)
--    - max 30 reports per device per rolling hour
--    - reject same device + same type within 10 m in the last 60 s (double tap / bounce)
--    - created_at is always server time (clients cannot backdate)
-- ---------------------------------------------------------------------------
create or replace function public.guard_report_insert() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  recent_count int;
begin
  new.created_at := now();

  select count(*) into recent_count
    from public.reports r
   where r.device_id = new.device_id
     and r.created_at > now() - interval '1 hour';
  if recent_count >= 30 then
    raise exception 'rate_limit_exceeded' using errcode = 'P0001', hint = 'max 30 reports per hour';
  end if;

  if exists (
    select 1 from public.reports r
     where r.device_id = new.device_id
       and r.type = new.type
       and r.created_at > now() - interval '60 seconds'
       and st_dwithin(r.geom, new.geom, 10)
  ) then
    raise exception 'duplicate_report' using errcode = 'P0001', hint = 'same spot within 60 s';
  end if;

  return new;
end $$;

create trigger reports_guard before insert on public.reports
for each row execute function public.guard_report_insert();

-- ---------------------------------------------------------------------------
-- 3. Retention + hazard aging (free-tier storage, data freshness)
-- ---------------------------------------------------------------------------
create or replace function public.purge_old_reports() returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  delete from public.reports where created_at < now() - interval '180 days';
  get diagnostics n = row_count;
  return n;
end $$;

create or replace function public.mark_stale_hazards() returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  update public.hazards
     set status = 'possibly_fixed'
   where status = 'active'
     and last_seen < now() - interval '90 days';
  get diagnostics n = row_count;
  return n;
end $$;

-- Daily at 03:15 UTC. pg_cron is available on the Supabase free tier.
create extension if not exists pg_cron;
select cron.schedule(
  'yolgoz-daily-maintenance',
  '15 3 * * *',
  $$select public.purge_old_reports(); select public.mark_stale_hazards();$$
);

-- ---------------------------------------------------------------------------
-- 4. Delete-my-data (KVKK). SECURITY DEFINER so clients need no SELECT/DELETE
--    privilege on reports. Deletes only the caller's own rows.
-- ---------------------------------------------------------------------------
create or replace function public.delete_my_reports() returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  delete from public.reports where device_id = auth.uid();
  get diagnostics n = row_count;
  return n;
end $$;

-- ---------------------------------------------------------------------------
-- 5. Bounded nearby_hazards: radius capped at 10 km, max 500 rows, nearest first
-- ---------------------------------------------------------------------------
create or replace function public.nearby_hazards(lat double precision, lng double precision, radius_m double precision default 2000)
returns table (id uuid, type text, lat double precision, lng double precision, confidence real, status text)
language sql stable set search_path = public as $$
  select h.id, h.type, st_y(h.geom::geometry), st_x(h.geom::geometry), h.confidence, h.status
    from public.hazards h
   where h.status <> 'fixed'
     and st_dwithin(h.geom, st_point(lng, lat)::geography, least(greatest(radius_m, 0), 10000))
   order by h.geom <-> st_point(lng, lat)::geography
   limit 500;
$$;

-- ---------------------------------------------------------------------------
-- 6. Explicit grants (default deny)
--    Clients: INSERT reports (RLS: own device_id), SELECT hazards, call the RPCs.
-- ---------------------------------------------------------------------------
revoke all on public.reports from anon, authenticated;
revoke all on public.hazards from anon, authenticated;
grant insert on public.reports to authenticated;
grant select on public.hazards to anon, authenticated;

revoke execute on function public.nearby_hazards(double precision, double precision, double precision) from public;
grant execute on function public.nearby_hazards(double precision, double precision, double precision) to anon, authenticated;

revoke execute on function public.delete_my_reports() from public, anon;
grant execute on function public.delete_my_reports() to authenticated;

revoke execute on function public.purge_old_reports() from public, anon, authenticated;
revoke execute on function public.mark_stale_hazards() from public, anon, authenticated;
revoke execute on function public.guard_report_insert() from public, anon, authenticated;
revoke execute on function public.merge_report_into_hazard() from public, anon, authenticated;

-- The 0001 "delete own reports" policy stays but is inert without a DELETE grant;
-- deletion goes through delete_my_reports().
