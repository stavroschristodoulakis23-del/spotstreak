-- Everything the app needs for one screen refresh. Offers and faces only when the phone is at the gym.
create table private.owners (email text primary key);
insert into private.owners values ('owner@example.com');
create function private.is_owner() returns boolean language sql stable set search_path = '' as $$
  select exists (select 1 from auth.users u join private.owners o on o.email = lower(u.email) where u.id = auth.uid() and u.email_confirmed_at is not null) $$;
create function public.am_i_owner() returns boolean language sql stable security definer set search_path = '' as $$ select private.is_owner() $$;

-- Only the owner opens a gym, standing inside it. Same name again = move it to where the owner stands now.
create function public.open_gym(p_name text, p_lat double precision, p_lng double precision) returns uuid language plpgsql security definer set search_path = '' as $$
declare g uuid;
begin
  if not private.is_owner() then raise exception 'owner_only'; end if;
  update public.gyms set lat = p_lat, lng = p_lng, open = true where lower(name) = lower(btrim(p_name)) returning id into g;
  if g is null then insert into public.gyms (name, lat, lng, open) values (btrim(p_name), p_lat, p_lng, true) returning id into g; end if;
  return g;
end $$;

create function private.person(p_me uuid, p_id uuid) returns jsonb language sql stable set search_path = '' as $$
  select case when private.is_blocked(p_me, o.id) then jsonb_build_object('name', o.name, 'spots', 0, 'helped', 0, 'streak', 0)
    else jsonb_build_object('name', o.name, 'photo', o.photo_path, 'streak', o.streak,
      'spots', (select count(*) from public.spots s where s.status = 'done' and o.id in (s.spotter_id, s.lifter_id)),
      'helped', (select count(distinct s.lifter_id) from public.spots s where s.status = 'done' and s.spotter_id = o.id)) end
  from public.profiles o where o.id = p_id $$;

create function public.my_state(p_lat double precision default null, p_lng double precision default null) returns jsonb language plpgsql security definer set search_path = '' as $$
declare h jsonb; p public.profiles; here boolean; offers uuid[]; hist jsonb; blocked uuid[]; cand uuid[]; boost jsonb; ids uuid[];
begin
  h := public.my_home();
  p := private.me();
  here := private.at_gym(p.gym_id, p_lat, p_lng);
  if here then select array_agg(o.id) into offers from public.live_offers() o; end if;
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
    'active_now', (select count(*) from public.live l where l.gym_id = p.gym_id and l.last_seen > now() - interval '2 hours'),
    'offers', coalesce(to_jsonb(offers), '[]'), 'history', coalesce(hist, '[]'), 'blocked', coalesce(to_jsonb(blocked), '[]'), 'candidates', coalesce(to_jsonb(cand), '[]'),
    'boost', boost, 'last_gift', p.last_gift_to, 'first_week', p.week_start = p.first_week,
    'partners', coalesce((select jsonb_agg(w.partner_id) from public.week_partners w where w.user_id = p.id and w.week_start = p.week_start and w.partner_id is not null), '[]'),
    'left', (select greatest(0, 45 - extract(epoch from now() - s.created_at))::int from public.spots s where s.id = (h -> 'active' ->> 'id')::uuid),
    'recent', coalesce((select jsonb_object_agg(r.id, r.status) from (select s.id, s.status from public.spots s where p.id in (s.spotter_id, s.lifter_id) order by s.created_at desc limit 5) r), '{}'),
    'people', coalesce((select jsonb_object_agg(i, private.person(p.id, i)) from unnest(ids) i where private.person(p.id, i) is not null), '{}'));
end $$;

revoke execute on function private.is_owner(), private.person(uuid, uuid), public.am_i_owner(), public.open_gym(text, double precision, double precision), public.my_state(double precision, double precision), public.live_offers(), public.my_home() from public, anon, authenticated;
grant execute on function public.am_i_owner(), public.open_gym(text, double precision, double precision), public.my_state(double precision, double precision) to authenticated;
-- The app never needs a gym's exact position.
revoke select on public.gyms from authenticated;
grant select (id, name, open) on public.gyms to authenticated;
