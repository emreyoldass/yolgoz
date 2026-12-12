-- T-013: 5-device confirmation threshold + community voting (smart data).
-- Run after 0001_init.sql and 0002_hardening.sql.

-- ---------------------------------------------------------------------------
-- 1. Allow 'unconfirmed' status and make it the default for new hazards
-- ---------------------------------------------------------------------------
do $$
declare
  c_name text;
begin
  select conname into c_name
    from pg_constraint
   where conrelid = 'public.hazards'::regclass
     and contype = 'c'
     and pg_get_constraintdef(oid) like '%status%';
  if c_name is not null then
    execute format('alter table public.hazards drop constraint %I', c_name);
  end if;
end $$;

alter table public.hazards
  add constraint hazards_status_check
  check (status in ('unconfirmed', 'active', 'possibly_fixed', 'fixed'));

alter table public.hazards
  alter column status set default 'unconfirmed';

-- Backfill existing non-fixed hazards with fewer than 5 unique devices.
update public.hazards
   set status = 'unconfirmed',
       confidence = least(1.0, greatest(0.2, unique_devices::real / 5.0))
 where status = 'active'
   and unique_devices < 5;

-- ---------------------------------------------------------------------------
-- 2. Update merge_report_into_hazard(): passive until 5 unique devices confirm
-- ---------------------------------------------------------------------------
create or replace function public.merge_report_into_hazard() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  confirmation_threshold constant int := 5;
  cluster_radius_m constant double precision := 15;
  h_id uuid;
  n int;
  next_status text;
  next_confidence real;
begin
  select count(distinct device_id) into n
    from public.reports r
   where r.type = new.type
     and st_dwithin(r.geom, new.geom, cluster_radius_m);

  next_status := case when n >= confirmation_threshold then 'active' else 'unconfirmed' end;
  next_confidence := least(1.0, n::real / confirmation_threshold);

  select id into h_id
    from public.hazards h
   where h.type = new.type
     and h.status <> 'fixed'
     and st_dwithin(h.geom, new.geom, cluster_radius_m)
   order by st_distance(h.geom, new.geom)
   limit 1;

  if h_id is null then
    insert into public.hazards (type, geom, report_count, unique_devices, confidence, status)
    values (new.type, new.geom, 1, greatest(n, 1), next_confidence, next_status);
  else
    update public.hazards
       set report_count = report_count + 1,
           unique_devices = greatest(n, 1),
           confidence = next_confidence,
           last_seen = now(),
           status = next_status
     where id = h_id;
  end if;

  return new;
end $$;

-- ---------------------------------------------------------------------------
-- 3. Update nearby_hazards() to include unique_devices (still capped 10 km / 500)
-- ---------------------------------------------------------------------------
drop function if exists public.nearby_hazards(double precision, double precision, double precision);

create function public.nearby_hazards(
  lat double precision,
  lng double precision,
  radius_m double precision default 2000
)
returns table (
  id uuid,
  type text,
  lat double precision,
  lng double precision,
  confidence real,
  status text,
  unique_devices int
)
language sql stable set search_path = public as $$
  select
    h.id,
    h.type,
    st_y(h.geom::geometry),
    st_x(h.geom::geometry),
    h.confidence,
    h.status,
    h.unique_devices
    from public.hazards h
   where h.status <> 'fixed'
     and st_dwithin(h.geom, st_point(lng, lat)::geography, least(greatest(radius_m, 0), 10000))
   order by h.geom <-> st_point(lng, lat)::geography
   limit 500;
$$;

revoke execute on function public.nearby_hazards(double precision, double precision, double precision) from public;
grant execute on function public.nearby_hazards(double precision, double precision, double precision) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 4. Community confirmations ("still_there" / "fixed") with 1 vote per device
-- ---------------------------------------------------------------------------
create table if not exists public.hazard_votes (
  hazard_id uuid not null references public.hazards(id) on delete cascade,
  device_id uuid not null,
  verdict text not null check (verdict in ('still_there', 'fixed')),
  updated_at timestamptz not null default now(),
  primary key (hazard_id, device_id)
);

alter table public.hazard_votes enable row level security;
revoke all on public.hazard_votes from anon, authenticated;

create or replace function public.vote_hazard(
  p_hazard_id uuid,
  p_verdict text
) returns text
language plpgsql security definer set search_path = public as $$
declare
  fixed_threshold constant int := 3;
  confirmation_threshold constant int := 5;
  caller_id uuid := auth.uid();
  fixed_votes int;
  current_devices int;
  current_status text;
  resulting_status text;
begin
  if caller_id is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;

  if p_verdict not in ('still_there', 'fixed') then
    raise exception 'invalid_verdict' using errcode = '22023';
  end if;

  select h.unique_devices, h.status
    into current_devices, current_status
    from public.hazards h
   where h.id = p_hazard_id;

  if not found then
    raise exception 'hazard_not_found' using errcode = 'P0002';
  end if;

  insert into public.hazard_votes (hazard_id, device_id, verdict, updated_at)
  values (p_hazard_id, caller_id, p_verdict, now())
  on conflict (hazard_id, device_id)
  do update set verdict = excluded.verdict, updated_at = now();

  if p_verdict = 'still_there' then
    resulting_status := case
      when current_status = 'possibly_fixed' then
        case when current_devices >= confirmation_threshold then 'active' else 'unconfirmed' end
      else current_status
    end;
    update public.hazards
       set last_seen = now(),
           status = resulting_status
     where id = p_hazard_id;
  else
    select count(*) into fixed_votes
      from public.hazard_votes
     where hazard_id = p_hazard_id
       and verdict = 'fixed';

    if fixed_votes >= fixed_threshold then
      resulting_status := 'fixed';
      update public.hazards
         set status = 'fixed'
       where id = p_hazard_id;
    else
      resulting_status := current_status;
    end if;
  end if;

  return resulting_status;
end $$;

revoke execute on function public.vote_hazard(uuid, text) from public, anon;
grant execute on function public.vote_hazard(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Keep KVKK delete_my_reports() thorough: also remove caller's votes
-- ---------------------------------------------------------------------------
create or replace function public.delete_my_reports() returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  delete from public.hazard_votes where device_id = auth.uid();
  delete from public.reports where device_id = auth.uid();
  get diagnostics n = row_count;
  return n;
end $$;
