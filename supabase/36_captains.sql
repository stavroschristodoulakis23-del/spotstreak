-- Captains: one or two known faces of a gym. Always first on Home, with the hours they are usually there. No duties.
-- And a gym that anyone can start: it opens by itself when enough people are ready.
create table private.captains (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  gym_id uuid not null references public.gyms (id) on delete cascade,
  from_h time, to_h time,
  made_at timestamptz not null default now(),
  seen_at timestamptz,
  check ((from_h is null) = (to_h is null) and (from_h is null or from_h < to_h))
);
create index captains_gym on private.captains (gym_id);
-- Who started which gym. Written before they have a profile, so it hangs on the account.
create table private.gym_starts (
  user_id uuid primary key references auth.users (id) on delete cascade,
  gym_id uuid not null references public.gyms (id) on delete cascade,
  at timestamptz not null default now()
);
create index gym_starts_gym on private.gym_starts (gym_id);
alter table private.captains enable row level security;
alter table private.gym_starts enable row level security;
alter table public.gyms add column need int check (need between 5 and 200), add column told_near boolean not null default false;

create function private.ready(p_gym uuid) returns int language sql stable security definer set search_path = '' as $$
  select count(*)::int from public.profiles where gym_id = p_gym and photo_path is not null $$;
-- Seen: they said their hours, have a photo, aren't closed, and were live in the last 4 weeks (counted from the opening day, or from the day they became one).
create function private.captain_on(c private.captains) returns boolean language sql stable security definer set search_path = '' as $$
  select c.from_h is not null and greatest(c.made_at, c.seen_at, (select g.opens_at from public.gyms g where g.id = c.gym_id)) > now() - interval '28 days'
    and exists (select 1 from public.profiles p where p.id = c.user_id and p.gym_id = c.gym_id and p.photo_path is not null) and private.ban_of(c.user_id) is null $$;
create function private.captains_for(p_me uuid, p_gym uuid) returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', c.user_id, 'from', to_char(c.from_h, 'HH24:MI'), 'to', to_char(c.to_h, 'HH24:MI'), 'on', private.captain_on(c),
      'here', exists (select 1 from public.live l where l.user_id = c.user_id and l.gym_id = c.gym_id and l.last_seen > now() - interval '35 minutes')) order by c.made_at), '[]')
  from private.captains c where c.gym_id = p_gym and (c.user_id = p_me or private.captain_on(c) and not private.is_blocked(p_me, c.user_id)) $$;

-- Enough people: it opens the next day at the hour of the Captain, so everyone comes together.
create function private.try_open(p_gym uuid) returns void language plpgsql security definer set search_path = '' as $$
declare g public.gyms; n int; h time; d date;
begin
  select * into g from public.gyms where id = p_gym and open and need is not null and opens_at is null for no key update;
  if g.id is null then return; end if;
  n := private.ready(g.id);
  if n >= g.need then
    select c.from_h into h from private.captains c where c.gym_id = g.id and c.from_h is not null order by c.made_at limit 1;
    h := coalesce(h, time '18:00');
    if g.spot_from is not null and (h < g.spot_from or h >= g.spot_to) then h := g.spot_from; end if;
    d := (now() at time zone g.tz)::date + 1;
    while not (extract(isodow from d)::int = any (g.spot_days)) loop d := d + 1; end loop;
    update public.gyms set opens_at = (d + h) at time zone g.tz where id = g.id;
    perform private.pulse(g.id);
  elsif not g.told_near and g.need - n <= 3 and g.need > 5 then
    update public.gyms set told_near = true where id = g.id;
    perform private.notify(m.id, 'Only ' || (g.need - n) || ' to go', 'Bring a friend and ' || g.name || ' opens.', 'opening', 86400) from public.profiles m where m.gym_id = g.id;
  end if;
end $$;
revoke execute on function private.ready(uuid), private.captain_on(private.captains), private.captains_for(uuid, uuid), private.try_open(uuid) from public, anon, authenticated;

-- Started by someone who stands in it, before they have a profile. One each.
create function public.start_gym(p_name text, p_lat double precision, p_lng double precision, p_new boolean default false) returns jsonb language plpgsql security definer set search_path = '' as $$
declare n text := regexp_replace(btrim(regexp_replace(coalesce(p_name, ''), '[<>&"`]', '', 'g')), '\s+', ' ', 'g'); v uuid; x record;
begin
  if auth.uid() is null then raise exception 'signed_out'; end if;
  if exists (select 1 from public.profiles where id = auth.uid()) then raise exception 'has_gym'; end if;
  if exists (select 1 from private.bans b where b.key = private.mail_key(auth.uid())) then raise exception 'account_closed'; end if;
  if length(n) not between 2 and 60 then raise exception 'bad_name'; end if;
  if p_lat is null or p_lng is null or abs(p_lat) > 85 or abs(p_lng) > 180 then raise exception 'no_place'; end if;
  perform pg_advisory_xact_lock(36);
  select s.gym_id into v from private.gym_starts s where s.user_id = auth.uid();
  if v is not null then return jsonb_build_object('id', v); end if;
  -- One name can be written in many ways, so the place decides. A hidden gym was closed by the owner and doesn't come back like this.
  for x in select g.id, g.name, g.open from public.gyms g where private.at_gym(g.id, p_lat, p_lng) order by g.open, g.created_at loop
    if not x.open then raise exception 'no_gym_here'; end if;
    if p_new is not true or private.gym_key(x.name) = private.gym_key(n) then update private.gym_asks set gym_id = x.id, sent_at = now() where user_id = auth.uid(); return jsonb_build_object('near', jsonb_build_object('id', x.id, 'name', x.name)); end if;
  end loop;
  if (select count(*) from private.gym_starts where at > now() - interval '1 day') >= 40 then raise exception 'too_many_gyms'; end if;
  insert into public.gyms (name, lat, lng, open, need, spot_days) values (n, p_lat, p_lng, true, 15, '{1,2,3,4,5,6,7}') returning id into v;
  insert into private.gym_starts (user_id, gym_id) values (auth.uid(), v);
  update private.gym_asks set gym_id = v, sent_at = now() where user_id = auth.uid();
  return jsonb_build_object('id', v);
end $$;
create function public.captain_hours(p_from text, p_to text) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  if coalesce(p_from, '') !~ '^([01]\d|2[0-3]):[0-5]\d$' or coalesce(p_to, '') !~ '^([01]\d|2[0-3]):[0-5]\d$' or p_from >= p_to then raise exception 'bad_hours'; end if;
  update private.captains set from_h = p_from::time, to_h = p_to::time, made_at = case when private.captain_on(captains) then made_at else now() end where user_id = p.id;
  if not found then raise exception 'not_captain'; end if;
  perform private.pulse(p.gym_id);
end $$;
create function public.captain_leave() returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  delete from private.captains where user_id = p.id; perform private.pulse(p.gym_id);
end $$;
create function public.owner_captain(p_id uuid, p_on boolean) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles;
begin
  perform private.only_owner();
  select * into p from public.profiles where id = p_id;
  if p.id is null then raise exception 'not_found'; end if;
  if p_on then
    perform 1 from public.gyms where id = p.gym_id for no key update;
    if exists (select 1 from private.captains where user_id = p.id) then return; end if;
    if (select count(*) from private.captains where gym_id = p.gym_id) >= 2 then raise exception 'two_captains'; end if;
    insert into private.captains (user_id, gym_id) values (p.id, p.gym_id);
    perform private.notify(p.id, 'You’re a Captain', 'Open SpotStreak and say when you’re usually there.', 'captain', 604800);
    perform private.note('Made Captain', p.name);
  else
    delete from private.captains where user_id = p.id;
    if found then perform private.note('No longer Captain:', p.name); end if;
  end if;
  perform private.pulse(p.gym_id);
end $$;
create function public.owner_need(p_gym uuid, p_need int) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  if p_need is not null and p_need not between 5 and 200 then raise exception 'bad_amount'; end if;
  update public.gyms set need = p_need, told_near = false where id = p_gym and opens_at is null;
  if not found then raise exception 'too_late'; end if;
  perform private.note(case when p_need is null then 'Doesn’t open by itself any more:' else 'Opens by itself at ' || p_need || ':' end, (select name from public.gyms where id = p_gym));
  perform private.try_open(p_gym); perform private.pulse(p_gym);
end $$;
revoke execute on function public.start_gym(text, double precision, double precision, boolean), public.captain_hours(text, text), public.captain_leave(), public.owner_captain(uuid, boolean), public.owner_need(uuid, int) from public, anon;
grant execute on function public.start_gym(text, double precision, double precision, boolean), public.captain_hours(text, text), public.captain_leave(), public.owner_captain(uuid, boolean), public.owner_need(uuid, int) to authenticated;

-- Another gym: no longer its Captain. A new profile in the gym they started: its first Captain.
create function private.on_move() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if new.gym_id <> old.gym_id then delete from private.captains where user_id = new.id; end if;
  elsif exists (select 1 from private.gym_starts s where s.user_id = new.id and s.gym_id = new.gym_id) then
    insert into private.captains (user_id, gym_id) values (new.id, new.gym_id) on conflict do nothing;
    perform private.notify(p.id, 'New gym: ' || (select name from public.gyms where id = new.gym_id), 'Started by ' || new.name || '. Have a look in Admin.', 'report', 86400) from public.profiles p join auth.users u on u.id = p.id join private.owners o on o.email = lower(u.email);
  end if;
  return null;
end $$;
revoke execute on function private.on_move() from public, anon, authenticated;
create trigger on_move after insert or update of gym_id on public.profiles for each row execute function private.on_move();

do $do$
declare f text; b text;
begin
  select pg_get_functiondef('public.set_photo(text,boolean)'::regprocedure) into f;
  b := replace(f, 'perform private.pulse((select gym_id from public.profiles where id = auth.uid()));', 'perform private.pulse((select gym_id from public.profiles where id = auth.uid()));
  perform private.try_open((select gym_id from public.profiles where id = auth.uid()));');
  if b = f then raise exception 'set_photo'; end if; execute b;
  f := pg_get_functiondef('public.go_live(double precision,double precision)'::regprocedure);
  b := replace(f, '  perform private.pulse(p.gym_id);', '  update private.captains set seen_at = now() where user_id = p.id;
  perform private.pulse(p.gym_id);');
  if b = f then raise exception 'go_live'; end if; execute b;
  -- Two photos at the same moment can each miss the other. The clock looks again. A gym that nobody joined goes away.
  f := pg_get_functiondef('private.opening_news()'::regprocedure);
  b := replace(f, '  delete from private.outbox', '  perform private.try_open(x.id) from public.gyms x where x.open and x.need is not null and x.opens_at is null;
  delete from public.gyms x using private.gym_starts s where s.gym_id = x.id and s.at < now() - interval ''2 days'' and x.opens_at is null and not exists (select 1 from public.profiles m where m.gym_id = x.id)
    and not exists (select 1 from public.spots q where q.gym_id = x.id) and not exists (select 1 from public.checkins q where q.gym_id = x.id);
  delete from private.outbox');
  if b = f then raise exception 'news'; end if; execute b;
  f := pg_get_functiondef('public.set_opening(uuid,text,timestamp)'::regprocedure);
  b := replace(f, 'update public.gyms set opens_at = v_at where', 'update public.gyms set opens_at = v_at, need = case when p_mode <> ''wait'' then need end where');
  if b = f then raise exception 'opening'; end if; execute b;
  f := pg_get_functiondef('private.can_see_face(text)'::regprocedure);
  b := replace(f, 'or private.is_owner()', 'or exists (select 1 from private.captains c join public.profiles m on m.id = auth.uid() where c.user_id::text = p_owner and c.gym_id = m.gym_id and private.captain_on(c) and not private.is_blocked(m.id, c.user_id))
    or private.is_owner()');
  if b = f then raise exception 'face'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, 'select unnest(offers) x union', 'select unnest(offers) x union select (e ->> ''id'')::uuid from jsonb_array_elements(private.captains_for(p.id, p.gym_id)) e union');
  if b = f then raise exception 'state1'; end if; f := b;
  b := replace(f, 'return h || private.money_for(p) ||', 'return h || private.money_for(p) || jsonb_build_object(''captains'', private.captains_for(p.id, p.gym_id), ''start'', case when v_gym.opens_at is null and v_gym.need is not null then jsonb_build_object(''need'', v_gym.need,
      ''by'', (select m.name from private.gym_starts s join public.profiles m on m.id = s.user_id where s.gym_id = p.gym_id and m.gym_id = p.gym_id and private.ban_of(m.id) is null)) end) ||');
  if b = f then raise exception 'state2'; end if; execute b;
  -- A gym that just started shows in the list from 3 people. Before that, only with a friend's link, or to who started or asked for it.
  f := pg_get_functiondef('public.gym_list(text)'::regprocedure);
  b := replace(f, '''members'', (select', '''need'', case when g.opens_at is null then g.need end, ''ready'', case when g.opens_at is null and g.need is not null then private.ready(g.id) end, ''members'', (select');
  if b = f then raise exception 'list1'; end if; f := b;
  b := replace(f, 'from public.gyms g where g.open)', 'from public.gyms g where g.open and (not exists (select 1 from private.gym_starts s where s.gym_id = g.id) or g.opens_at is not null or private.ready(g.id) >= 3
        or exists (select 1 from private.gym_starts s where s.gym_id = g.id and s.user_id = auth.uid()) or exists (select 1 from public.profiles i where i.invite_code = p_code and i.gym_id = g.id)
        or exists (select 1 from private.spot_codes c where c.code = p_code and c.gym_id = g.id) or exists (select 1 from private.gym_asks a where a.user_id = auth.uid() and a.gym_id = g.id)))');
  if b = f then raise exception 'list2'; end if; f := b;
  b := replace(f, '''invite'', (select', '''start'', auth.uid() is not null, ''invite'', (select');
  if b = f then raise exception 'list3'; end if; execute b;
  f := pg_get_functiondef('public.owner_gyms()'::regprocedure);
  b := replace(f, '''hidden'', not g.open,', '''hidden'', not g.open, ''need'', g.need, ''by'', (select coalesce(m.name, ''Someone'') from private.gym_starts s left join public.profiles m on m.id = s.user_id where s.gym_id = g.id), ''fresh'', exists (select 1 from private.gym_starts s where s.gym_id = g.id and s.at > now() - interval ''7 days''), ''captains'', (select count(*) from private.captains c where c.gym_id = g.id),');
  if b = f then raise exception 'ogyms'; end if; execute b;
  f := pg_get_functiondef('public.owner_gym(uuid)'::regprocedure);
  b := replace(f, '''active'', (select count(*) from public.profiles p where p.gym_id = g.id and p.week_start', '''captains'', coalesce((select jsonb_agg(jsonb_build_object(''id'', c.user_id, ''name'', m.name, ''photo'', m.photo_path, ''from'', to_char(c.from_h, ''HH24:MI''), ''to'', to_char(c.to_h, ''HH24:MI''), ''on'', private.captain_on(c), ''seen'', (now() at time zone g.tz)::date - (c.seen_at at time zone g.tz)::date,
      ''brought'', (select count(*) from public.profiles x where x.invited_by = c.user_id and x.photo_path is not null), ''spots'', (select count(*) from public.spots s where s.status = ''done'' and c.user_id in (s.spotter_id, s.lifter_id))) order by c.made_at) from private.captains c join public.profiles m on m.id = c.user_id where c.gym_id = g.id), ''[]''),
    ''active'', (select count(*) from public.profiles p where p.gym_id = g.id and p.week_start');
  if b = f then raise exception 'ogym'; end if; execute b;
  f := pg_get_functiondef('public.owner_person(uuid)'::regprocedure);
  b := replace(f, '''coach'', p.coach,', '''coach'', p.coach, ''captain'', exists (select 1 from private.captains c where c.user_id = p.id),');
  if b = f then raise exception 'operson'; end if; execute b;
  f := pg_get_functiondef('public.owner_export(uuid)'::regprocedure);
  b := replace(f, '''has photo'', p.photo_path is not null,', '''has photo'', p.photo_path is not null, ''captain'', (select jsonb_build_object(''from'', c.from_h, ''to'', c.to_h, ''since'', c.made_at, ''last live'', c.seen_at) from private.captains c where c.user_id = p.id), ''gym you started'', (select x.name from private.gym_starts s join public.gyms x on x.id = s.gym_id where s.user_id = p.id),');
  if b = f then raise exception 'export'; end if; execute b;
end $do$;
