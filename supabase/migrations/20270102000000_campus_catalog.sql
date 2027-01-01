begin;

create table if not exists public.campuses (
  code text primary key check (code in ('ksajs', 'ksas')),
  name text not null,
  address text not null
);

create table if not exists public.locations (
  id text primary key check (length(id) between 1 and 80),
  campus text not null references public.campuses(code),
  name text not null check (length(btrim(name)) > 0),
  category text not null check (category in ('faculty','library','cafeteria','surau','office','lectureHall','block','college','facilities')),
  latitude double precision not null,
  longitude double precision not null,
  description text not null default '',
  aliases text not null default '',
  source text not null check (source in ('directory','osm','estimate','landmark','complex')),
  sort_order integer not null default 1000,
  active boolean not null default true,
  constraint valid_campus_coordinates check (
    (campus = 'ksajs' and latitude between 3.6765 and 3.695 and longitude between 101.5165 and 101.535)
    or
    (campus = 'ksas' and latitude between 3.710 and 3.737 and longitude between 101.512 and 101.548)
  )
);

alter table public.campuses enable row level security;
alter table public.locations enable row level security;

revoke all on public.campuses, public.locations from anon, authenticated;
grant select on public.campuses, public.locations to anon, authenticated;

drop policy if exists "Read campuses" on public.campuses;
create policy "Read campuses" on public.campuses for select to anon, authenticated using (true);

drop policy if exists "Read active locations" on public.locations;
create policy "Read active locations" on public.locations for select to anon, authenticated using (active);

create index if not exists locations_campus_sort_idx on public.locations (campus, sort_order, id);

insert into public.campuses (code, name, address) values
  ('ksajs', 'Kampus Sultan Abdul Jalil Shah', 'Tanjong Malim, Perak'),
  ('ksas', 'Kampus Sultan Azlan Shah', 'Proton City, Tanjong Malim, Perak')
on conflict (code) do nothing;

commit;
