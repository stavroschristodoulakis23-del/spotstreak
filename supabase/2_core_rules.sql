create function private.monday(p_gym uuid) returns date language sql stable set search_path = '' as $$
  select date_trunc('week', now() at time zone g.tz)::date from public.gyms g where g.id = p_gym $$;

create function private.pulse(p_gym uuid) returns void language sql set search_path = '' as $$
  insert into public.gym_pulse values (p_gym, 1) on conflict (gym_id) do update set n = public.gym_pulse.n + 1 $$;

create function private.is_blocked(a uuid, b uuid) returns boolean language sql stable set search_path = '' as $$
  select exists (select 1 from public.blocks where (blocker_id = a and blocked_id = b) or (blocker_id = b and blocked_id = a)) $$;

-- Spots counted this week, 0 to 2. The first spot of a new member's first week is on us.
create function private.week_count(p_user uuid) returns int language sql stable set search_path = '' as $$
  select least(2, (select count(*) from public.week_partners w where w.user_id = p.id and w.week_start = p.week_start)::int
    + (p.week_start = p.first_week)::int) from public.profiles p where p.id = p_user $$;

-- Moves a profile to the current week. Every missed week costs 5% and the streak.
create function private.roll_week(p_user uuid) returns void language plpgsql set search_path = '' as $$
declare p public.profiles; cur date; missed int;
begin
  select * into p from public.profiles where id = p_user for update;
  cur := private.monday(p.gym_id);
  if p.id is null or p.week_start >= cur then return; end if;
  missed := (cur - p.week_start) / 7 - (private.week_count(p_user) >= 2)::int;
  update public.profiles set week_start = cur,
    streak = case when missed > 0 then 0 else streak end,
    discount = greatest(0, discount - 5 * least(missed, 4)) where id = p_user;
end $$;

create function private.expire_spots(p_user uuid) returns void language sql set search_path = '' as $$
  update public.spots set status = 'expired' where p_user in (spotter_id, lifter_id)
    and ((status = 'asked' and created_at < now() - interval '45 seconds') or (status = 'going' and accepted_at < now() - interval '2 hours')) $$;

create function private.at_gym(p_gym uuid, p_lat double precision, p_lng double precision) returns boolean language sql stable set search_path = '' as $$
  select coalesce((select 2 * 6371000 * asin(least(1, sqrt(power(sin(radians(p_lat - g.lat) / 2), 2)
    + cos(radians(g.lat)) * cos(radians(p_lat)) * power(sin(radians(p_lng - g.lng) / 2), 2)))) <= g.radius_m from public.gyms g where g.id = p_gym), false) $$;

create function private.me() returns public.profiles language plpgsql stable set search_path = '' as $$
declare p public.profiles;
begin
  select * into p from public.profiles where id = auth.uid();
  if p.id is null then raise exception 'no_profile'; end if;
  return p;
end $$;

create function private.counts(p_user uuid, p_partner uuid) returns void language plpgsql set search_path = '' as $$
begin
  if private.week_count(p_user) >= 2 then return; end if;
  insert into public.week_partners (user_id, week_start, partner_id)
    select id, week_start, p_partner from public.profiles where id = p_user on conflict do nothing;
  if found and private.week_count(p_user) >= 2 then
    update public.profiles set streak = streak + 1, discount = least(20, discount + 5), gift = true where id = p_user;
  end if;
end $$;

create function public.create_profile(p_name text, p_gym uuid, p_adult boolean) returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if p_adult is not true then raise exception 'adults_only'; end if;
  if not exists (select 1 from public.gyms where id = p_gym and open) then raise exception 'gym_not_open'; end if;
  insert into public.profiles (id, name, gym_id, adult_confirmed_at, week_start, first_week)
    values (auth.uid(), btrim(p_name), p_gym, now(), private.monday(p_gym), private.monday(p_gym));
end $$;

create function public.set_photo(p_path text) returns void language plpgsql security definer set search_path = '' as $$
begin
  if split_part(p_path, '/', 1) <> auth.uid()::text or not exists (select 1 from storage.objects where bucket_id = 'faces' and name = p_path)
    then raise exception 'photo_not_found'; end if;
  update public.profiles set photo_path = p_path where id = auth.uid();
end $$;

create function public.set_name(p_name text) returns void language sql security definer set search_path = '' as $$
  update public.profiles set name = btrim(p_name) where id = auth.uid() $$;

create function public.go_live(p_lat double precision, p_lng double precision) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  if p.photo_path is null then raise exception 'photo_needed'; end if;
  if not private.at_gym(p.gym_id, p_lat, p_lng) then raise exception 'not_at_gym'; end if;
  insert into public.live (user_id, gym_id) values (p.id, p.gym_id) on conflict (user_id) do update set last_seen = now();
  perform private.pulse(p.gym_id);
end $$;

create function public.still_here(p_lat double precision, p_lng double precision) returns boolean language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  if private.at_gym(p.gym_id, p_lat, p_lng) then
    update public.live set last_seen = now() where user_id = p.id; return found;
  end if;
  delete from public.live where user_id = p.id;
  if found then perform private.pulse(p.gym_id); end if;
  return false;
end $$;

create function public.go_off() returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  delete from public.live where user_id = p.id;
  if found then perform private.pulse(p.gym_id); end if;
end $$;

create function public.my_home() returns jsonb language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  perform private.roll_week(p.id); perform private.expire_spots(p.id);
  select * into p from public.profiles where id = p.id;
  return jsonb_build_object('name', p.name, 'photo', p.photo_path, 'gym', (select name from public.gyms where id = p.gym_id),
    'week', least(2, private.week_count(p.id)), 'streak', p.streak, 'discount', p.discount, 'held', p.held, 'gift', p.gift,
    'live', exists (select 1 from public.live where user_id = p.id and last_seen > now() - interval '2 hours'),
    'spots', (select count(*) from public.spots where status = 'done' and p.id in (spotter_id, lifter_id)),
    'helped', (select count(distinct lifter_id) from public.spots where status = 'done' and spotter_id = p.id),
    'active', (select jsonb_build_object('id', s.id, 'role', case when s.spotter_id = p.id then 'spotter' else 'lifter' end, 'place', s.place, 'status', s.status,
        'i_confirmed', case when s.spotter_id = p.id then s.spotter_ok else s.lifter_ok end, 'other', o.id, 'name', o.name, 'photo', o.photo_path)
      from public.spots s join public.profiles o on o.id = case when s.spotter_id = p.id then s.lifter_id else s.spotter_id end
      where s.status in ('asked','going') and p.id in (s.spotter_id, s.lifter_id) order by s.created_at desc limit 1));
end $$;

-- Crew first, then whoever has waited longest.
create function public.live_offers() returns table (id uuid, name text, photo text, spots bigint, together bigint, counted boolean) language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  return query select * from (
    select o.id, o.name, o.photo_path,
      (select count(*) from public.spots s where s.status = 'done' and o.id in (s.spotter_id, s.lifter_id)) as spots,
      (select count(*) from public.spots s where s.status = 'done' and ((s.spotter_id = o.id and s.lifter_id = p.id) or (s.spotter_id = p.id and s.lifter_id = o.id))) as together,
      exists (select 1 from public.week_partners w where w.user_id = p.id and w.partner_id = o.id and w.week_start = private.monday(p.gym_id)) as counted
    from public.live l join public.profiles o on o.id = l.user_id
    where l.gym_id = p.gym_id and o.id <> p.id and l.last_seen > now() - interval '2 hours' and not private.is_blocked(p.id, o.id)
      and not exists (select 1 from public.spots s where o.id in (s.spotter_id, s.lifter_id)
        and ((s.status = 'asked' and s.created_at > now() - interval '45 seconds') or (s.status = 'going' and s.accepted_at > now() - interval '2 hours')))
  ) q order by (q.together > 1) desc, (select l.since from public.live l where l.user_id = q.id) limit 60;
end $$;

create function public.ask_spot(p_spotter uuid, p_place text, p_lat double precision, p_lng double precision) returns uuid language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me(); new_id uuid;
begin
  if p.photo_path is null then raise exception 'photo_needed'; end if;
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

create function public.answer_spot(p_spot uuid, p_yes boolean) returns text language plpgsql security definer set search_path = '' as $$
declare s public.spots;
begin
  perform private.expire_spots(auth.uid());
  select * into s from public.spots where id = p_spot and spotter_id = auth.uid() for update;
  if s.id is null then raise exception 'not_found'; end if;
  if s.status <> 'asked' then return s.status; end if;
  update public.spots set status = case when p_yes then 'going' else 'declined' end, accepted_at = case when p_yes then now() end where id = p_spot returning status into s.status;
  perform private.pulse(s.gym_id);
  return s.status;
end $$;

create function public.cancel_spot(p_spot uuid) returns void language plpgsql security definer set search_path = '' as $$
declare g uuid;
begin
  update public.spots set status = 'cancelled' where id = p_spot and auth.uid() in (spotter_id, lifter_id) and status in ('asked','going') returning gym_id into g;
  if g is not null then perform private.pulse(g); end if;
end $$;

-- A spot only counts when both people confirm it.
create function public.confirm_spot(p_spot uuid) returns text language plpgsql security definer set search_path = '' as $$
declare s public.spots; me uuid := auth.uid();
begin
  select * into s from public.spots where id = p_spot and me in (spotter_id, lifter_id) for update;
  if s.id is null then raise exception 'not_found'; end if;
  if s.status <> 'going' then return s.status; end if;
  update public.spots set spotter_ok = spotter_ok or spotter_id = me, lifter_ok = lifter_ok or lifter_id = me where id = p_spot returning * into s;
  if not (s.spotter_ok and s.lifter_ok) then return 'waiting'; end if;
  update public.spots set status = 'done', done_at = now() where id = p_spot;
  perform 1 from public.profiles where id in (s.spotter_id, s.lifter_id) order by id for update;
  perform private.roll_week(s.spotter_id); perform private.roll_week(s.lifter_id);
  perform private.counts(s.spotter_id, s.lifter_id); perform private.counts(s.lifter_id, s.spotter_id);
  perform private.pulse(s.gym_id);
  return 'done';
end $$;

-- People I can give +5% to: those who spotted me, or if nobody has, those I spotted.
create function private.boost_candidates(p_user uuid) returns setof uuid language sql stable set search_path = '' as $$
  with a as (select distinct spotter_id u from public.spots where status = 'done' and lifter_id = p_user and spotter_id is not null and not private.is_blocked(p_user, spotter_id)),
  b as (select distinct lifter_id u from public.spots where status = 'done' and spotter_id = p_user and lifter_id is not null and not private.is_blocked(p_user, lifter_id)),
  c as (select u from a union all select u from b where not exists (select 1 from a))
  select u from c where u is distinct from (select last_gift_to from public.profiles where id = p_user) or (select count(*) from c) = 1 $$;

create function public.give_boost(p_to uuid) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles;
begin
  perform private.me(); perform 1 from public.profiles where id in (auth.uid(), p_to) order by id for update;
  select * into p from public.profiles where id = auth.uid();
  if not p.gift then raise exception 'nothing_to_give'; end if;
  if p_to not in (select private.boost_candidates(p.id)) then raise exception 'not_allowed'; end if;
  perform private.roll_week(p_to);
  update public.profiles set held = case when discount >= 20 then 5 else held end, discount = least(20, discount + 5) where id = p_to;
  update public.profiles set gift = false, last_gift_to = p_to where id = p.id;
  insert into public.boosts (from_id, to_id) values (p.id, p_to);
end $$;

create function public.block_user(p_user uuid) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  insert into public.blocks values (p.id, p_user) on conflict do nothing;
  update public.spots set status = 'cancelled' where status in ('asked','going') and ((spotter_id = p.id and lifter_id = p_user) or (spotter_id = p_user and lifter_id = p.id));
  perform private.pulse(p.gym_id);
end $$;
create function public.unblock_user(p_user uuid) returns void language sql security definer set search_path = '' as $$
  delete from public.blocks where blocker_id = auth.uid() and blocked_id = p_user $$;
create function public.report_user(p_user uuid, p_reason text, p_spot uuid default null) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.me();
  if (select count(*) from public.reports where reporter_id = auth.uid() and created_at > now() - interval '1 day') >= 10 then raise exception 'too_many'; end if;
  insert into public.reports (reporter_id, reported_id, spot_id, reason)
    values (auth.uid(), p_user, (select id from public.spots where id = p_spot and auth.uid() in (spotter_id, lifter_id)), p_reason);
  perform public.block_user(p_user);
end $$;
create function public.delete_account() returns void language sql security definer set search_path = '' as $$
  delete from auth.users where id = auth.uid() $$;

-- Faces: private bucket. You see a face only if you share a gym and the person is live, or you have a spot together.
create function private.can_see_face(p_owner text) returns boolean language sql stable security definer set search_path = '' as $$
  select p_owner = auth.uid()::text or exists (
    select 1 from public.profiles o join public.profiles m on m.id = auth.uid() where o.id::text = p_owner and not private.is_blocked(m.id, o.id)
      and ((o.gym_id = m.gym_id and exists (select 1 from public.live l where l.user_id = o.id and l.last_seen > now() - interval '2 hours'))
        or exists (select 1 from public.spots s where s.status in ('asked','going','done') and ((s.spotter_id = o.id and s.lifter_id = m.id) or (s.spotter_id = m.id and s.lifter_id = o.id))))) $$;
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values ('faces', 'faces', false, 1048576, array['image/jpeg','image/webp']);
create policy "see faces" on storage.objects for select to authenticated using (bucket_id = 'faces' and private.can_see_face((storage.foldername(name))[1]));
create policy "add own face" on storage.objects for insert to authenticated with check (bucket_id = 'faces' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "remove own face" on storage.objects for delete to authenticated using (bucket_id = 'faces' and (storage.foldername(name))[1] = (select auth.uid())::text);

revoke execute on all functions in schema public from public, anon, authenticated;
revoke execute on all functions in schema private from public, anon, authenticated;
grant execute on function private.can_see_face(text) to authenticated;
grant execute on function public.create_profile(text, uuid, boolean), public.set_photo(text), public.set_name(text), public.go_live(double precision, double precision),
  public.still_here(double precision, double precision), public.go_off(), public.my_home(), public.live_offers(), public.ask_spot(uuid, text, double precision, double precision),
  public.answer_spot(uuid, boolean), public.cancel_spot(uuid), public.confirm_spot(uuid), public.give_boost(uuid), public.block_user(uuid), public.unblock_user(uuid),
  public.report_user(uuid, text, uuid), public.delete_account() to authenticated;