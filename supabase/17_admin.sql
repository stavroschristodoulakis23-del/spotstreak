-- The owner's page: numbers, gyms, people, messages, and a history of what the owner did.
create table private.owner_log (id bigint generated always as identity primary key, at timestamptz not null default now(), what text not null, about text not null default '');
create table private.notices (id bigint generated always as identity primary key, gym_id uuid references public.gyms on delete cascade, title text not null check (length(title) between 2 and 60), body text not null check (length(body) between 2 and 600), created_at timestamptz not null default now());
create index on private.notices (gym_id);
alter table private.owner_log enable row level security;
alter table private.notices enable row level security;
revoke all on private.owner_log, private.notices from public, anon, authenticated;

create function private.only_owner() returns void language plpgsql stable set search_path = '' as $$
begin if not private.is_owner() then raise exception 'owner_only'; end if; end $$;
create function private.note(p_what text, p_about text) returns void language sql set search_path = '' as $$ insert into private.owner_log (what, about) values (p_what, coalesce(p_about, '')) $$;
create function private.owner_ok() returns boolean language sql stable security definer set search_path = '' as $$ select private.is_owner() $$;

-- ---------- Reading ----------
create function private.weeks(p_gym uuid) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_agg(jsonb_build_object('w', to_char(m, 'DD Mon'), 'n', (select count(*) from public.spots s where s.status = 'done' and (p_gym is null or s.gym_id = p_gym) and s.done_at >= m at time zone 'Europe/Athens' and s.done_at < (m + interval '7 days') at time zone 'Europe/Athens')) order by m)
  from generate_series(date_trunc('week', now() at time zone 'Europe/Athens') - interval '7 weeks', date_trunc('week', now() at time zone 'Europe/Athens'), interval '7 days') m $$;
create function private.asked(p_gym uuid) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('all', count(*), 'done', count(*) filter (where status = 'done'), 'no', count(*) filter (where status in ('declined', 'expired') and accepted_at is null), 'off', count(*) filter (where status = 'cancelled' or status = 'expired' and accepted_at is not null))
  from public.spots s where s.created_at > now() - interval '30 days' and s.status not in ('asked', 'going') and (p_gym is null or s.gym_id = p_gym) $$;

create function public.owner_overview() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return jsonb_build_object(
    'signed', (select count(*) from auth.users), 'members', (select count(*) from public.profiles), 'photos', (select count(*) from public.profiles where photo_path is not null),
    'first', (select count(*) from public.profiles p where exists (select 1 from public.spots s where s.status = 'done' and p.id in (s.spotter_id, s.lifter_id))),
    'finished', (select count(*) from public.profiles p where p.streak > 0 or exists (select 1 from public.week_partners w where w.user_id = p.id group by w.week_start having count(*) >= 2)),
    'new', (select count(*) from public.profiles where created_at > now() - interval '7 days'),
    'active', (select count(*) from public.profiles p where p.week_start >= private.monday(p.gym_id)),
    'live', (select count(*) from public.live where last_seen > now() - interval '2 hours'),
    'bell', (select count(distinct user_id) from private.push_subs), 'weeks', private.weeks(null), 'asked', private.asked(null));
end $$;

create or replace function public.owner_gyms() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'phase', private.phase(g.id), 'opens', private.opens(g.id), 'from', to_char(g.spot_from, 'HH24:MI'), 'to', to_char(g.spot_to, 'HH24:MI'), 'days', g.spot_days, 'hidden', not g.open,
    'members', (select count(*) from public.profiles m where m.gym_id = g.id), 'photos', (select count(*) from public.profiles m where m.gym_id = g.id and m.photo_path is not null),
    'live', (select count(*) from public.live l where l.gym_id = g.id and l.last_seen > now() - interval '2 hours'),
    'spots', (select count(*) from public.spots s where s.gym_id = g.id and s.status = 'done' and s.done_at >= date_trunc('week', now() at time zone g.tz) at time zone g.tz)) order by g.created_at) from public.gyms g), '[]');
end $$;

create function public.owner_gym(p_gym uuid) returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return (select jsonb_build_object('id', g.id, 'weeks', private.weeks(g.id), 'asked', private.asked(g.id),
    'active', (select count(*) from public.profiles p where p.gym_id = g.id and p.week_start >= private.monday(g.id)),
    'new', (select count(*) from public.profiles p where p.gym_id = g.id and p.created_at > now() - interval '7 days'),
    'bell', (select count(distinct b.user_id) from private.push_subs b join public.profiles p on p.id = b.user_id where p.gym_id = g.id),
    'hours', coalesce((select jsonb_object_agg(h, n) from (select extract(hour from s.done_at at time zone g.tz)::int h, count(*) n from public.spots s where s.gym_id = g.id and s.status = 'done' and s.done_at > now() - interval '30 days' group by 1) q), '{}'),
    'places', coalesce((select jsonb_agg(jsonb_build_object('name', place, 'n', n)) from (select s.place, count(*) n from public.spots s where s.gym_id = g.id and s.status = 'done' group by 1 order by 2 desc, 1 limit 3) q), '[]'),
    'inviters', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'name', name, 'n', n)) from (select i.id, i.name, count(*) n from public.profiles m join public.profiles i on i.id = m.invited_by where m.gym_id = g.id and m.photo_path is not null group by 1, 2 order by 3 desc, 2 limit 5) q), '[]'))
    from public.gyms g where g.id = p_gym);
end $$;

create function public.owner_people(p_q text default '', p_gym uuid default null) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare q text := btrim(coalesce(p_q, ''));
begin
  perform private.only_owner();
  return coalesce((select jsonb_agg(jsonb_build_object('id', t.id, 'name', t.name, 'gym', t.gym, 'photo', t.photo, 'spots', t.spots, 'closed', private.ban_of(t.id) is not null) order by t.created_at desc) from (
    select p.id, p.name, g.name gym, p.photo_path is not null photo, p.created_at, (select count(*) from public.spots s where s.status = 'done' and p.id in (s.spotter_id, s.lifter_id)) spots
    from public.profiles p join public.gyms g on g.id = p.gym_id join auth.users u on u.id = p.id
    where (p_gym is null or p.gym_id = p_gym) and (q = '' or position('@' in q) > 0 and lower(u.email) = lower(q) or position('@' in q) = 0 and starts_with(lower(p.name), lower(q)))
    order by p.created_at desc limit 50) t), '[]');
end $$;
create function public.owner_person(p_id uuid) returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return (select jsonb_build_object('id', p.id, 'name', p.name, 'email', u.email, 'gym', g.name, 'photo', p.photo_path, 'joined', to_char(p.created_at at time zone g.tz, 'FMDD Mon YYYY'), 'opened', p.week_start >= private.monday(g.id), 'me', p.id = auth.uid(),
    'spots', (select count(*) from public.spots s where s.status = 'done' and p.id in (s.spotter_id, s.lifter_id)), 'streak', p.streak, 'discount', p.discount, 'bell', exists (select 1 from private.push_subs b where b.user_id = p.id),
    'invited', (select count(*) from public.profiles m where m.invited_by = p.id and m.photo_path is not null), 'closed', private.ban_of(p.id), 'key', private.mail_key(p.id),
    'reports', coalesce((select jsonb_agg(jsonb_build_object('reason', r.reason, 'day', to_char(r.created_at at time zone g.tz, 'FMDD Mon'), 'open', r.closed_at is null) order by r.created_at desc) from public.reports r where r.reported_id = p.id), '[]'),
    'made', (select count(*) from public.reports r where r.reporter_id = p.id))
    from public.profiles p join public.gyms g on g.id = p.gym_id join auth.users u on u.id = p.id where p.id = p_id);
end $$;
create function public.owner_log() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return coalesce((select jsonb_agg(jsonb_build_object('at', to_char(at at time zone 'Europe/Athens', 'FMDD Mon, HH24:MI'), 'what', what, 'about', about) order by id desc) from (select * from private.owner_log order by id desc limit 100) l), '[]');
end $$;
-- Everything we keep about one person, for when they ask for a copy. Other people are not named.
create function public.owner_export(p_id uuid) returns jsonb language plpgsql security definer set search_path = '' as $$
declare o jsonb;
begin
  perform private.only_owner();
  select jsonb_build_object('account', jsonb_build_object('email', u.email, 'first name', p.name, 'gym', g.name, 'year of birth', p.born, 'joined', p.created_at, 'has photo', p.photo_path is not null),
    'rewards', jsonb_build_object('discount', p.discount, 'weeks in a row', p.streak, 'invited by a member', p.invited_by is not null),
    'spots', coalesce((select jsonb_agg(jsonb_build_object('when', s.created_at, 'where', s.place, 'result', s.status, 'you were', case when s.spotter_id = p.id then 'spotter' else 'lifter' end) order by s.created_at) from public.spots s where p.id in (s.spotter_id, s.lifter_id)), '[]'),
    'boosts', jsonb_build_object('given', (select count(*) from public.boosts b where b.from_id = p.id), 'received', (select count(*) from public.boosts b where b.to_id = p.id)),
    'people you blocked', (select count(*) from public.blocks b where b.blocker_id = p.id),
    'reports you made', coalesce((select jsonb_agg(jsonb_build_object('when', r.created_at, 'reason', r.reason)) from public.reports r where r.reporter_id = p.id), '[]'),
    'reports about you', coalesce((select jsonb_agg(jsonb_build_object('when', r.created_at, 'reason', r.reason)) from public.reports r where r.reported_id = p.id), '[]'),
    'notification phones', (select count(*) from private.push_subs b where b.user_id = p.id), 'gym you asked for', (select a.name from private.gym_asks a where a.user_id = p.id))
    into o from public.profiles p join public.gyms g on g.id = p.gym_id join auth.users u on u.id = p.id where p.id = p_id;
  perform private.note('Copied the data of', o -> 'account' ->> 'first name');
  return o;
end $$;

-- ---------- Doing ----------
create function private.shut_out(p_id uuid, p_reason text) returns void language plpgsql set search_path = '' as $$
declare t public.profiles;
begin
  select * into t from public.profiles where id = p_id;
  if t.id is null then return; end if;
  if t.id = auth.uid() then raise exception 'not_yourself'; end if;
  insert into private.bans (key, name, reason) values (private.mail_key(t.id), t.name, p_reason) on conflict (key) do nothing;
  delete from public.live where user_id = t.id;
  update public.spots set status = 'cancelled' where status in ('asked', 'going') and t.id in (spotter_id, lifter_id);
  perform private.notify(t.id, 'Your account is closed', 'Open SpotStreak to see why.', 'closed', 86400);
  perform private.pulse(t.gym_id);
  perform private.note('Closed the account of', t.name);
end $$;
create or replace function public.close_report(p_id bigint, p_remove boolean) returns void language plpgsql security definer set search_path = '' as $$
declare r public.reports; who uuid;
begin
  perform private.only_owner();
  select * into r from public.reports where id = p_id and closed_at is null for update;
  if r.id is null then return; end if;
  who := r.reported_id;
  if p_remove then perform private.shut_out(who, r.reason); else perform private.note('No action on a report about', (select name from public.profiles where id = who)); end if;
  for r in update public.reports set closed_at = now(), removed = p_remove where closed_at is null and (id = p_id or p_remove and reported_id = who) returning * loop
    perform private.notify(r.reporter_id, 'We checked your report', case when p_remove then 'We closed that account.' else 'We didn’t close the account. You still won’t see each other.' end, 'report', 86400);
  end loop;
end $$;
create function public.owner_close(p_id uuid, p_reason text) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  perform private.shut_out(p_id, p_reason);
  update public.reports set closed_at = now(), removed = true where closed_at is null and reported_id = p_id;
end $$;
create or replace function public.lift_ban(p_key text) returns void language plpgsql security definer set search_path = '' as $$
declare n text;
begin
  perform private.only_owner();
  delete from private.bans where key = p_key returning name into n;
  if n is not null then perform private.note('Let back in', n); end if;
end $$;
create function public.owner_new_photo(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare t public.profiles; r public.reports;
begin
  perform private.only_owner();
  update public.profiles set photo_path = null where id = p_id returning * into t;
  if t.id is null then return; end if;
  delete from public.live where user_id = t.id;
  perform private.notify(t.id, 'Add a new photo', 'We need a clear photo of your face.', 'photo', 259200);
  perform private.pulse(t.gym_id);
  perform private.note('Asked for a new photo from', t.name);
  for r in update public.reports set closed_at = now(), removed = false where closed_at is null and reported_id = t.id and reason = 'fake_photo' returning * loop
    perform private.notify(r.reporter_id, 'We checked your report', 'We removed that photo and asked for a new one.', 'report', 86400);
  end loop;
end $$;
create function public.owner_gift(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare t public.profiles;
begin
  perform private.only_owner();
  perform private.roll_week(p_id);
  update public.profiles set discount = least(20, discount + 5) where id = p_id and discount < 20 returning * into t;
  if t.id is null then raise exception 'at_20'; end if;
  perform private.notify(t.id, '+5% for you', 'A gift from SpotStreak. You have ' || t.discount || '% now.', 'boost', 86400);
  perform private.note('Gave +5% to', t.name);
end $$;
create function public.owner_delete(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  if p_id = auth.uid() then raise exception 'not_yourself'; end if;
  -- No name in the history: the person asked to be forgotten.
  if exists (select 1 from public.profiles where id = p_id) then perform private.note('Deleted an account', ''); end if;
  delete from auth.users where id = p_id and exists (select 1 from public.profiles where id = p_id);
end $$;
create function public.owner_gym_set(p_gym uuid, p_name text, p_from text, p_to text, p_days int[], p_hidden boolean) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  if length(btrim(p_name)) not between 2 and 60 then raise exception 'bad_name'; end if;
  if coalesce(cardinality(p_days), 0) = 0 or nullif(p_from, '') is not null and p_from::time >= p_to::time then raise exception 'bad_hours'; end if;
  update public.gyms set name = btrim(p_name), spot_from = nullif(p_from, '')::time, spot_to = case when nullif(p_from, '') is not null then p_to::time end, spot_days = p_days, open = not p_hidden where id = p_gym;
  perform private.pulse(p_gym);
  perform private.note('Changed the gym', btrim(p_name));
end $$;
create function public.owner_send(p_gym uuid, p_title text, p_body text) returns int language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  perform private.only_owner();
  insert into private.notices (gym_id, title, body) values (p_gym, btrim(p_title), btrim(p_body));
  perform private.notify(p.id, btrim(p_title), left(btrim(p_body), 160), 'news', 86400) from public.profiles p where p_gym is null or p.gym_id = p_gym;
  select count(*) into n from public.profiles p where p_gym is null or p.gym_id = p_gym;
  perform private.note('Sent “' || btrim(p_title) || '” to', coalesce((select name from public.gyms where id = p_gym), 'everyone'));
  return n;
end $$;

do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.set_opening(uuid,text,timestamp without time zone)'::regprocedure);
  b := replace(f, 'perform private.pulse(p_gym);', 'perform private.pulse(p_gym); perform private.note(case p_mode when ''date'' then ''Set the opening day of'' when ''open'' then ''Opened'' else ''Set back to waiting'' end, (select name from public.gyms where id = p_gym));');
  if b = f then raise exception 'set_opening'; end if; execute b;
  f := pg_get_functiondef('public.open_gym(text,double precision,double precision)'::regprocedure);
  b := replace(f, 'return g;', 'perform private.note(''Added or moved'', btrim(p_name)); return g;');
  if b = f then raise exception 'open_gym'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''perk'', v_gym.perk,', '''perk'', v_gym.perk, ''notice'', (select jsonb_build_object(''id'', x.id, ''title'', x.title, ''body'', x.body) from private.notices x where (x.gym_id is null or x.gym_id = p.gym_id) and x.created_at > greatest(p.created_at, now() - interval ''30 days'') order by x.id desc limit 1),');
  if b = f then raise exception 'my_state'; end if; execute b;
  f := pg_get_functiondef('private.on_report()'::regprocedure);
  b := replace(f, 'Open My gyms to read it.', 'Open Admin to read it.');
  if b = f then raise exception 'on_report'; end if; execute b;
end $do$;

-- The owner can see and remove a photo, to handle reports and requests.
create or replace function private.can_see_face(p_owner text) returns boolean language sql stable security definer set search_path = '' as $$
  select p_owner = auth.uid()::text or exists (
    select 1 from public.profiles o join public.profiles m on m.id = auth.uid() where o.id::text = p_owner and not private.is_blocked(m.id, o.id)
      and ((o.gym_id = m.gym_id and exists (select 1 from public.live l where l.user_id = o.id and l.last_seen > now() - interval '2 hours'))
        or exists (select 1 from public.spots s where s.status in ('asked','going','done') and ((s.spotter_id = o.id and s.lifter_id = m.id) or (s.spotter_id = m.id and s.lifter_id = o.id)))))
    or private.is_owner() $$;
create policy "owner removes faces" on storage.objects for delete to authenticated using (bucket_id = 'faces' and (select private.owner_ok()));

create or replace function private.tidy() returns void language sql set search_path = '' as $$
  delete from public.reports where closed_at < now() - interval '12 months';
  delete from private.bans where created_at < now() - interval '24 months';
  delete from private.gym_asks where created_at < now() - interval '12 months';
  delete from private.owner_log where at < now() - interval '12 months';
  delete from private.notices where created_at < now() - interval '12 months' $$;

revoke execute on all functions in schema private from public, anon;
revoke execute on function private.only_owner(), private.note(text, text), private.weeks(uuid), private.asked(uuid), private.shut_out(uuid, text), private.tidy() from authenticated;
grant execute on function private.owner_ok() to authenticated;
revoke execute on function public.owner_overview(), public.owner_gym(uuid), public.owner_people(text, uuid), public.owner_person(uuid), public.owner_log(), public.owner_export(uuid), public.owner_close(uuid, text), public.owner_new_photo(uuid), public.owner_gift(uuid), public.owner_delete(uuid), public.owner_gym_set(uuid, text, text, text, int[], boolean), public.owner_send(uuid, text, text) from public, anon, authenticated;
grant execute on function public.owner_overview(), public.owner_gym(uuid), public.owner_people(text, uuid), public.owner_person(uuid), public.owner_log(), public.owner_export(uuid), public.owner_close(uuid, text), public.owner_new_photo(uuid), public.owner_gift(uuid), public.owner_delete(uuid), public.owner_gym_set(uuid, text, text, text, int[], boolean), public.owner_send(uuid, text, text) to authenticated;
