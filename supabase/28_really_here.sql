-- Live means really there. A place is good for 35 minutes. After 30 the phone asks "Still training?", and whoever doesn't answer, or doesn't answer a request, is switched off.
alter table public.live add column asked_at timestamptz;
alter table private.meets add column thanked_at timestamptz;

-- Seeing faces needs a place confirmed in the last 10 minutes. The open app does it by itself.
create or replace function private.is_live(p_user uuid) returns boolean language sql stable set search_path = '' as $$
  select exists (select 1 from public.live l where l.user_id = p_user and l.last_seen > now() - interval '10 minutes') $$;

create function private.live_check() returns void language plpgsql security definer set search_path = '' as $$
declare g uuid; l public.live;
begin
  -- Requests nobody answered, for when both phones are dark.
  perform private.expire_spots(s.spotter_id) from public.spots s where s.status = 'asked' and s.created_at < now() - interval '90 seconds';
  for l in select * from public.live x where x.last_seen between now() - interval '35 minutes' and now() - interval '30 minutes' and (x.asked_at is null or x.asked_at < x.last_seen)
      and exists (select 1 from private.push_subs u where u.user_id = x.user_id)
      and not exists (select 1 from public.spots s where s.status in ('asked', 'going') and x.user_id in (s.spotter_id, s.lifter_id)) for update skip locked loop
    update public.live set asked_at = now() where user_id = l.user_id;
    perform private.notify(l.user_id, 'Still training?', 'Tap to stay live.', 'live', 300);
  end loop;
  for g in with d as (delete from public.live x where x.last_seen < now() - interval '35 minutes'
      or x.last_seen < now() - interval '30 minutes' and not exists (select 1 from private.push_subs u where u.user_id = x.user_id) returning x.gym_id) select distinct gym_id from d loop
    perform private.pulse(g);
  end loop;
end $$;

-- A request that nobody answered switches the spotter off, unless their phone said "here" after it was sent.
create or replace function private.expire_spots(p_user uuid) returns void language plpgsql set search_path = '' as $$
declare s public.spots;
begin
  for s in update public.spots set status = 'expired' where p_user in (spotter_id, lifter_id) and status = 'asked' and created_at < now() - interval '90 seconds' returning * loop
    delete from public.live where user_id = s.spotter_id and last_seen < s.created_at;
    if found then
      perform private.notify(s.spotter_id, 'You’re not live any more', 'Someone asked for you. Open SpotStreak to go live again.', 'live', 1800);
      perform private.pulse(s.gym_id);
    end if;
  end loop;
  update public.spots set status = 'expired' where p_user in (spotter_id, lifter_id) and status = 'going' and met_at is null and accepted_at < now() - interval '30 minutes';
end $$;

-- "Let's go" checks the place again. "After this set" says yes and asks for two minutes at once.
drop function public.answer_spot(uuid, boolean);
create function public.answer_spot(p_spot uuid, p_yes boolean, p_lat double precision default null, p_lng double precision default null, p_later boolean default false) returns text language plpgsql security definer set search_path = '' as $$
declare s public.spots;
begin
  perform private.expire_spots(auth.uid());
  select * into s from public.spots where id = p_spot and spotter_id = auth.uid() for update;
  if s.id is null then raise exception 'not_found'; end if;
  if s.status <> 'asked' then return s.status; end if;
  if p_yes and not private.at_gym(s.gym_id, p_lat, p_lng) then
    update public.spots set status = 'declined' where id = p_spot;
    delete from public.live where user_id = s.spotter_id;
    perform private.pulse(s.gym_id);
    return 'away';
  end if;
  if p_yes then
    perform private.new_number(p_spot);
    if p_later then update private.meets set late_until = now() + interval '2 minutes' where spot_id = p_spot; end if;
    update public.live set last_seen = now() where user_id = s.spotter_id;
  end if;
  update public.spots set status = case when p_yes then 'going' else 'declined' end, accepted_at = case when p_yes then now() end where id = p_spot returning status into s.status;
  perform private.pulse(s.gym_id);
  return s.status;
end $$;

-- One tap at the end. No words to write.
create function public.say_thanks(p_spot uuid) returns void language plpgsql security definer set search_path = '' as $$
declare s public.spots; n text;
begin
  perform private.me();
  select * into s from public.spots where id = p_spot and lifter_id = auth.uid() and status = 'done' and done_at > now() - interval '12 hours';
  if s.id is null or s.spotter_id is null or private.is_blocked(s.lifter_id, s.spotter_id) then return; end if;
  update private.meets set thanked_at = now() where spot_id = p_spot and thanked_at is null;
  if not found then return; end if;
  select name into n from public.profiles where id = s.lifter_id;
  perform private.notify(s.spotter_id, n || ' says thanks', 'You had their back.', 'thanks', 3600);
  perform private.pulse(s.gym_id);
end $$;

do $do$
declare f text; b text; n text;
begin
  foreach n in array array['public.live_offers()', 'private.can_see_face(text)', 'public.my_state(double precision,double precision)', 'public.my_home()', 'public.owner_overview()', 'public.owner_gyms()', 'public.ask_spot(uuid,text,double precision,double precision,text)'] loop
    f := pg_get_functiondef(n::regprocedure);
    b := replace(f, 'last_seen > now() - interval ''2 hours''', 'last_seen > now() - interval ''35 minutes''');
    if b = f then raise exception 'live %', n; end if; execute b;
  end loop;

  -- The open app confirms the place by itself; seen somewhere else, it switches off.
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '  h := public.my_home();', '  if private.at_gym(p.gym_id, p_lat, p_lng) then update public.live set last_seen = now() where user_id = p.id and last_seen < now() - interval ''1 minute'';
  elsif p_lat is not null then delete from public.live where user_id = p.id; if found then perform private.pulse(p.gym_id); end if; end if;
  h := public.my_home();');
  if b = f then raise exception 'state here'; end if; f := b;
  -- "owed": they scanned a member's code, so that spot is waiting for their photo.
  b := replace(f, '''gave'', true,', '''gave'', true, ''really'', true, ''owed'', p.photo_path is null and exists (select 1 from private.spot_codes c where c.user_id = p.id and c.done_at is null and c.taken_at > now() - interval ''24 hours''),
    ''thanks'', (select jsonb_build_object(''id'', extract(epoch from m.thanked_at)::bigint, ''who'', s.lifter_id) from private.meets m join public.spots s on s.id = m.spot_id where s.spotter_id = p.id and s.lifter_id is not null and m.thanked_at > now() - interval ''12 hours'' order by m.thanked_at desc limit 1),');
  if b = f then raise exception 'state thanks'; end if; execute b;

  f := pg_get_functiondef('public.meet_spot(uuid,int)'::regprocedure);
  b := replace(f, 'update public.spots set met_at = now() where id = p_spot;', 'update public.spots set met_at = now() where id = p_spot;
  update public.live set last_seen = now() where user_id in (s.spotter_id, s.lifter_id);');
  if b = f then raise exception 'meet'; end if; execute b;

  f := pg_get_functiondef('private.on_spot()'::regprocedure);
  b := replace(f, 'perform private.notify(new.lifter_id, n || '' is on the way'', ''Open SpotStreak and hold up your phone.'', ''spot'', 300);',
    'if exists (select 1 from private.meets m where m.spot_id = new.id and m.late_until > now()) then perform private.notify(new.lifter_id, n || '' is in after this set'', ''About 2 minutes. Stay where you are.'', ''spot'', 300);
    else perform private.notify(new.lifter_id, n || '' is on the way'', ''Open SpotStreak and hold up your phone.'', ''spot'', 300); end if;');
  if b = f then raise exception 'on_spot'; end if; execute b;

  -- The photo is no longer asked at sign-up, so the welcome coupon needs yours too.
  f := pg_get_functiondef('private.has_coupon(public.profiles)'::regprocedure);
  b := replace(f, 'select p.coupon_used_at is null and', 'select p.coupon_used_at is null and p.photo_path is not null and');
  if b = f then raise exception 'coupon'; end if; execute b;
end $do$;

revoke execute on function private.live_check(), private.is_live(uuid), private.expire_spots(uuid) from public, anon, authenticated;
revoke execute on function public.answer_spot(uuid, boolean, double precision, double precision, boolean), public.say_thanks(uuid) from public, anon, authenticated;
grant execute on function public.answer_spot(uuid, boolean, double precision, double precision, boolean), public.say_thanks(uuid) to authenticated;
select cron.schedule('live-check', '* * * * *', 'select private.live_check()');
