-- A gym starts only with a Captain that the owner has read about, called and approved.
-- He has two weeks and a team of up to four. The goal is 100 people, and they all know the day.
create table private.captain_asks (
  user_id uuid primary key references auth.users (id) on delete cascade,
  gym_id uuid references public.gyms (id) on delete set null,
  gym text not null, key text not null,
  name text not null, born int not null, phone text not null, insta text not null default '',
  since int not null, days int not null, from_h time not null, to_h time not null, knows int not null, helpers int not null,
  st text not null default 'new' check (st in ('new', 'yes', 'no')),
  at timestamptz not null default now(), decided_at timestamptz, started_at timestamptz
);
create index captain_asks_gym on private.captain_asks (gym_id) where gym_id is not null;
create table private.team (user_id uuid primary key references public.profiles (id) on delete cascade, gym_id uuid not null references public.gyms (id) on delete cascade, at timestamptz not null default now());
create index team_gym on private.team (gym_id);
create table private.coming (user_id uuid primary key references public.profiles (id) on delete cascade, gym_id uuid not null references public.gyms (id) on delete cascade, day timestamptz not null);
create index coming_gym on private.coming (gym_id);
alter table private.captain_asks enable row level security; alter table private.team enable row level security; alter table private.coming enable row level security;
alter table public.gyms add column started_at timestamptz, add column extended boolean not null default false, add column told_step int not null default 0, add column founders int not null default 0;
alter table public.gyms alter column need set default 100;
update public.gyms set need = 100;
alter table public.profiles add column founder_no int;

-- Everyone someone brought, and everyone those brought. Another member of the team keeps their own.
create function private.brought_by(p_id uuid) returns int language sql stable security definer set search_path = '' as $$
  with recursive g as (select gym_id from public.profiles where id = p_id), t as (
    select p.id from public.profiles p, g where p.invited_by = p_id and p.gym_id = g.gym_id
    union select p.id from t join public.profiles p on p.invited_by = t.id, g where p.gym_id = g.gym_id and t.id <> p_id and not exists (select 1 from private.team x where x.user_id = t.id) and not exists (select 1 from private.captains x where x.user_id = t.id))
  select count(*)::int from t join public.profiles p on p.id = t.id where p.photo_path is not null and p.id <> p_id $$;
create function private.team_of(p_gym uuid) returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', x.user_id, 'name', p.name, 'cap', x.cap, 'n', private.brought_by(x.user_id)) order by x.cap desc, x.at), '[]')
  from (select user_id, true cap, made_at at from private.captains where gym_id = p_gym union all select user_id, false, t.at from private.team t where t.gym_id = p_gym and not exists (select 1 from private.captains c where c.user_id = t.user_id)) x join public.profiles p on p.id = x.user_id $$;
create function private.in_team(p_id uuid) returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from private.captains where user_id = p_id) or exists (select 1 from private.team where user_id = p_id) $$;
create function private.run_state(p public.profiles) returns jsonb language sql stable security definer set search_path = '' as $$
  select case when g.opens_at is null or g.opens_at > now() then jsonb_build_object('need', g.need, 'ready', private.ready(g.id), 'no', p.founder_no, 'with', (select i.name from public.profiles i where i.id = p.invited_by and i.gym_id = p.gym_id and i.photo_path is not null and private.ban_of(i.id) is null), 'started', g.started_at is not null, 'extended', g.extended,
      'cap', exists (select 1 from private.captains c where c.gym_id = g.id),
      'coming', (select count(*) from private.coming c where c.gym_id = g.id and c.day = g.opens_at), 'me', exists (select 1 from private.coming c where c.user_id = p.id and c.day = g.opens_at),
      'team', case when private.in_team(p.id) then private.team_of(g.id) end,
      'pick', case when exists (select 1 from private.captains c where c.user_id = p.id) then (select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'name', m.name) order by m.created_at), '[]') from public.profiles m where m.invited_by = p.id and m.gym_id = g.id and m.photo_path is not null and not private.in_team(m.id)) end) end
  from public.gyms g where g.id = p.gym_id $$;
create function private.ask_state(p_user uuid) returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('st', a.st, 'gym', coalesce((select g.name from public.gyms g where g.id = a.gym_id), a.gym), 'gym_id', a.gym_id, 'started', a.started_at is not null, 'from', to_char(a.from_h, 'HH24:MI')) from private.captain_asks a where a.user_id = p_user $$;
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
revoke execute on function private.brought_by(uuid), private.team_of(uuid), private.in_team(uuid), private.run_state(public.profiles), private.ask_state(uuid), private.steps(uuid) from public, anon, authenticated;

create function public.captain_apply(p jsonb) returns void language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); me public.profiles; g public.gyms; gn text := regexp_replace(btrim(regexp_replace(coalesce(p ->> 'gym', ''), '[<>&"`]', '', 'g')), '\s+', ' ', 'g');
  n text := regexp_replace(btrim(regexp_replace(coalesce(p ->> 'name', ''), '[<>&"`]', '', 'g')), '\s+', ' ', 'g'); ph text := regexp_replace(coalesce(p ->> 'phone', ''), '[^0-9+]', '', 'g');
  i text := regexp_replace(coalesce(p ->> 'insta', ''), '[^A-Za-z0-9._]', '', 'g'); a private.captain_asks; b int := (p ->> 'born')::int; y int := extract(year from now())::int;
begin
  if u is null then raise exception 'signed_out'; end if;
  if exists (select 1 from private.bans x where x.key = private.mail_key(u)) then raise exception 'account_closed'; end if;
  select * into me from public.profiles where id = u;
  select * into g from public.gyms where id = coalesce(me.gym_id, (p ->> 'gym_id')::uuid) and open;
  if g.id is not null then gn := g.name; elsif me.id is not null or p ->> 'gym_id' is not null then raise exception 'gym_not_open'; end if;
  if g.id is not null and exists (select 1 from private.captains where gym_id = g.id) then raise exception 'has_captain'; end if;
  if b is null or b < 1920 or y - b < 18 then raise exception 'adults_only'; end if;
  if length(gn) not between 2 and 60 or length(n) not between 5 and 60 or position(' ' in n) = 0 then raise exception 'full_name'; end if;
  if ph !~ '^\+?[0-9]{10,15}$' then raise exception 'bad_phone'; end if;
  if coalesce((p ->> 'since')::int, -1) not between 0 and 60 or coalesce((p ->> 'days')::int, 0) not between 1 and 7 or coalesce((p ->> 'knows')::int, -1) not between 0 and 1000 or coalesce((p ->> 'helpers')::int, -1) not between 0 and 20 or length(i) > 30
    or coalesce(p ->> 'from', '') !~ '^([01]\d|2[0-3]):[0-5]\d$' or coalesce(p ->> 'to', '') !~ '^([01]\d|2[0-3]):[0-5]\d$' or p ->> 'from' >= p ->> 'to' then raise exception 'bad_form'; end if;
  select * into a from private.captain_asks where user_id = u for update;
  if a.st = 'yes' then raise exception 'already_yes'; end if;
  if a.st = 'no' and a.decided_at > now() - interval '30 days' then raise exception 'not_now'; end if;
  insert into private.captain_asks (user_id, gym_id, gym, key, name, born, phone, insta, since, days, from_h, to_h, knows, helpers)
    values (u, g.id, gn, private.gym_key(gn), n, b, ph, i, (p ->> 'since')::int, (p ->> 'days')::int, (p ->> 'from')::time, (p ->> 'to')::time, (p ->> 'knows')::int, (p ->> 'helpers')::int)
    on conflict (user_id) do update set gym_id = excluded.gym_id, gym = excluded.gym, key = excluded.key, name = excluded.name, born = excluded.born, phone = excluded.phone, insta = excluded.insta, since = excluded.since, days = excluded.days,
      from_h = excluded.from_h, to_h = excluded.to_h, knows = excluded.knows, helpers = excluded.helpers, st = 'new', at = now(), decided_at = null;
  perform private.notify(x.id, 'Someone wants to be Captain', n || ', ' || gn, 'report', 86400) from public.profiles x join auth.users z on z.id = x.id join private.owners o on o.email = lower(z.email);
end $$;
create function public.captain_unask() returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'signed_out'; end if;
  delete from private.captain_asks where user_id = auth.uid() and started_at is null;
end $$;
-- Approved: the two weeks start. A gym that isn't here yet is saved where he stands.
create function public.captain_start(p_lat double precision default null, p_lng double precision default null, p_new boolean default false) returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); a private.captain_asks; me public.profiles; g public.gyms; x record; v uuid; q record;
begin
  if u is null then raise exception 'signed_out'; end if;
  perform pg_advisory_xact_lock(36);
  select * into a from private.captain_asks where user_id = u for update;
  if a.st is distinct from 'yes' then raise exception 'not_approved'; end if;
  select * into me from public.profiles where id = u;
  v := coalesce(me.gym_id, a.gym_id);
  if v is null then
    if p_lat is null or p_lng is null or abs(p_lat) > 85 or abs(p_lng) > 180 then raise exception 'no_place'; end if;
    for x in select y.id, y.name, y.open from public.gyms y where private.at_gym(y.id, p_lat, p_lng) order by y.open, y.created_at loop
      if not x.open then raise exception 'no_gym_here'; end if;
      if p_new is not true or private.gym_key(x.name) = private.gym_key(a.gym) then
        if private.gym_key(x.name) = private.gym_key(a.gym) and not exists (select 1 from private.captains where gym_id = x.id) then v := x.id; exit; end if;
        return jsonb_build_object('near', jsonb_build_object('id', x.id, 'name', x.name)); end if;
    end loop;
    if v is null then insert into public.gyms (name, lat, lng, open, need, spot_days) values (a.gym, p_lat, p_lng, true, 100, '{1,2,3,4,5,6,7}') returning id into v; end if;
  end if;
  select * into g from public.gyms where id = v and open for no key update;
  if g.id is null then raise exception 'gym_not_open'; end if;
  if (select count(*) from private.captains where gym_id = v and user_id <> u) >= 2 then raise exception 'two_captains'; end if;
  if g.opens_at is null then
    update public.gyms set opens_at = (((now() at time zone g.tz)::date + 14) + case when g.spot_from is not null and (a.from_h < g.spot_from or a.from_h >= g.spot_to) then g.spot_from else a.from_h end) at time zone g.tz,
      started_at = now(), extended = false, told_step = 0 where id = v;
  elsif g.opens_at > now() then update public.gyms set started_at = coalesce(started_at, now()) where id = v; end if;
  if me.id is not null then
    insert into private.captains (user_id, gym_id, from_h, to_h) values (u, v, a.from_h, a.to_h) on conflict (user_id) do nothing;
  else insert into private.gym_starts (user_id, gym_id) values (u, v) on conflict (user_id) do update set gym_id = v, at = now(); end if;
  update private.captain_asks set started_at = coalesce(started_at, now()), gym_id = v where user_id = u;
  -- Whoever asked for this gym hears about it.
  for q in update private.gym_asks set gym_id = v, sent_at = now() where gym_id is null and user_id <> u and (key = a.key or length(a.key) >= 4 and starts_with(key, a.key)) returning id, user_id, endpoint loop
    continue when q.endpoint is null or exists (select 1 from public.profiles where id = q.user_id);
    begin perform net.http_post(url := 'https://xzrcdqmdutdnhxuxftil.supabase.co/functions/v1/push', body := jsonb_build_object('id', q.id));
    exception when others then raise warning 'ask news: %', sqlerrm; end;
  end loop;
  perform private.pulse(v);
  return jsonb_build_object('id', v);
end $$;
create function public.captain_team(p_id uuid, p_on boolean) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  if not exists (select 1 from private.captains where user_id = p.id) then raise exception 'not_captain'; end if;
  if p_on then
    perform 1 from public.gyms where id = p.gym_id for no key update;
    if not exists (select 1 from public.profiles m where m.id = p_id and m.gym_id = p.gym_id and m.invited_by = p.id and m.photo_path is not null) then raise exception 'not_found'; end if;
    if (select count(*) from private.team where gym_id = p.gym_id) >= 4 then raise exception 'team_full'; end if;
    insert into private.team (user_id, gym_id) values (p_id, p.gym_id) on conflict do nothing;
    if found then perform private.notify(p_id, p.name || ' wants you in the team', 'You are five. Together you fill the gym.', 'captain', 172800); end if;
  else delete from private.team where user_id = p_id and gym_id = p.gym_id; end if;
  perform private.pulse(p.gym_id);
end $$;
create function public.team_leave() returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin delete from private.team where user_id = p.id; perform private.pulse(p.gym_id); end $$;
create function public.coming(p_on boolean) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me(); d timestamptz;
begin
  select opens_at into d from public.gyms where id = p.gym_id and opens_at > now();
  if p_on and d is not null then insert into private.coming (user_id, gym_id, day) values (p.id, p.gym_id, d) on conflict (user_id) do update set gym_id = excluded.gym_id, day = excluded.day;
  else delete from private.coming where user_id = p.id; end if;
  perform private.pulse(p.gym_id);
end $$;
create function public.owner_applies() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return coalesce((select jsonb_agg(jsonb_build_object('id', a.user_id, 'gym', coalesce((select g.name from public.gyms g where g.id = a.gym_id), a.gym), 'gid', a.gym_id, 'name', a.name, 'age', extract(year from now())::int - a.born, 'phone', a.phone, 'insta', a.insta,
    'since', a.since, 'days', a.days, 'from', to_char(a.from_h, 'HH24:MI'), 'to', to_char(a.to_h, 'HH24:MI'), 'knows', a.knows, 'helpers', a.helpers, 'st', a.st, 'started', a.started_at is not null, 'email', (select u.email from auth.users u where u.id = a.user_id),
    'day', to_char(a.at at time zone 'Europe/Athens', 'FMDD Mon'), 'ago', (now() at time zone 'Europe/Athens')::date - (a.at at time zone 'Europe/Athens')::date, 'wants', (select count(*) from private.gym_asks q where q.key = a.key and q.user_id <> a.user_id)) order by a.st = 'new' desc, a.at desc) from private.captain_asks a), '[]');
end $$;
create function public.owner_apply_set(p_id uuid, p_yes boolean) returns void language plpgsql security definer set search_path = '' as $$
declare a private.captain_asks;
begin
  perform private.only_owner();
  update private.captain_asks set st = case when p_yes then 'yes' else 'no' end, decided_at = now() where user_id = p_id and started_at is null returning * into a;
  if a.user_id is null then raise exception 'not_found'; end if;
  if p_yes then perform private.notify(p_id, 'You’re the Captain', 'Open SpotStreak and start your 2 weeks at ' || a.gym || '.', 'captain', 604800); end if;
  perform private.note(case when p_yes then 'Said yes to Captain' else 'Said no to Captain' end, a.name || ', ' || a.gym);
end $$;
revoke execute on function public.captain_apply(jsonb), public.captain_unask(), public.captain_start(double precision, double precision, boolean), public.captain_team(uuid, boolean), public.team_leave(), public.coming(boolean), public.owner_applies(), public.owner_apply_set(uuid, boolean) from public, anon;
grant execute on function public.captain_apply(jsonb), public.captain_unask(), public.captain_start(double precision, double precision, boolean), public.captain_team(uuid, boolean), public.team_leave(), public.coming(boolean), public.owner_applies(), public.owner_apply_set(uuid, boolean) to authenticated;
-- Nobody starts a gym alone any more, and none opens by a number.
drop function public.start_gym(text, double precision, double precision, boolean);

create or replace function private.on_move() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if new.gym_id <> old.gym_id then delete from private.captains where user_id = new.id; delete from private.team where user_id = new.id; delete from private.coming where user_id = new.id; end if;
  elsif exists (select 1 from private.gym_starts s where s.user_id = new.id and s.gym_id = new.gym_id) then
    insert into private.captains (user_id, gym_id, from_h, to_h) select new.id, new.gym_id, a.from_h, a.to_h from (select 1) o left join private.captain_asks a on a.user_id = new.id and a.st = 'yes' on conflict do nothing;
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
  b := replace(f, '  perform private.try_open(x.id) from public.gyms x where x.open and x.need is not null and x.opens_at is null;
', '  delete from private.captain_asks a where a.started_at is null and a.at < now() - interval ''90 days'' or a.started_at < now() - interval ''30 days'' and not exists (select 1 from private.captains c where c.user_id = a.user_id);
');
  if b = f then raise exception 'news1'; end if; f := b;
  b := replace(f, 'x.opens_at is null and not exists (select 1 from public.profiles m', '(x.opens_at is null or x.opens_at > now()) and not exists (select 1 from public.profiles m');
  if b = f then raise exception 'news2'; end if; f := b;
  -- The day before, fewer than 60 of 100: one more week, once. After that it waits, and the owner decides.
  b := regexp_replace(f, '\nbegin\n', '
begin
  for g in select * from public.gyms where started_at is not null and opens_at between now() and now() + interval ''30 hours'' for no key update skip locked loop
    n := private.ready(g.id);
    continue when n * 100 >= g.need * 60;
    if not g.extended then update public.gyms set opens_at = opens_at + interval ''7 days'', extended = true where id = g.id;
    else
      update public.gyms set opens_at = null, started_at = null, extended = false where id = g.id;
      perform private.notify(m.id, g.name || '' isn’t opening yet'', ''You keep your place. We tell you the new day.'', ''opening'', 86400) from public.profiles m where m.gym_id = g.id;
    end if;
    perform private.notify(p.id, g.name || '': '' || n || '' of '' || g.need, case when g.extended then ''It stopped. Talk to the Captain.'' else ''It got one more week.'' end, ''report'', 86400) from public.profiles p join auth.users u on u.id = p.id join private.owners w on w.email = lower(u.email);
    perform private.pulse(g.id);
  end loop;
');
  if b = f then raise exception 'news3'; end if; execute b;
  drop function private.try_open(uuid);
  f := pg_get_functiondef('public.set_opening(uuid,text,timestamp)'::regprocedure);
  b := replace(f, 'need = case when p_mode <> ''wait'' then need end where', 'started_at = case when p_mode = ''date'' then started_at end where');
  if b = f then raise exception 'opening'; end if; execute b;
  f := pg_get_functiondef('private.can_see_face(text)'::regprocedure);
  b := replace(f, 'or private.is_owner()', 'or exists (select 1 from private.team c join public.profiles m on m.id = auth.uid() where c.user_id::text = p_owner and c.gym_id = m.gym_id and private.in_team(m.id) and not private.is_blocked(m.id, c.user_id))
    or private.is_owner()');
  if b = f then raise exception 'face'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, 'select unnest(offers) x union', 'select unnest(offers) x union select t.user_id from private.team t where t.gym_id = p.gym_id and private.in_team(p.id) union');
  if b = f then raise exception 'state1'; end if; f := b;
  b := replace(f, 'jsonb_build_object(''captains'',', 'jsonb_build_object(''run'', private.run_state(p), ''apply'', private.ask_state(p.id), ''founder_no'', p.founder_no, ''captains'',');
  if b = f then raise exception 'state2'; end if; execute b;
  f := pg_get_functiondef('public.gym_list(text)'::regprocedure);
  b := replace(f, '''need'', case when g.opens_at is null then g.need end, ''ready'', case when g.opens_at is null and g.need is not null then private.ready(g.id) end,', '''need'', case when g.opens_at is null or g.opens_at > now() then g.need end, ''ready'', case when g.opens_at is null or g.opens_at > now() then private.ready(g.id) end, ''cap'', exists (select 1 from private.captains c where c.gym_id = g.id),');
  if b = f then raise exception 'list1'; end if; f := b;
  b := replace(f, '''start'', auth.uid() is not null,', '''apply'', coalesce(private.ask_state(auth.uid()), ''{}''), ''mine'', (select s.gym_id from private.gym_starts s where s.user_id = auth.uid()),');
  if b = f then raise exception 'list2'; end if; execute b;
  f := pg_get_functiondef('public.gym_here(double precision,double precision)'::regprocedure);
  b := replace(f, 'case when g.opens_at is null then g.need end', 'case when g.opens_at is null or g.opens_at > now() then g.need end');
  b := replace(b, 'case when g.opens_at is null and g.need is not null then private.ready(g.id) end', 'case when g.opens_at is null or g.opens_at > now() then private.ready(g.id) end');
  if b = f then raise exception 'here'; end if; execute b;
  f := pg_get_functiondef('public.owner_gyms()'::regprocedure);
  b := replace(f, '''need'', g.need,', '''need'', g.need, ''started'', g.started_at is not null, ''extended'', g.extended,');
  if b = f then raise exception 'ogyms'; end if; execute b;
  f := pg_get_functiondef('public.owner_gym(uuid)'::regprocedure);
  b := replace(f, '''captains'', coalesce(', '''team'', private.team_of(g.id), ''coming'', (select count(*) from private.coming c where c.gym_id = g.id and c.day = g.opens_at), ''captains'', coalesce(');
  if b = f then raise exception 'ogym'; end if; execute b;
  f := pg_get_functiondef('public.owner_export(uuid)'::regprocedure);
  b := replace(f, '''gym you started'',', '''captain form'', (select to_jsonb(a) - ''user_id'' - ''key'' - ''gym_id'' from private.captain_asks a where a.user_id = p.id), ''founder number'', p.founder_no, ''in the team'', exists (select 1 from private.team t where t.user_id = p.id), ''said they come'', (select c.day from private.coming c where c.user_id = p.id), ''gym you started'',');
  if b = f then raise exception 'export'; end if; execute b;
end $do$;
