-- The gym is the partner: what it gives has a switch for each gym in Admin. Coaches come back with a switch too.
alter table public.gyms add column if not exists coaches boolean not null default false;

create or replace function public.owner_coaches(p_gym uuid, p_on boolean) returns void language plpgsql security definer set search_path to '' as $f$
begin
  perform private.only_owner();
  update public.gyms set coaches = coalesce(p_on, false) where id = p_gym;
  if not found then raise exception 'not_found'; end if;
  perform private.pulse(p_gym);
  perform private.note(case when p_on then 'Turned on the coaches of' else 'Turned off the coaches of' end, (select name from public.gyms where id = p_gym));
end $f$;
create or replace function public.owner_coach(p_id uuid, p_on boolean) returns void language plpgsql security definer set search_path to '' as $f$
declare p public.profiles;
begin
  perform private.only_owner();
  update public.profiles set coach = coalesce(p_on, false) where id = p_id returning * into p;
  if p.id is null then raise exception 'not_found'; end if;
  perform private.pulse(p.gym_id);
  perform private.note(case when p_on then 'Made coach' else 'No longer a coach:' end, p.name);
end $f$;
revoke all on function public.owner_coaches(uuid, boolean), public.owner_coach(uuid, boolean) from public, anon;
grant execute on function public.owner_coaches(uuid, boolean), public.owner_coach(uuid, boolean) to authenticated;

do $do$
declare f text; b text;
begin
  -- The word Coach, only where the gym has its coaches on and only for members of that gym.
  f := pg_get_functiondef('private.person(uuid,uuid)'::regprocedure);
  b := replace(f, '''streak'', o.streak,', '''streak'', o.streak, ''coach'', o.coach and coalesce((select g.coaches from public.gyms g where g.id = o.gym_id), false),');
  if b = f then raise exception 'person'; end if; execute b;
  f := pg_get_functiondef('public.owner_gym(uuid)'::regprocedure);
  b := replace(f, '''film'', g.film,', '''film'', g.film, ''coaches'', jsonb_build_object(''on'', g.coaches, ''list'', coalesce((select jsonb_agg(jsonb_build_object(''id'', m.id, ''name'', m.name, ''photo'', m.photo_path) order by m.name) from public.profiles m where m.gym_id = g.id and m.coach), ''[]'')),');
  if b = f then raise exception 'owner_gym'; end if; execute b;
  -- How many people asked for the same gym, me included.
  f := pg_get_functiondef('public.gym_list(text)'::regprocedure);
  b := replace(f, 'jsonb_build_object(''name'', a.name, ''gym'', a.gym_id,', 'jsonb_build_object(''name'', a.name, ''n'', (select count(*) from private.gym_asks z where z.key = a.key and z.gym_id is null), ''gym'', a.gym_id,');
  if b = f then raise exception 'gym_list'; end if; execute b;
end $do$;
-- A coach who moves to another gym is a member there, until the owner says otherwise.
create or replace function private.coach_moves() returns trigger language plpgsql set search_path to '' as $f$ begin new.coach := false; return new; end $f$;
drop trigger if exists coach_moves on public.profiles;
create trigger coach_moves before update of gym_id on public.profiles for each row when (old.gym_id is distinct from new.gym_id and new.coach) execute function private.coach_moves();
