-- "I'm at my gym now": the gyms of the place where someone stands, so nobody has to spell a name.
create function public.gym_here(p_lat double precision, p_lng double precision) returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'signed_out'; end if;
  if p_lat is null or p_lng is null or abs(p_lat) > 85 or abs(p_lng) > 180 then raise exception 'no_place'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'phase', private.phase(g.id), 'opens', private.opens(g.id), 'need', case when g.opens_at is null then g.need end,
    'ready', case when g.opens_at is null and g.need is not null then private.ready(g.id) end, 'members', 0) order by g.created_at) from (select x.* from public.gyms x where x.open and private.at_gym(x.id, p_lat, p_lng) order by x.created_at limit 5) g), '[]');
end $$;
revoke execute on function public.gym_here(double precision, double precision) from public, anon;
grant execute on function public.gym_here(double precision, double precision) to authenticated;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.gym_list(text)'::regprocedure);
  b := replace(f, '''start'', auth.uid() is not null,', '''start'', auth.uid() is not null, ''here'', auth.uid() is not null,');
  if b = f then raise exception 'list'; end if; execute b;
end $do$;
