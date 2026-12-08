create extension if not exists postgis;

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  device_id uuid not null,
  type text not null check (type in ('pothole','bump')),
  source text not null check (source in ('sensor','manual')),
  magnitude real,
  speed_kmh real,
  geom geography(point, 4326) not null,
  created_at timestamptz not null default now()
);
create index reports_geom_idx on public.reports using gist (geom);
create index reports_device_idx on public.reports (device_id, created_at);

create table public.hazards (
  id uuid primary key default gen_random_uuid(),
  type text not null check (type in ('pothole','bump')),
  geom geography(point, 4326) not null,
  report_count int not null default 1,
  unique_devices int not null default 1,
  confidence real not null default 0.2,
  status text not null default 'active' check (status in ('active','possibly_fixed','fixed')),
  first_seen timestamptz not null default now(),
  last_seen timestamptz not null default now()
);
create index hazards_geom_idx on public.hazards using gist (geom);

-- Merge each new report into a hazard within 15 m (same type)
create or replace function public.merge_report_into_hazard() returns trigger
language plpgsql security definer set search_path = public as $$
declare h_id uuid; n int;
begin
  select count(distinct device_id) into n from public.reports r
   where r.type = new.type and st_dwithin(r.geom, new.geom, 15);

  select id into h_id from public.hazards h
   where h.type = new.type and h.status <> 'fixed' and st_dwithin(h.geom, new.geom, 15)
   order by st_distance(h.geom, new.geom) limit 1;

  if h_id is null then
    insert into public.hazards(type, geom, confidence) values (new.type, new.geom, 0.2);
  else
    update public.hazards set report_count = report_count + 1, unique_devices = n,
      confidence = least(1.0, 0.2 + n * 0.2), last_seen = now(), status = 'active'
    where id = h_id;
  end if;
  return new;
end $$;

create trigger reports_merge after insert on public.reports
for each row execute function public.merge_report_into_hazard();

-- Hazards near a point
create or replace function public.nearby_hazards(lat double precision, lng double precision, radius_m double precision default 2000)
returns table (id uuid, type text, lat double precision, lng double precision, confidence real, status text)
language sql stable as $$
  select id, type, st_y(geom::geometry), st_x(geom::geometry), confidence, status
  from public.hazards
  where status <> 'fixed' and st_dwithin(geom, st_point(lng, lat)::geography, radius_m);
$$;

alter table public.reports enable row level security;
alter table public.hazards enable row level security;

create policy "insert own reports" on public.reports
  for insert to authenticated with check (device_id = auth.uid());
create policy "read hazards" on public.hazards
  for select to anon, authenticated using (true);
create policy "delete own reports" on public.reports
  for delete to authenticated using (device_id = auth.uid());
