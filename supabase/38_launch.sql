-- One city, a few gyms at a time. Every gym is on the list; one without a day is "coming soon" and only the owner gives it a day.
-- Captains are found by the owner, by hand. The goal before a gym opens is 100 people, and they all see the number.
create table private.coming (user_id uuid primary key references public.profiles (id) on delete cascade, gym_id uuid not null references public.gyms (id) on delete cascade, day timestamptz not null);
create index coming_gym on private.coming (gym_id);
alter table private.coming enable row level security;
alter table public.gyms add column told_step int not null default 0, add column founders int not null default 0;
alter table public.gyms alter column need set default 100;
update public.gyms set need = 100;
alter table public.profiles add column founder_no int;

create function private.run_state(p public.profiles) returns jsonb language sql stable security definer set search_path = '' as $$
  select case when g.opens_at is null or g.opens_at > now() then jsonb_build_object('need', g.need, 'ready', private.ready(g.id), 'no', p.founder_no,
      'with', (select i.name from public.profiles i where i.id = p.invited_by and i.gym_id = p.gym_id and i.photo_path is not null and private.ban_of(i.id) is null),
      'coming', (select count(*) from private.coming c where c.gym_id = g.id and c.day = g.opens_at), 'me', exists (select 1 from private.coming c where c.user_id = p.id and c.day = g.opens_at)) end
  from public.gyms g where g.id = p.gym_id $$;
-- Half way, ten to go, and full. Each once.
create function private.steps(p_gym uuid) returns void language plpgsql security definer set search_path = '' as $$
declare g public.gyms; n int; s int; t text; b text; o timestamp;
begin
  select * into g from public.gyms where id = p_gym and opens_at > now() for no key update;
  if g.id is null then return; end if;
  n := private.ready(g.id); o := g.opens_at at time zone g.tz;
  s := case when n >= g.need then 3 when n >= g.need - 10 and g.need >= 40 then 2 when n * 2 >= g.need then 1 else 0 end;
  if s <= g.told_step then return; end if;
  update public.gyms set told_step = s where id = g.id;
  t := case s when 3 then n || ' ready. It’s full on' when 2 then 'Only ' || (g.need - n) || ' to go' else 'Half way: ' || n || ' ready' end;
  b := case s when 3 then 'See you ' || to_char(o, 'FMDay') || ' at ' || g.name || '.' when 2 then 'Who from ' || g.name || ' is still missing? Send them your link.' else 'If each of you brings one, ' || g.name || ' is full.' end;
  perform private.notify(m.id, t, b, 'opening', 86400) from public.profiles m where m.gym_id = g.id;
end $$;
-- Everyone who asked for this gym hears it once, when it gets its day.
create function private.tell_asks(p_gym uuid) returns void language plpgsql security definer set search_path = '' as $$
declare a record; k text := private.gym_key((select name from public.gyms where id = p_gym));
begin
  for a in update private.gym_asks set gym_id = p_gym, sent_at = null where gym_id is null and (key = k or length(k) >= 4 and starts_with(key, k)) returning id, user_id, endpoint loop
    continue when a.endpoint is null or exists (select 1 from public.profiles where id = a.user_id);
    begin perform net.http_post(url := 'https://xzrcdqmdutdnhxuxftil.supabase.co/functions/v1/push', body := jsonb_build_object('id', a.id));
    exception when others then raise warning 'ask news: %', sqlerrm; end;
  end loop;
end $$;
revoke execute on function private.run_state(public.profiles), private.steps(uuid), private.tell_asks(uuid) from public, anon, authenticated;
create function public.coming(p_on boolean) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me(); d timestamptz;
begin
  select opens_at into d from public.gyms where id = p.gym_id and opens_at > now();
  if p_on and d is not null then insert into private.coming (user_id, gym_id, day) values (p.id, p.gym_id, d) on conflict (user_id) do update set gym_id = excluded.gym_id, day = excluded.day;
  else delete from private.coming where user_id = p.id; end if;
  perform private.pulse(p.gym_id);
end $$;
revoke execute on function public.coming(boolean) from public, anon;
grant execute on function public.coming(boolean) to authenticated;
-- Only the owner starts a gym, and none opens by a number.
drop function public.start_gym(text, double precision, double precision, boolean);
create or replace function private.on_move() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if new.gym_id <> old.gym_id then delete from private.captains where user_id = new.id; delete from private.coming where user_id = new.id; end if;
  end if;
  return null;
end $$;
create or replace function public.owner_need(p_gym uuid, p_need int) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  if p_need is null or p_need not between 5 and 200 then raise exception 'bad_amount'; end if;
  update public.gyms set need = p_need, told_step = 0 where id = p_gym and (opens_at is null or opens_at > now());
  if not found then raise exception 'too_late'; end if;
  perform private.note('Goal ' || p_need || ' people for', (select name from public.gyms where id = p_gym)); perform private.pulse(p_gym);
end $$;
-- Two gyms next door: the nearest first.
create or replace function public.gym_here(p_lat double precision, p_lng double precision) returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'signed_out'; end if;
  if p_lat is null or p_lng is null or abs(p_lat) > 85 or abs(p_lng) > 180 then raise exception 'no_place'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'phase', private.phase(g.id), 'opens', private.opens(g.id), 'need', case when g.opens_at is null or g.opens_at > now() then g.need end,
    'ready', case when g.opens_at is null or g.opens_at > now() then private.ready(g.id) end, 'members', 0) order by g.d) from (select x.*, power(x.lat - p_lat, 2) + power((x.lng - p_lng) * cos(radians(p_lat)), 2) d from public.gyms x where x.open and private.at_gym(x.id, p_lat, p_lng) order by d limit 5) g), '[]');
end $$;

do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.set_photo(text,boolean)'::regprocedure);
  b := replace(f, 'perform private.try_open((select gym_id from public.profiles where id = auth.uid()));', 'if exists (select 1 from public.profiles p join public.gyms g on g.id = p.gym_id where p.id = auth.uid() and p.founder_no is null and (g.opens_at is null or g.opens_at > now())) then
    with x as (update public.gyms g set founders = founders + 1 where g.id = (select gym_id from public.profiles where id = auth.uid()) returning founders) update public.profiles p set founder_no = x.founders from x where p.id = auth.uid();
  end if;
  perform private.steps((select gym_id from public.profiles where id = auth.uid()));');
  if b = f then raise exception 'photo'; end if; execute b;
  f := pg_get_functiondef('private.opening_news()'::regprocedure);
  b := regexp_replace(f, '  perform private\.try_open\(x\.id\).*?(  delete from private\.outbox)', '\1');
  if b = f or b ~ 'try_open|gym_starts' then raise exception 'news'; end if; execute b;
  drop function private.try_open(uuid);
  f := pg_get_functiondef('public.set_opening(uuid,text,timestamp)'::regprocedure);
  b := replace(f, 'opens_at = v_at, need = case when p_mode <> ''wait'' then need end where id = p_gym;', 'opens_at = v_at where id = p_gym;
  if p_mode <> ''wait'' then perform private.tell_asks(p_gym); end if;');
  if b = f then raise exception 'opening'; end if; execute b;
  f := pg_get_functiondef('public.ask_gym(text)'::regprocedure);
  b := replace(f, 'length(x.name) desc limit 1;', 'length(x.name) desc limit 1;
  -- Coming soon is not here yet.
  if exists (select 1 from public.gyms x where x.id = g and x.opens_at is null) then g := null; end if;');
  if b = f then raise exception 'ask'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, 'jsonb_build_object(''captains'',', 'jsonb_build_object(''run'', private.run_state(p), ''founder_no'', p.founder_no, ''captains'',');
  if b = f then raise exception 'state'; end if; execute b;
  f := pg_get_functiondef('public.gym_list(text)'::regprocedure);
  b := replace(f, '''need'', case when g.opens_at is null then g.need end, ''ready'', case when g.opens_at is null and g.need is not null then private.ready(g.id) end,', '''need'', case when g.opens_at is null or g.opens_at > now() then g.need end, ''ready'', case when g.opens_at is null or g.opens_at > now() then private.ready(g.id) end,');
  if b = f then raise exception 'list1'; end if; f := b;
  b := replace(f, '''start'', auth.uid() is not null,', '''soon'', true,');
  if b = f then raise exception 'list2'; end if; execute b;
  f := pg_get_functiondef('public.owner_gym(uuid)'::regprocedure);
  b := replace(f, '''captains'', coalesce(', '''coming'', (select count(*) from private.coming c where c.gym_id = g.id and c.day = g.opens_at), ''captains'', coalesce(');
  if b = f then raise exception 'ogym'; end if; execute b;
  f := pg_get_functiondef('public.owner_export(uuid)'::regprocedure);
  b := replace(f, '''gym you started'',', '''your number'', p.founder_no, ''said they come'', (select c.day from private.coming c where c.user_id = p.id), ''gym you started'',');
  if b = f then raise exception 'export'; end if; execute b;
end $do$;
