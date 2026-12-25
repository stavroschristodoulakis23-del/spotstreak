-- Places people find at a glance, one gift for a photo, and clear rules for those who say yes and don't come.

-- ---------- Places. Each gym can have its own list. ----------
alter table public.spots drop constraint spots_place_check, add constraint spots_place_check check (length(place) between 2 and 40);
alter table public.gyms add column places jsonb;
create function private.places(p_gym uuid) returns jsonb language sql stable set search_path = '' as $$
  select coalesce((select places from public.gyms where id = p_gym), '{"on": ["Bench press", "Incline bench", "Squat rack", "Smith machine", "Leg press"], "by": ["Dumbbell area", "Treadmills", "Entrance"]}'::jsonb) $$;
-- Empty lists bring back the usual ones.
create function public.owner_places(p_gym uuid, p_on text[], p_by text[]) returns void language plpgsql security definer set search_path = '' as $$
declare a text[]; b text[];
begin
  perform private.only_owner();
  select coalesce(array_agg(btrim(x) order by o), '{}') into a from unnest(p_on) with ordinality t(x, o) where btrim(x) <> '';
  select coalesce(array_agg(btrim(x) order by o), '{}') into b from unnest(p_by) with ordinality t(x, o) where btrim(x) <> '';
  if cardinality(a) + cardinality(b) > 0 and (cardinality(a) not between 1 and 9 or cardinality(b) not between 1 and 3
    or exists (select 1 from unnest(a || b) x where length(x) not between 2 and 20) or (select count(distinct lower(x)) from unnest(a || b) x) <> cardinality(a || b)) then raise exception 'bad_places'; end if;
  update public.gyms set places = case when cardinality(a) > 0 then jsonb_build_object('on', a, 'by', b) end where id = p_gym;
  perform private.pulse(p_gym);
  perform private.note('Changed the places of', (select name from public.gyms where id = p_gym));
end $$;

-- ---------- Photos: new ones wait for the owner's look. ----------
alter table public.profiles add column photo_new boolean not null default false, add column photo_unsure boolean not null default false, add column paused_until timestamptz;
drop function public.set_photo(text);
create function public.set_photo(p_path text, p_unsure boolean default false) returns void language plpgsql security definer set search_path = '' as $$
begin
  if split_part(p_path, '/', 1) <> auth.uid()::text or not exists (select 1 from storage.objects where bucket_id = 'faces' and name = p_path)
    then raise exception 'photo_not_found'; end if;
  update public.profiles set photo_path = p_path, photo_new = true, photo_unsure = coalesce(p_unsure, false) where id = auth.uid();
  perform private.pulse((select gym_id from public.profiles where id = auth.uid()));
end $$;
create function public.owner_photos() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'name', q.name, 'gym', q.gym, 'photo', q.photo_path, 'unsure', q.photo_unsure)) from (
    select p.id, p.name, g.name gym, p.photo_path, p.photo_unsure from public.profiles p join public.gyms g on g.id = p.gym_id where p.photo_new and p.photo_path is not null and private.ban_of(p.id) is null order by p.photo_unsure desc, p.created_at limit 60) q), '[]');
end $$;
create function public.owner_photos_ok(p_ids uuid[]) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  update public.profiles set photo_new = false, photo_unsure = false where id = any (p_ids);
end $$;

-- ---------- Said yes, didn't come. ----------
alter table private.meets add column came boolean;
create table private.no_shows (spot_id uuid primary key references public.spots on delete cascade, user_id uuid not null references public.profiles on delete cascade, at timestamptz not null default now());
alter table private.no_shows enable row level security;
revoke all on private.no_shows from public, anon, authenticated;
create index on private.no_shows (user_id, at);

-- Why someone can't go live now. Two different people reported harassment: until the owner looks. No names, no reasons shown.
create function private.paused(p_user uuid) returns jsonb language sql stable set search_path = '' as $$
  select case when (select count(distinct r.reporter_id) from public.reports r where r.reported_id = p_user and r.reason = 'uncomfortable' and r.closed_at is null) >= 2 then jsonb_build_object('why', 'check')
    when p.paused_until > now() then jsonb_build_object('why', 'noshow', 'until', to_char(p.paused_until at time zone g.tz, 'FMDay, HH24:MI')) end
  from public.profiles p join public.gyms g on g.id = p.gym_id where p.id = p_user $$;

-- The one who waited says if they came. Only a clear "no" counts, never a forgotten number.
create function public.did_come(p_spot uuid, p_yes boolean) returns void language plpgsql security definer set search_path = '' as $$
declare s public.spots; n int;
begin
  perform private.me();
  select * into s from public.spots where id = p_spot and lifter_id = auth.uid() and status = 'expired' and accepted_at > now() - interval '12 hours';
  if s.id is null then return; end if;
  update private.meets set came = coalesce(p_yes, true) where spot_id = p_spot and came is null;
  if not found or coalesce(p_yes, true) or s.spotter_id is null then return; end if;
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
create function public.owner_unpause(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  update public.profiles set paused_until = null where id = p_id;
  delete from private.no_shows where user_id = p_id;
  perform private.note('Gave live back to', (select name from public.profiles where id = p_id));
end $$;

do $do$
declare f text; b text; n text;
begin
  foreach n in array array['public.go_live(double precision,double precision)', 'public.ask_spot(uuid,text,double precision,double precision,text)'] loop
    f := pg_get_functiondef(n::regprocedure);
    b := replace(f, 'if p.photo_path is null then raise exception ''photo_needed''; end if;', 'if p.photo_path is null then raise exception ''photo_needed''; end if;
  if private.paused(p.id) is not null then raise exception ''live_paused''; end if;');
    if b = f then raise exception 'paused %', n; end if; execute b;
  end loop;
  f := pg_get_functiondef('public.ask_spot(uuid,text,double precision,double precision,text)'::regprocedure);
  b := replace(f, '  if not private.spots_open(p.gym_id)', '  if not (private.places(p.gym_id) -> ''on'' ? p_place or private.places(p.gym_id) -> ''by'' ? p_place) then raise exception ''bad_place''; end if;
  if not private.spots_open(p.gym_id)');
  if b = f then raise exception 'ask place'; end if; execute b;

  -- Yes to a request ends when a pause starts.
  f := pg_get_functiondef('private.on_report()'::regprocedure);
  b := replace(f, '  return null;', '  if new.reason = ''uncomfortable'' and private.paused(new.reported_id) ->> ''why'' = ''check'' then delete from public.live where user_id = new.reported_id; end if;
  return null;');
  if b = f then raise exception 'on_report'; end if; execute b;

  -- Going spots that ended without meeting close by themselves too, so the question comes soon.
  f := pg_get_functiondef('private.live_check()'::regprocedure);
  b := replace(f, 'from public.spots s where s.status = ''asked'' and s.created_at < now() - interval ''90 seconds'';', 'from public.spots s where s.status = ''asked'' and s.created_at < now() - interval ''90 seconds'' or s.status = ''going'' and s.met_at is null and s.accepted_at < now() - interval ''30 minutes'';');
  if b = f then raise exception 'live_check'; end if; execute b;

  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''really'', true,', '''really'', true, ''places'', private.places(p.gym_id), ''pause'', private.paused(p.id),
    ''came'', (select jsonb_build_object(''id'', s.id, ''who'', s.spotter_id) from public.spots s join private.meets m on m.spot_id = s.id where s.lifter_id = p.id and s.spotter_id is not null and s.status = ''expired'' and s.accepted_at between now() - interval ''12 hours'' and now() - interval ''30 minutes'' and m.came is null and not private.is_blocked(p.id, s.spotter_id) order by s.accepted_at desc limit 1),');
  if b = f then raise exception 'my_state'; end if; f := b;
  b := replace(f, 'union select p.last_gift_to) t', 'union select p.last_gift_to union select s.spotter_id from public.spots s where s.lifter_id = p.id and s.status = ''expired'' and s.accepted_at > now() - interval ''12 hours'') t');
  if b = f then raise exception 'my_state people'; end if; execute b;

  -- ---------- The welcome gift: a photo opens it, it lasts two weeks. ----------
  f := pg_get_functiondef('private.has_coupon(public.profiles)'::regprocedure);
  b := replace(f, 'and p.created_at < g.opens_at)', 'and p.created_at < g.opens_at and now() < g.opens_at + interval ''14 days'')');
  if b = f then raise exception 'coupon days'; end if; f := b;
  b := regexp_replace(f, '\s+and exists \(select 1 from public\.profiles m where m\.invited_by = p\.id and m\.photo_path is not null\)', '');
  if b = f then raise exception 'coupon friend'; end if; execute b;
  f := pg_get_functiondef('private.money_for(public.profiles)'::regprocedure);
  b := replace(f, 'then (select g.perk from public.gyms g where g.id = p.gym_id) end', 'then (select g.perk || jsonb_build_object(''left'', greatest(1, ceil(extract(epoch from g.opens_at + interval ''14 days'' - now()) / 86400)::int)) from public.gyms g where g.id = p.gym_id) end');
  if b = f then raise exception 'coupon left'; end if; execute b;
  f := pg_get_functiondef('private.on_join()'::regprocedure);
  b := regexp_replace(f, 'case when exists \(select 1 from public\.gyms g where g\.id = new\.gym_id and g\.perk is not null.*?else ''They joined with your link\.'' end', '''They joined with your link.''');
  if b = f then raise exception 'on_join'; end if; execute b;

  -- ---------- Opening news: who has no photo hears that instead. ----------
  f := pg_get_functiondef('private.opening_news()'::regprocedure);
  b := replace(f, '''One week to go'', ''Bring your training partner. First spots '' || to_char(o, ''FMDay'') || '', '' || h || ''.''', '''One week to go'', case when m.photo_path is null then ''Only your photo is missing. Add it and you’re ready.'' else ''Bring a friend from your gym. First spots '' || to_char(o, ''FMDay'') || '', '' || h || ''.'' end');
  if b = f then raise exception 'news week'; end if; f := b;
  b := replace(f, 'case when n >= 30 then n || '' people are in at '' else ''First spots at '' end || g.name || ''.''', 'case when m.photo_path is null then ''Add your photo now, so you can go live.'' when n >= 30 then n || '' people are in at '' || g.name || ''.'' else ''First spots at '' || g.name || ''.'' end');
  if b = f then raise exception 'news day'; end if; f := b;
  b := replace(f, '  delete from private.outbox', '  for g in select * from public.gyms where perk ? ''shop'' and told_perk is distinct from opens_at and now() between opens_at + interval ''12 days'' and opens_at + interval ''14 days'' for update skip locked loop
    perform private.notify(m.id, ''Your '' || (g.perk ->> ''pct'') || ''% ends in 2 days'', ''Your welcome gift from '' || (g.perk ->> ''name'') || '' is in Rewards.'', ''gift'', 86400) from public.profiles m where m.gym_id = g.id and private.has_coupon(m);
    update public.gyms set told_perk = g.opens_at where id = g.id;
  end loop;
  delete from private.outbox');
  if b = f then raise exception 'news gift'; end if; execute b;

  f := pg_get_functiondef('private.tidy()'::regprocedure);
  b := replace(f, 'delete from private.spot_codes', 'delete from private.no_shows where at < now() - interval ''30 days''; delete from private.spot_codes');
  if b = f then raise exception 'tidy'; end if; execute b;

  -- ---------- Admin ----------
  f := pg_get_functiondef('public.owner_gyms()'::regprocedure);
  b := replace(f, '''perk'', g.perk,', '''perk'', g.perk, ''places'', private.places(g.id), ''own'', g.places is not null,');
  if b = f then raise exception 'owner_gyms'; end if; execute b;
  f := pg_get_functiondef('public.owner_overview()'::regprocedure);
  b := replace(f, '''new'', (select', '''newpics'', (select count(*) from public.profiles p where p.photo_new and p.photo_path is not null and private.ban_of(p.id) is null), ''paused'', (select count(*) from public.profiles p where p.paused_until > now() + interval ''1 day''), ''new'', (select');
  if b = f then raise exception 'owner_overview'; end if; execute b;
  f := pg_get_functiondef('public.owner_person(uuid)'::regprocedure);
  b := replace(f, '''coach'', p.coach,', '''coach'', p.coach, ''pause'', private.paused(p.id), ''noshow'', (select count(*) from private.no_shows x where x.user_id = p.id and x.at > now() - interval ''30 days''),');
  if b = f then raise exception 'owner_person'; end if; execute b;
  f := pg_get_functiondef('public.owner_people(text,uuid,text,text,boolean,integer)'::regprocedure);
  b := replace(replace(f, 'when ''closed'' then x.closed', 'when ''closed'' then x.closed when ''paused'' then x.paused'), 'private.ban_of(p.id) is not null closed,', 'private.ban_of(p.id) is not null closed, private.paused(p.id) is not null paused,');
  if b = f then raise exception 'owner_people'; end if; execute b;
end $do$;
alter table public.gyms add column told_perk timestamptz;

revoke execute on function private.places(uuid), private.paused(uuid) from public, anon, authenticated;
revoke execute on function public.owner_places(uuid, text[], text[]), public.set_photo(text, boolean), public.owner_photos(), public.owner_photos_ok(uuid[]), public.did_come(uuid, boolean), public.owner_unpause(uuid) from public, anon, authenticated;
grant execute on function public.owner_places(uuid, text[], text[]), public.set_photo(text, boolean), public.owner_photos(), public.owner_photos_ok(uuid[]), public.did_come(uuid, boolean), public.owner_unpause(uuid) to authenticated;
