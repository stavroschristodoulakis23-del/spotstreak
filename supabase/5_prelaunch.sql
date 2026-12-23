-- Before a gym opens: people join, invite others and check in; the owner picks the opening day.
-- opens_at: null = still collecting people, future = announced day, past = open.
alter table public.gyms add column opens_at timestamptz;
update public.gyms set opens_at = now() where open;
alter table public.profiles add column slot text check (slot in ('morning','midday','early','late')),
  add column invite_code text not null unique default substr(replace(gen_random_uuid()::text, '-', ''), 1, 8),
  add column invited_by uuid references public.profiles on delete set null;
create index on public.profiles (invited_by);
-- One check-in a day: which hour people really train, and proof that they are members.
create table public.checkins (user_id uuid not null references public.profiles on delete cascade, day date not null, gym_id uuid not null references public.gyms, hour int not null, primary key (user_id, day));
create index on public.checkins (gym_id);
alter table public.checkins enable row level security;
revoke all on public.checkins from anon, authenticated;

create function private.phase(p_gym uuid) returns text language sql stable set search_path = '' as $$
  select case when opens_at is null then 'wait' when opens_at > now() then 'date' else 'open' end from public.gyms where id = p_gym $$;
create function private.opens(p_gym uuid) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('in_days', o::date - t::date, 'dow', extract(isodow from o)::int, 'at', to_char(o, 'HH24:MI'), 'date', to_char(o, 'FMDD Mon'))
  from public.gyms g, lateral (select g.opens_at at time zone g.tz as o, now() at time zone g.tz as t) x where g.id = p_gym and g.opens_at > now() $$;

create or replace function private.spots_open(p_gym uuid) returns boolean language sql stable set search_path = '' as $$
  select coalesce((select g.opens_at <= now() and (g.spot_from is null or (extract(isodow from t)::int = any (g.spot_days) and t::time >= g.spot_from and t::time < g.spot_to))
    from public.gyms g, lateral (select now() at time zone g.tz as t) x where g.id = p_gym), false) $$;

-- The free first spot belongs to the first week a member can really use, not to the week they joined the waiting list.
create or replace function private.roll_week(p_user uuid) returns void language plpgsql set search_path = '' as $$
declare p public.profiles; g public.gyms; cur date; missed int;
begin
  select * into p from public.profiles where id = p_user for update;
  if p.id is null then return; end if;
  select * into g from public.gyms where id = p.gym_id;
  cur := private.monday(p.gym_id);
  if g.opens_at is null or g.opens_at > now() or p.week_start < date_trunc('week', g.opens_at at time zone g.tz)::date then
    update public.profiles set week_start = cur, first_week = cur where id = p_user and (week_start, first_week) is distinct from (cur, cur);
    return;
  end if;
  if p.week_start >= cur then return; end if;
  missed := (cur - p.week_start) / 7 - (private.week_count(p_user) >= 2)::int;
  update public.profiles set week_start = cur,
    streak = case when missed > 0 then 0 else streak end,
    discount = greatest(0, discount - 5 * least(missed, 4)) where id = p_user;
end $$;

drop function public.create_profile(text, uuid, boolean);
create function public.create_profile(p_name text, p_gym uuid, p_adult boolean, p_slot text default null, p_code text default null) returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if p_adult is not true then raise exception 'adults_only'; end if;
  if not exists (select 1 from public.gyms where id = p_gym and open) then raise exception 'gym_not_open'; end if;
  insert into public.profiles (id, name, gym_id, adult_confirmed_at, week_start, first_week, slot, invited_by)
    values (auth.uid(), btrim(p_name), p_gym, now(), private.monday(p_gym), private.monday(p_gym), p_slot,
      (select i.id from public.profiles i where i.invite_code = p_code and i.gym_id = p_gym and i.id <> auth.uid()));
  perform private.pulse(p_gym);
end $$;
create function public.set_slot(p_slot text) returns void language sql security definer set search_path = '' as $$
  update public.profiles set slot = p_slot where id = auth.uid() $$;
create function public.check_in(p_lat double precision, p_lng double precision) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  if not private.at_gym(p.gym_id, p_lat, p_lng) then raise exception 'not_at_gym'; end if;
  insert into public.checkins select p.id, t::date, g.id, extract(hour from t)::int from public.gyms g, lateral (select now() at time zone g.tz as t) x where g.id = p.gym_id on conflict do nothing;
end $$;

-- The gyms a new member can pick, and who invited them.
create function public.gym_list(p_code text default null) returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('gyms', coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'phase', private.phase(g.id), 'opens', private.opens(g.id),
      'members', (select count(*) from public.profiles m where m.gym_id = g.id)) order by g.name) from public.gyms g where g.open), '[]'),
    'invite', (select jsonb_build_object('name', i.name, 'gym', i.gym_id) from public.profiles i where i.invite_code = p_code)) $$;

create function public.owner_gyms() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.is_owner() then raise exception 'owner_only'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'phase', private.phase(g.id), 'opens', private.opens(g.id), 'from', to_char(g.spot_from, 'HH24:MI'),
    'members', (select count(*) from public.profiles m where m.gym_id = g.id), 'photos', (select count(*) from public.profiles m where m.gym_id = g.id and m.photo_path is not null),
    'seen', (select count(distinct c.user_id) from public.checkins c where c.gym_id = g.id),
    'slots', (select coalesce(jsonb_object_agg(s.slot, s.n), '{}') from (select m.slot, count(*) n from public.profiles m where m.gym_id = g.id and m.slot is not null group by 1) s),
    'busiest', (select c.hour from public.checkins c where c.gym_id = g.id group by 1 order by count(*) desc, 1 limit 1)) order by g.created_at) from public.gyms g), '[]');
end $$;
-- p_mode: date (p_local is the gym's own clock), open (now), wait (back to collecting).
create function public.set_opening(p_gym uuid, p_mode text, p_local timestamp default null) returns void language plpgsql security definer set search_path = '' as $$
declare v_at timestamptz;
begin
  if not private.is_owner() then raise exception 'owner_only'; end if;
  if p_mode not in ('date', 'open', 'wait') then raise exception 'bad_mode'; end if;
  if p_mode = 'open' then v_at := now(); end if;
  if p_mode = 'date' then
    select p_local at time zone g.tz into v_at from public.gyms g where g.id = p_gym;
    if v_at is null or v_at <= now() then raise exception 'date_passed'; end if;
  end if;
  update public.gyms set opens_at = v_at where id = p_gym;
  if p_mode <> 'open' then delete from public.live where gym_id = p_gym; end if;
  perform private.pulse(p_gym);
end $$;

create or replace function public.my_state(p_lat double precision default null, p_lng double precision default null) returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_gym public.gyms; h jsonb; p public.profiles; here boolean; can boolean; offers uuid[]; hist jsonb; blocked uuid[]; cand uuid[]; boost jsonb; ids uuid[];
begin
  p := private.me();
  can := private.spots_open(p.gym_id);
  -- Closing time switches everyone off. A spot that already started can still be finished.
  if not can then delete from public.live where user_id = p.id; end if;
  h := public.my_home();
  p := private.me();
  here := private.at_gym(p.gym_id, p_lat, p_lng);
  if here and can then select array_agg(o.id) into offers from public.live_offers() o; end if;
  select jsonb_agg(jsonb_build_object('id', q.o, 'out', q.out, 'place', q.place, 'days', q.days) order by q.done_at desc) into hist from (
    select case when s.spotter_id = p.id then s.lifter_id else s.spotter_id end o, (s.spotter_id is not distinct from p.id)::int out, s.place, s.done_at,
      (now() at time zone g.tz)::date - (s.done_at at time zone g.tz)::date days
    from public.spots s join public.gyms g on g.id = s.gym_id where s.status = 'done' and p.id in (s.spotter_id, s.lifter_id) order by s.done_at desc limit 300) q where q.o is not null;
  select array_agg(b.blocked_id order by b.created_at desc) into blocked from public.blocks b where b.blocker_id = p.id;
  select array_agg(c) into cand from private.boost_candidates(p.id) c;
  select jsonb_build_object('id', b.id, 'from', b.from_id) into boost from public.boosts b where b.to_id = p.id and b.from_id is not null order by b.id desc limit 1;
  select array_agg(distinct x) into ids from (
    select unnest(offers) x union select unnest(blocked) union select unnest(cand) union select (e ->> 'id')::uuid from jsonb_array_elements(hist) e
    union select (h -> 'active' ->> 'other')::uuid union select (boost ->> 'from')::uuid union select p.last_gift_to) t where x is not null;
  select * into v_gym from public.gyms where id = p.gym_id;
  return h || jsonb_build_object('phase', private.phase(p.gym_id), 'opens', private.opens(p.gym_id), 'members', (select count(*) from public.profiles m where m.gym_id = p.gym_id),
    'slot', p.slot, 'code', p.invite_code, 'invited', (select count(*) from public.profiles m where m.invited_by = p.id),
    'checked', exists (select 1 from public.checkins c where c.user_id = p.id and c.day = (now() at time zone v_gym.tz)::date), 'founder', p.created_at < coalesce(v_gym.opens_at, 'infinity'),
    'gym_id', p.gym_id, 'here', here, 'owner', private.is_owner(),
    'spots_open', can, 'next_open', case when not can then private.next_open(p.gym_id) end,
    'active_now', (select count(*) from public.live l where can and l.gym_id = p.gym_id and l.last_seen > now() - interval '2 hours'),
    'offers', coalesce(to_jsonb(offers), '[]'), 'history', coalesce(hist, '[]'), 'blocked', coalesce(to_jsonb(blocked), '[]'), 'candidates', coalesce(to_jsonb(cand), '[]'),
    'boost', boost, 'last_gift', p.last_gift_to, 'first_week', p.week_start = p.first_week,
    'partners', coalesce((select jsonb_agg(w.partner_id) from public.week_partners w where w.user_id = p.id and w.week_start = p.week_start and w.partner_id is not null), '[]'),
    'left', (select greatest(0, 45 - extract(epoch from now() - s.created_at))::int from public.spots s where s.id = (h -> 'active' ->> 'id')::uuid),
    'recent', coalesce((select jsonb_object_agg(r.id, r.status) from (select s.id, s.status from public.spots s where p.id in (s.spotter_id, s.lifter_id) order by s.created_at desc limit 5) r), '{}'),
    'people', coalesce((select jsonb_object_agg(i, private.person(p.id, i)) from unnest(ids) i where private.person(p.id, i) is not null), '{}'));
end $$;

revoke execute on function private.phase(uuid), private.opens(uuid), public.create_profile(text, uuid, boolean, text, text), public.set_slot(text), public.check_in(double precision, double precision),
  public.gym_list(text), public.owner_gyms(), public.set_opening(uuid, text, timestamp) from public, anon, authenticated;
grant execute on function public.create_profile(text, uuid, boolean, text, text), public.set_slot(text), public.check_in(double precision, double precision), public.gym_list(text), public.owner_gyms(), public.set_opening(uuid, text, timestamp) to authenticated;
