-- While spots are closed: a clock to the next start, and how many said they come. Names only of Captains, a number only from five.
create function private.next_at(p_gym uuid) returns timestamptz language sql stable set search_path = '' as $$
  select (t::date + d + g.spot_from) at time zone g.tz
  from public.gyms g, lateral (select now() at time zone g.tz as t) x, generate_series(0, 7) d
  where g.id = p_gym and g.spot_from is not null and extract(isodow from t::date + d)::int = any (g.spot_days) and (d > 0 or t::time < g.spot_from) order by d limit 1 $$;
create function private.next_day(p public.profiles) returns jsonb language sql stable security definer set search_path = '' as $$
  select private.next_open(p.gym_id) || jsonb_build_object('left', ceil(extract(epoch from a - now()))::int, 'me', exists (select 1 from private.coming c where c.user_id = p.id and c.day = a),
    'n', (select case when count(*) >= 5 then count(*) end from private.coming c join public.profiles m on m.id = c.user_id where c.gym_id = p.gym_id and c.day = a and m.photo_path is not null and private.ban_of(m.id) is null),
    'caps', coalesce((select jsonb_agg(c.user_id order by k.made_at) from private.coming c join private.captains k on k.user_id = c.user_id where c.gym_id = p.gym_id and k.gym_id = p.gym_id and c.day = a and c.user_id <> p.id and k.from_h is not null and private.ban_of(c.user_id) is null and not private.is_blocked(p.id, c.user_id)), '[]'))
  from (select private.next_at(p.gym_id) a) q where a is not null $$;
revoke execute on function private.next_at(uuid), private.next_day(public.profiles) from public, anon, authenticated;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, 'case when not can then private.next_open(p.gym_id) end', 'case when not can then private.next_day(p) end');
  if b = f then raise exception 'state'; end if; execute b;
  f := pg_get_functiondef('public.coming(boolean)'::regprocedure);
  b := replace(f, 'if p_on and d is not null then', 'if d is null and not private.spots_open(p.gym_id) and private.phase(p.gym_id) = ''open'' then d := private.next_at(p.gym_id); end if;' || chr(10) || '  if p_on and d is not null then');
  if b = f then raise exception 'coming'; end if; execute b;
end $do$;
