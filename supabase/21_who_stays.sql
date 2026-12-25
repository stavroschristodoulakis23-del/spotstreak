-- Who stays. A person counts from the day they could first spot (joining, or the opening of the gym). They stayed for 4 weeks when they did a spot in their 3rd or 4th week.
create function private.stay(p_gym uuid) returns jsonb language sql stable set search_path = '' as $$
  with m as (select p.id, greatest(p.created_at, g.opens_at) s, date_trunc('week', greatest(p.created_at, g.opens_at) at time zone g.tz)::date w from public.profiles p join public.gyms g on g.id = p.gym_id
      where p.photo_path is not null and g.opens_at <= now() and (p_gym is null or p.gym_id = p_gym)),
    k as (select m.*, n, m.s + make_interval(weeks => n) <= now() got, exists (select 1 from public.spots x where x.status = 'done' and m.id in (x.spotter_id, x.lifter_id) and x.done_at >= m.s + make_interval(weeks => n - 2) and x.done_at < m.s + make_interval(weeks => n)) yes
      from m cross join unnest(array[2, 4, 8, 12]) n)
  select jsonb_build_object('all', (select jsonb_agg(jsonb_build_object('n', n, 'of', c, 'yes', y) order by n) from (select n, count(*) filter (where got) c, count(*) filter (where got and yes) y from k group by n) a),
    'rows', (select jsonb_agg(jsonb_build_object('w', to_char(w, 'FMDD Mon YYYY'), 'at', w - date '2020-01-01', 'of', (select count(*) from m where m.w = b.w), 'cells', cells) order by w desc)
      from (select w, jsonb_agg(jsonb_build_object('n', n, 'of', c, 'yes', y, 'full', f) order by n) cells from (select w, n, count(*) filter (where got) c, count(*) filter (where got and yes) y, bool_and(got) f from k group by w, n) c group by w order by w desc limit 16) b)) $$;
revoke execute on function private.stay(uuid) from public, anon, authenticated;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.owner_overview()'::regprocedure);
  b := replace(f, '''joins'', private.joins(),', '''joins'', private.joins(), ''stay'', private.stay(null),');
  if b = f then raise exception 'owner_overview'; end if; execute b;
  f := pg_get_functiondef('public.owner_gym(uuid)'::regprocedure);
  b := replace(f, '''weeks'', private.weeks(', '''stay'', private.stay(p_gym), ''weeks'', private.weeks(');
  if b = f then raise exception 'owner_gym'; end if; execute b;
end $do$;
