-- No numbers any more. Whoever asked says it is done, and it counts for both. Forgot? After 12 minutes both are free, and the one who asked is asked "Did they come?": a yes counts it.
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.answer_spot(uuid,boolean,double precision,double precision,boolean)'::regprocedure);
  b := replace(f, E'    perform private.new_number(p_spot);\n', '');
  if b = f then raise exception 'answer'; end if; execute b;
  f := pg_get_functiondef('private.expire_spots(uuid)'::regprocedure);
  b := replace(f, 'met_at is null and accepted_at < now() - interval ''30 minutes''', 'accepted_at < now() - interval ''12 minutes''');
  if b = f then raise exception 'expire'; end if; execute b;
  f := pg_get_functiondef('private.live_check()'::regprocedure);
  b := replace(f, 's.met_at is null and s.accepted_at < now() - interval ''30 minutes''', 's.accepted_at < now() - interval ''12 minutes''');
  if b = f then raise exception 'live_check'; end if; execute b;
  f := pg_get_functiondef('public.live_offers()'::regprocedure);
  b := replace(f, '(s.met_at is not null or s.accepted_at > now() - interval ''30 minutes'')', 's.accepted_at > now() - interval ''12 minutes''');
  if b = f then raise exception 'offers'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, 'between now() - interval ''12 hours'' and now() - interval ''30 minutes'' and m.came is null', '> now() - interval ''12 hours'' and m.came is null');
  if b = f then raise exception 'state'; end if; execute b;
  f := pg_get_functiondef('private.on_spot()'::regprocedure);
  b := replace(f, 'Open SpotStreak and hold up your phone.', 'Stay where you are.');
  if b = f then raise exception 'on_spot 1'; end if; f := b;
  b := replace(f, 'elsif new.status = ''done'' and old.status = ''going'' then', 'elsif new.status = ''expired'' and old.status = ''going'' then
    if new.lifter_id is not null and not private.is_blocked(new.lifter_id, new.spotter_id) and exists (select 1 from private.meets m where m.spot_id = new.id and m.came is null) then
      select name into n from public.profiles where id = new.spotter_id;
      if n is not null then perform private.notify(new.lifter_id, ''Did '' || n || '' come?'', ''Tap yes and it counts for you both.'', ''spot'', 3600); end if;
    end if;
  elsif new.status = ''done'' and old.status in (''going'', ''expired'') then');
  if b = f then raise exception 'on_spot 2'; end if; execute b;
  f := pg_get_functiondef('public.spot_signal(uuid,text)'::regprocedure);
  b := replace(replace(f, 'Open SpotStreak and hold up your phone.', 'Wave, so they see you.'), ' and met_at is null', '');
  if b = f then raise exception 'signal'; end if; execute b;
end $do$;

create or replace function public.confirm_spot(p_spot uuid) returns text language plpgsql security definer set search_path = '' as $$
declare s public.spots;
begin
  perform private.me();
  select * into s from public.spots where id = p_spot and lifter_id = auth.uid() for update;
  if s.id is null then raise exception 'not_found'; end if;
  if s.status <> 'going' then return s.status; end if;
  update public.spots set met_at = now() where id = p_spot returning * into s;
  perform private.finish_spot(s);
  return 'done';
end $$;

-- The one who waited says if they came. A yes counts for both. Only a clear "no" is held against someone, and never in the first 3 minutes.
create or replace function public.did_come(p_spot uuid, p_yes boolean) returns void language plpgsql security definer set search_path = '' as $$
declare s public.spots; n int;
begin
  perform private.me();
  select * into s from public.spots where id = p_spot and lifter_id = auth.uid() and accepted_at > now() - interval '12 hours'
    and (status = 'expired' or status = 'going' and not coalesce(p_yes, true) and accepted_at < now() - interval '3 minutes') for update;
  if s.id is null then return; end if;
  update private.meets set came = coalesce(p_yes, true) where spot_id = p_spot and came is null;
  if not found then return; end if;
  if coalesce(p_yes, true) then
    update public.spots set met_at = now() where id = p_spot returning * into s;
    perform private.finish_spot(s);
    return;
  end if;
  if s.status = 'going' then update public.spots set status = 'expired' where id = p_spot; perform private.pulse(s.gym_id); end if;
  if s.spotter_id is null then return; end if;
  -- They looked for each other: nobody's fault.
  if exists (select 1 from private.meets where spot_id = p_spot and lost_at is not null) then return; end if;
  insert into private.no_shows (spot_id, user_id) values (p_spot, s.spotter_id) on conflict do nothing;
  select count(*) into n from private.no_shows where user_id = s.spotter_id and at > now() - interval '30 days';
  if n = 1 then perform private.notify(s.spotter_id, 'Someone waited for you', 'If you can’t go, tap Can’t make it. It costs you nothing.', 'rule', 86400); return; end if;
  update public.profiles set paused_until = now() + case when n = 2 then interval '1 day' else interval '7 days' end where id = s.spotter_id;
  delete from public.live where user_id = s.spotter_id;
  perform private.notify(s.spotter_id, case when n = 2 then 'No live for 1 day' else 'No live for 7 days' end, 'You said yes and didn’t come, ' || n || ' times this month.', 'rule', 86400);
  perform private.pulse(s.gym_id);
end $$;

create or replace function private.meet_state(p_spot uuid, p_user uuid) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('top', m.top, 'late', coalesce(m.late_until > now(), false), 'lost', coalesce(m.lost_at > now() - interval '30 seconds', false), 'cry', extract(epoch from m.lost_at)::bigint,
    'age', extract(epoch from now() - s.accepted_at)::int)
  from public.spots s join private.meets m on m.spot_id = s.id where s.id = p_spot and p_user in (s.spotter_id, s.lifter_id) $$;

select cron.unschedule('finish-met');
drop function private.finish_met();
drop function public.meet_spot(uuid, int);
drop function private.new_number(uuid);
alter table private.meets drop column num, drop column opts;
