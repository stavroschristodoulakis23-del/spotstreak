-- The friend you came with: the first one you brought, or who brought you. While you wait, you see each other's face.
create function private.mate(p public.profiles) returns uuid language sql stable security definer set search_path = '' as $$
  select m.id from public.profiles m where m.gym_id = p.gym_id and m.id <> p.id and m.photo_path is not null and (m.invited_by = p.id or m.id = p.invited_by)
    and private.ban_of(m.id) is null and not private.is_blocked(p.id, m.id) order by m.invited_by is not distinct from p.id desc, m.created_at limit 1 $$;
revoke execute on function private.mate(public.profiles) from public, anon, authenticated;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('private.run_state(public.profiles)'::regprocedure);
  b := replace(f, '''coming'', (select count(*)', '''mate'', private.mate(p), ''coming'', (select count(*)');
  if b = f then raise exception 'run'; end if; execute b;
  f := pg_get_functiondef('private.can_see_face(text)'::regprocedure);
  b := replace(f, 'or private.is_owner()', 'or exists (select 1 from public.profiles m where m.id = auth.uid() and private.mate(m)::text = p_owner)
    or private.is_owner()');
  if b = f then raise exception 'face'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, 'select unnest(offers) x union', 'select unnest(offers) x union select private.mate(p) union');
  if b = f then raise exception 'state'; end if; execute b;
end $do$;
