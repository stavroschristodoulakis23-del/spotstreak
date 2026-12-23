-- Spots run only in a gym's busy hours, in the gym's own time zone. No hours set = always open.
alter table public.gyms add column spot_from time, add column spot_to time, add column spot_days int[] not null default '{1,2,3,4,5,6}',
  add constraint spot_hours check ((spot_from is null) = (spot_to is null) and (spot_from is null or spot_from < spot_to));
create function private.spots_open(p_gym uuid) returns boolean language sql stable set search_path = '' as $$
  select coalesce((select g.spot_from is null or (extract(isodow from t)::int = any (g.spot_days) and t::time >= g.spot_from and t::time < g.spot_to)
    from public.gyms g, lateral (select now() at time zone g.tz as t) x where g.id = p_gym), false) $$;
create function private.next_open(p_gym uuid) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('in_days', d, 'dow', extract(isodow from t::date + d)::int, 'at', to_char(g.spot_from, 'HH24:MI'))
  from public.gyms g, lateral (select now() at time zone g.tz as t) x, generate_series(0, 7) d
  where g.id = p_gym and g.spot_from is not null and extract(isodow from t::date + d)::int = any (g.spot_days) and (d > 0 or t::time < g.spot_from) order by d limit 1 $$;
revoke execute on function private.spots_open(uuid), private.next_open(uuid) from public, anon, authenticated;

create or replace function public.go_live(p_lat double precision, p_lng double precision) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  if p.photo_path is null then raise exception 'photo_needed'; end if;
  if not private.spots_open(p.gym_id) then raise exception 'closed_now'; end if;
  if not private.at_gym(p.gym_id, p_lat, p_lng) then raise exception 'not_at_gym'; end if;
  insert into public.live (user_id, gym_id) values (p.id, p.gym_id) on conflict (user_id) do update set last_seen = now();
  perform private.pulse(p.gym_id);
end $$;

create or replace function public.ask_spot(p_spotter uuid, p_place text, p_lat double precision, p_lng double precision) returns uuid language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me(); new_id uuid;
begin
  if p.photo_path is null then raise exception 'photo_needed'; end if;
  if not private.spots_open(p.gym_id) then raise exception 'closed_now'; end if;
  if not private.at_gym(p.gym_id, p_lat, p_lng) then raise exception 'not_at_gym'; end if;
  perform 1 from public.profiles where id in (p.id, p_spotter) order by id for update;
  perform private.expire_spots(p.id); perform private.expire_spots(p_spotter);
  if p_spotter = p.id or private.is_blocked(p.id, p_spotter)
    or not exists (select 1 from public.live where user_id = p_spotter and gym_id = p.gym_id and last_seen > now() - interval '2 hours')
    then raise exception 'not_available'; end if;
  if exists (select 1 from public.spots where status in ('asked','going') and p.id in (spotter_id, lifter_id)) then raise exception 'you_are_busy'; end if;
  if exists (select 1 from public.spots where status in ('asked','going') and p_spotter in (spotter_id, lifter_id)) then raise exception 'not_available'; end if;
  insert into public.spots (gym_id, spotter_id, lifter_id, place) values (p.gym_id, p_spotter, p.id, p_place) returning spots.id into new_id;
  perform private.pulse(p.gym_id);
  return new_id;
end $$;

create or replace function public.open_gym(p_name text, p_lat double precision, p_lng double precision) returns uuid language plpgsql security definer set search_path = '' as $$
declare g uuid;
begin
  if not private.is_owner() then raise exception 'owner_only'; end if;
  update public.gyms set lat = p_lat, lng = p_lng, open = true where lower(name) = lower(btrim(p_name)) returning id into g;
  if g is null then insert into public.gyms (name, lat, lng, open, spot_from, spot_to) values (btrim(p_name), p_lat, p_lng, true,
    case when p_name !~* '^\s*test' then time '17:00' end, case when p_name !~* '^\s*test' then time '21:30' end) returning id into g; end if;
  return g;
end $$;

create or replace function public.my_state(p_lat double precision default null, p_lng double precision default null) returns jsonb language plpgsql security definer set search_path = '' as $$
declare h jsonb; p public.profiles; here boolean; can boolean; offers uuid[]; hist jsonb; blocked uuid[]; cand uuid[]; boost jsonb; ids uuid[];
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
  return h || jsonb_build_object('gym_id', p.gym_id, 'here', here, 'owner', private.is_owner(),
    'spots_open', can, 'next_open', case when not can then private.next_open(p.gym_id) end,
    'active_now', (select count(*) from public.live l where can and l.gym_id = p.gym_id and l.last_seen > now() - interval '2 hours'),
    'offers', coalesce(to_jsonb(offers), '[]'), 'history', coalesce(hist, '[]'), 'blocked', coalesce(to_jsonb(blocked), '[]'), 'candidates', coalesce(to_jsonb(cand), '[]'),
    'boost', boost, 'last_gift', p.last_gift_to, 'first_week', p.week_start = p.first_week,
    'partners', coalesce((select jsonb_agg(w.partner_id) from public.week_partners w where w.user_id = p.id and w.week_start = p.week_start and w.partner_id is not null), '[]'),
    'left', (select greatest(0, 45 - extract(epoch from now() - s.created_at))::int from public.spots s where s.id = (h -> 'active' ->> 'id')::uuid),
    'recent', coalesce((select jsonb_object_agg(r.id, r.status) from (select s.id, s.status from public.spots s where p.id in (s.spotter_id, s.lifter_id) order by s.created_at desc limit 5) r), '{}'),
    'people', coalesce((select jsonb_object_agg(i, private.person(p.id, i)) from unnest(ids) i where private.person(p.id, i) is not null), '{}'));
end $$;
