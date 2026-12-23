create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;
alter default privileges in schema public revoke execute on functions from public, anon, authenticated;
alter default privileges in schema private revoke execute on functions from public;

create table public.gyms (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 2 and 60),
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180),
  radius_m int not null default 150 check (radius_m between 50 and 1000),
  tz text not null default 'Europe/Athens',
  open boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 14),
  gym_id uuid not null references public.gyms,
  photo_path text,
  adult_confirmed_at timestamptz not null,
  week_start date not null,
  first_week date not null,
  streak int not null default 0 check (streak >= 0),
  discount int not null default 0 check (discount in (0,5,10,15,20)),
  held int not null default 0 check (held in (0,5)),
  gift boolean not null default false,
  last_gift_to uuid references auth.users on delete set null,
  created_at timestamptz not null default now()
);
create index on public.profiles (gym_id);
create index on public.profiles (last_gift_to);
create table public.live (
  user_id uuid primary key references public.profiles on delete cascade,
  gym_id uuid not null references public.gyms,
  since timestamptz not null default now(),
  last_seen timestamptz not null default now()
);
create index on public.live (gym_id, last_seen);
create table public.spots (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms,
  spotter_id uuid references public.profiles on delete set null,
  lifter_id uuid references public.profiles on delete set null,
  place text not null check (place in ('Bench press','Squat rack','Smith machine','Dumbbells','Cables','Somewhere else')),
  status text not null default 'asked' check (status in ('asked','going','done','declined','cancelled','expired')),
  spotter_ok boolean not null default false,
  lifter_ok boolean not null default false,
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  done_at timestamptz,
  check (spotter_id is distinct from lifter_id or spotter_id is null)
);
create unique index one_active_as_spotter on public.spots (spotter_id) where status in ('asked','going');
create unique index one_active_as_lifter on public.spots (lifter_id) where status in ('asked','going');
create index on public.spots (spotter_id, status);
create index on public.spots (lifter_id, status);
create index on public.spots (gym_id);
create table public.week_partners (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles on delete cascade,
  week_start date not null,
  partner_id uuid references public.profiles on delete set null,
  unique (user_id, week_start, partner_id)
);
create index on public.week_partners (partner_id);
create table public.boosts (
  id bigint generated always as identity primary key,
  from_id uuid references public.profiles on delete set null,
  to_id uuid references public.profiles on delete set null,
  created_at timestamptz not null default now()
);
create index on public.boosts (from_id);
create index on public.boosts (to_id);
create table public.blocks (
  blocker_id uuid not null references public.profiles on delete cascade,
  blocked_id uuid not null references public.profiles on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);
create index on public.blocks (blocked_id);
create table public.reports (
  id bigint generated always as identity primary key,
  reporter_id uuid references public.profiles on delete set null,
  reported_id uuid references public.profiles on delete set null,
  spot_id uuid references public.spots on delete set null,
  reason text not null check (reason in ('uncomfortable','unsafe','no_show','fake_photo')),
  created_at timestamptz not null default now()
);
create index on public.reports (reporter_id);
create index on public.reports (reported_id);
create index on public.reports (spot_id);
-- A counter per gym. Phones listen to it and reload the list; it reveals nobody.
create table public.gym_pulse (gym_id uuid primary key references public.gyms on delete cascade, n bigint not null default 0);

alter table public.gyms enable row level security;
alter table public.profiles enable row level security;
alter table public.live enable row level security;
alter table public.spots enable row level security;
alter table public.week_partners enable row level security;
alter table public.boosts enable row level security;
alter table public.blocks enable row level security;
alter table public.reports enable row level security;
alter table public.gym_pulse enable row level security;

-- Nobody writes tables directly. Every change goes through the functions.
revoke all on all tables in schema public from anon, authenticated;
grant select on public.gyms, public.profiles, public.spots, public.blocks, public.gym_pulse to authenticated;
create policy "open gyms" on public.gyms for select to authenticated using (open);
create policy "own profile" on public.profiles for select to authenticated using (id = (select auth.uid()));
create policy "own spots" on public.spots for select to authenticated using ((select auth.uid()) in (spotter_id, lifter_id));
create policy "own blocks" on public.blocks for select to authenticated using (blocker_id = (select auth.uid()));
create policy "own gym pulse" on public.gym_pulse for select to authenticated using (gym_id = (select p.gym_id from public.profiles p where p.id = (select auth.uid())));
alter publication supabase_realtime add table public.spots, public.gym_pulse;