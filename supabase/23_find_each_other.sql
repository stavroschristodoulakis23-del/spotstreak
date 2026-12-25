-- Finding each other: the lifter says what they wear, their phone lights up with a number, the spotter taps the number they see.
-- After that one tap from either finishes the spot, and it finishes by itself after 15 minutes.
alter table public.spots add column met_at timestamptz;
create index spots_going on public.spots (accepted_at) where status = 'going';
-- What is needed only while two people look for each other. Deleted within a day.
create table private.meets (spot_id uuid primary key references public.spots on delete cascade, top text check (top in ('Black','White','Grey','Red','Blue','Green','Pink','Other')),
  num int, opts int[], late_until timestamptz, lost_at timestamptz);
alter table private.meets enable row level security;
revoke all on private.meets from public, anon, authenticated;

create function private.new_number(p_spot uuid) returns void language plpgsql set search_path = '' as $$
declare o int[]; was int;
begin
  select num into was from private.meets where spot_id = p_spot;
  -- three numbers that start and end differently, so nobody mixes them up from far away
  loop
    select array_agg(n) into o from (select n from generate_series(10, 99) n order by random() limit 3) q;
    exit when not coalesce(was = any(o), false) and (select count(distinct x / 10) = 3 and count(distinct x % 10) = 3 from unnest(o) x);
  end loop;
  insert into private.meets (spot_id, num, opts) values (p_spot, o[1 + floor(random() * 3)::int], o) on conflict (spot_id) do update set num = excluded.num, opts = excluded.opts;
end $$;

create function private.finish_spot(s public.spots) returns void language plpgsql set search_path = '' as $$
begin
  update public.spots set status = 'done', done_at = now(), spotter_ok = true, lifter_ok = true where id = s.id;
  if s.spotter_id is null or s.lifter_id is null then return; end if;
  perform 1 from public.profiles where id in (s.spotter_id, s.lifter_id) order by id for update;
  perform private.roll_week(s.spotter_id); perform private.roll_week(s.lifter_id);
  perform private.counts(s.spotter_id, s.lifter_id); perform private.counts(s.lifter_id, s.spotter_id);
  perform private.pulse(s.gym_id);
end $$;
-- Both forgot to tap: it counts anyway. Runs every minute.
create function private.finish_met() returns void language plpgsql security definer set search_path = '' as $$
declare s public.spots;
begin
  for s in select * from public.spots where status = 'going' and met_at < now() - interval '15 minutes' for update skip locked loop perform private.finish_spot(s); end loop;
end $$;

-- The spotter taps the number on the lifter's phone. A wrong one changes the number.
create function public.meet_spot(p_spot uuid, p_num int) returns text language plpgsql security definer set search_path = '' as $$
declare s public.spots; m private.meets;
begin
  perform private.me();
  select * into s from public.spots where id = p_spot and spotter_id = auth.uid() for update;
  if s.id is null then raise exception 'not_found'; end if;
  if s.status <> 'going' then return s.status; end if;
  if s.met_at is not null then return 'met'; end if;
  select * into m from private.meets where spot_id = p_spot;
  if m.num is distinct from p_num then perform private.new_number(p_spot); perform private.pulse(s.gym_id); return 'again'; end if;
  update public.spots set met_at = now() where id = p_spot;
  perform private.pulse(s.gym_id);
  return 'met';
end $$;
-- The only two things there are to say: I need 2 minutes, and I can't find you.
create function public.spot_signal(p_spot uuid, p_kind text) returns void language plpgsql security definer set search_path = '' as $$
declare s public.spots; m private.meets; n text;
begin
  perform private.me();
  select * into s from public.spots where id = p_spot and spotter_id = auth.uid() and status = 'going' and met_at is null for update;
  if s.id is null then raise exception 'not_found'; end if;
  select * into m from private.meets where spot_id = p_spot;
  select name into n from public.profiles where id = s.spotter_id;
  if p_kind = 'late' then
    if m.late_until > now() then return; end if;
    update private.meets set late_until = now() + interval '2 minutes', lost_at = null where spot_id = p_spot;
    perform private.notify(s.lifter_id, n || ' needs 2 min', 'Stay where you are.', 'spot', 120);
  elsif p_kind = 'lost' then
    if m.lost_at > now() - interval '15 seconds' then return; end if;
    update private.meets set lost_at = now(), late_until = null where spot_id = p_spot;
    perform private.notify(s.lifter_id, n || ' can’t find you', 'Open SpotStreak and hold up your phone.', 'spot', 120);
  else raise exception 'bad_kind'; end if;
  perform private.pulse(s.gym_id);
end $$;

create or replace function public.confirm_spot(p_spot uuid) returns text language plpgsql security definer set search_path = '' as $$
declare s public.spots;
begin
  select * into s from public.spots where id = p_spot and auth.uid() in (spotter_id, lifter_id) for update;
  if s.id is null then raise exception 'not_found'; end if;
  if s.status <> 'going' then return s.status; end if;
  if s.met_at is null then return 'not_met'; end if;
  perform private.finish_spot(s);
  return 'done';
end $$;

-- What the spot screen needs. The number goes only to the lifter, the three choices only to the spotter.
create function private.meet_state(p_spot uuid, p_user uuid) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('top', m.top, 'met', s.met_at is not null, 'late', coalesce(m.late_until > now(), false), 'lost', coalesce(m.lost_at > now() - interval '30 seconds', false), 'cry', extract(epoch from m.lost_at)::bigint,
    'hue', m.num % 5, 'num', case when s.lifter_id = p_user then m.num end, 'opts', case when s.spotter_id = p_user then to_jsonb(m.opts) end)
  from public.spots s join private.meets m on m.spot_id = s.id where s.id = p_spot and p_user in (s.spotter_id, s.lifter_id) $$;

do $do$
declare f text; b text; n text;
begin
  f := pg_get_functiondef('public.ask_spot(uuid,text,double precision,double precision)'::regprocedure);
  b := replace(f, 'p_lng double precision)', 'p_lng double precision, p_top text DEFAULT NULL::text)');
  if b = f then raise exception 'ask args'; end if; f := b;
  b := replace(f, 'returning spots.id into new_id;', 'returning spots.id into new_id;
  insert into private.meets (spot_id, top) values (new_id, p_top);');
  if b = f then raise exception 'ask body'; end if;
  drop function public.ask_spot(uuid, text, double precision, double precision); execute b;

  f := pg_get_functiondef('public.answer_spot(uuid,boolean)'::regprocedure);
  b := replace(f, 'perform private.pulse(s.gym_id);', 'if p_yes then perform private.new_number(p_spot); end if;
  perform private.pulse(s.gym_id);');
  if b = f then raise exception 'answer'; end if; execute b;

  -- Two people who never met are free again after 30 minutes, not 2 hours.
  f := pg_get_functiondef('private.expire_spots(uuid)'::regprocedure);
  b := replace(f, 'accepted_at < now() - interval ''2 hours''', 'met_at is null and accepted_at < now() - interval ''30 minutes''');
  if b = f then raise exception 'expire'; end if; execute b;
  f := pg_get_functiondef('public.live_offers()'::regprocedure);
  b := replace(f, 's.accepted_at > now() - interval ''2 hours''', '(s.met_at is not null or s.accepted_at > now() - interval ''30 minutes'')');
  if b = f then raise exception 'offers'; end if; execute b;

  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''recent'', coalesce(', '''meet'', private.meet_state((h -> ''active'' ->> ''id'')::uuid, p.id), ''recent'', coalesce(');
  if b = f then raise exception 'my_state'; end if; execute b;

  f := pg_get_functiondef('private.on_spot()'::regprocedure);
  b := replace(f, '''Stay where you are: '' || lower(new.place) || ''.''', '''Open SpotStreak and hold up your phone.''');
  if b = f then raise exception 'on_spot going'; end if; f := b;
  b := replace(f, 'elsif new.status = ''cancelled'' and old.status = ''going'' then', 'elsif new.status = ''done'' and old.status = ''going'' then
    perform private.notify(p.me, ''Spot done'', ''It counts for you and '' || o.name || ''.'', ''spot'', 3600) from (values (new.spotter_id, new.lifter_id), (new.lifter_id, new.spotter_id)) p(me, other) join public.profiles o on o.id = p.other where p.me is distinct from auth.uid();
  elsif new.status = ''cancelled'' and old.status = ''going'' then');
  if b = f then raise exception 'on_spot done'; end if; execute b;

  f := pg_get_functiondef('private.tidy()'::regprocedure);
  b := replace(f, 'delete from private.spot_codes', 'delete from private.meets m using public.spots s where s.id = m.spot_id and s.created_at < now() - interval ''12 hours''; delete from private.spot_codes');
  if b = f then raise exception 'tidy'; end if; execute b;
  -- For the owner: of those who said yes, how many found each other.
  f := pg_get_functiondef('private.asked(uuid)'::regprocedure);
  b := replace(f, '''all'', count(*),', '''all'', count(*), ''yes'', count(*) filter (where accepted_at is not null), ''met'', count(*) filter (where accepted_at is not null and (met_at is not null or status = ''done'')),');
  if b = f then raise exception 'asked'; end if; execute b;
end $do$;

revoke execute on function private.new_number(uuid), private.finish_spot(public.spots), private.finish_met(), private.meet_state(uuid, uuid) from public, anon, authenticated;
revoke execute on function public.meet_spot(uuid, int), public.spot_signal(uuid, text), public.confirm_spot(uuid), public.ask_spot(uuid, text, double precision, double precision, text) from public, anon, authenticated;
grant execute on function public.meet_spot(uuid, int), public.spot_signal(uuid, text), public.confirm_spot(uuid), public.ask_spot(uuid, text, double precision, double precision, text) to authenticated;
select cron.schedule('finish-met', '* * * * *', 'select private.finish_met()');
