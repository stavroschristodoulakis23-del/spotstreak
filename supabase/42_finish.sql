-- In means finished: a face, and the app opened from the phone's home screen. The Captain sees who is missing what.
alter table public.profiles add column home_at timestamptz;
create or replace function private.ready(p_gym uuid) returns int language sql stable security definer set search_path = '' as $$
  select count(*)::int from public.profiles where gym_id = p_gym and photo_path is not null and home_at is not null $$;
create function public.on_home() returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  update public.profiles set home_at = now() where id = p.id and home_at is null;
  if found then perform private.steps(p.gym_id); perform private.pulse(p.gym_id); end if;
end $$;
revoke execute on function public.on_home() from public, anon;
grant execute on function public.on_home() to authenticated;
-- Everyone a Captain brought, and everyone those brought. The other Captain keeps their own.
create function private.brought(p_id uuid) returns int language sql stable security definer set search_path = '' as $$
  with recursive g as (select gym_id from public.profiles where id = p_id), t as (
    select p.id from public.profiles p, g where p.invited_by = p_id and p.gym_id = g.gym_id
    union select p.id from t join public.profiles p on p.invited_by = t.id, g where p.gym_id = g.gym_id and not exists (select 1 from private.captains x where x.user_id = t.id))
  select count(*)::int from t join public.profiles p on p.id = t.id where p.id <> p_id and p.photo_path is not null and p.home_at is not null and not exists (select 1 from private.captains x where x.user_id = p.id) $$;
create function private.cap_state(p public.profiles) returns jsonb language sql stable security definer set search_path = '' as $$
  select case when exists (select 1 from private.captains c where c.user_id = p.id) then jsonb_build_object(
    'crew', (select jsonb_agg(jsonb_build_object('id', c.user_id, 'name', m.name, 'n', private.brought(c.user_id)) order by c.user_id = p.id desc, c.made_at) from private.captains c join public.profiles m on m.id = c.user_id where c.gym_id = p.gym_id),
    'mine', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'name', x.name, 'photo', x.photo_path is not null, 'home', x.home_at is not null) order by x.created_at desc) from (select m.* from public.profiles m where m.invited_by = p.id and m.gym_id = p.gym_id and private.ban_of(m.id) is null and not private.is_blocked(p.id, m.id)
      and (m.photo_path is null or m.home_at is null or greatest(m.created_at, m.home_at) > now() - interval '3 hours') order by m.created_at desc limit 40) x), '[]'),
    'gyms', (select case when count(*) > 1 and bool_or(q.id = p.gym_id) then jsonb_agg(jsonb_build_object('name', q.name, 'n', q.n, 'me', q.id = p.gym_id) order by q.n desc, q.name) end from (select g.id, g.name, private.ready(g.id) n from public.gyms g where g.open and g.opens_at > now()) q where q.n >= 20)) end $$;
revoke execute on function private.brought(uuid), private.cap_state(public.profiles) from public, anon, authenticated;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('private.run_state(public.profiles)'::regprocedure);
  b := replace(f, '''mate'', private.mate(p),', '''mate'', private.mate(p), ''cap'', private.cap_state(p),');
  if b = f then raise exception 'run'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''founder_no'', p.founder_no,', '''founder_no'', p.founder_no, ''home'', p.home_at is not null,');
  if b = f then raise exception 'state'; end if; execute b;
  f := pg_get_functiondef('public.owner_gyms()'::regprocedure);
  b := replace(f, '''need'', g.need,', '''need'', g.need, ''ready'', private.ready(g.id),');
  if b = f then raise exception 'ogyms'; end if; execute b;
  f := pg_get_functiondef('public.owner_gym(uuid)'::regprocedure);
  b := replace(f, '(select count(*) from public.profiles x where x.invited_by = c.user_id and x.photo_path is not null)', 'private.brought(c.user_id)');
  if b = f then raise exception 'ogym'; end if; execute b;
  f := pg_get_functiondef('public.owner_export(uuid)'::regprocedure);
  b := replace(f, '''your number'', p.founder_no,', '''your number'', p.founder_no, ''first opened from the home screen'', p.home_at,');
  if b = f then raise exception 'export'; end if; execute b;
end $do$;
