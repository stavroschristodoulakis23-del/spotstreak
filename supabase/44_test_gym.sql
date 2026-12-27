-- A gym for the owner's own tests. Nobody finds it: it opens only with its own link, and goes away with everything in it.
alter table public.gyms add column test boolean not null default false;
create function public.owner_test_gym(p_lat double precision, p_lng double precision) returns uuid language plpgsql security definer set search_path = '' as $$
declare g uuid;
begin
  perform private.only_owner();
  if p_lat is null or p_lng is null or abs(p_lat) > 85 or abs(p_lng) > 180 then raise exception 'no_place'; end if;
  update public.gyms set lat = p_lat, lng = p_lng where test returning id into g;
  if g is null then
    insert into public.gyms (name, lat, lng, open, test, opens_at) values ('My test gym', p_lat, p_lng, true, true, now() - interval '1 minute') returning id into g;
    perform private.note('Started the test gym', '');
  end if;
  return g;
end $$;
-- Gives back the photos, so the page can remove the files too.
create function public.owner_test_off() returns text[] language plpgsql security definer set search_path = '' as $$
declare g uuid; ids uuid[]; ph text[];
begin
  perform private.only_owner();
  select id into g from public.gyms where test;
  if g is null then return '{}'; end if;
  select coalesce(array_agg(id), '{}'), coalesce(array_agg(photo_path) filter (where photo_path is not null), '{}') into ids, ph from public.profiles where gym_id = g;
  delete from public.spots where gym_id = g;
  delete from public.profiles where gym_id = g;
  delete from auth.users u where u.id = any(ids) and not exists (select 1 from private.owners o where o.email = lower(u.email));
  delete from public.live where gym_id = g; delete from public.checkins where gym_id = g;
  delete from public.gyms where id = g and test;
  perform private.note('Deleted the test gym', ''); return ph;
end $$;
revoke execute on function public.owner_test_gym(double precision, double precision), public.owner_test_off() from public, anon;
grant execute on function public.owner_test_gym(double precision, double precision), public.owner_test_off() to authenticated;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.gym_list(text)'::regprocedure);
  b := replace(f, 'from public.gyms g where g.open and (', 'from public.gyms g where g.open and (not g.test or p_code = left(g.id::text, 8) or exists (select 1 from public.profiles i where i.gym_id = g.id and i.invite_code = p_code)) and (');
  if b = f then raise exception 'list'; end if; execute b;
  f := pg_get_functiondef('public.gym_here(double precision,double precision)'::regprocedure);
  b := replace(f, 'where x.open and ', 'where x.open and not x.test and ');
  if b = f then raise exception 'here'; end if; execute b;
  f := pg_get_functiondef('public.owner_gyms()'::regprocedure);
  b := replace(f, '''hidden'', not g.open,', '''hidden'', not g.open, ''test'', g.test,');
  if b = f then raise exception 'gyms'; end if; execute b;
end $do$;
