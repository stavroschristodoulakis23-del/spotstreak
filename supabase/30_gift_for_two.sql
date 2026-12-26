-- The welcome gift is for two: you brought a friend from your gym before it opened, or a friend brought you. Both get it.
create function private.paired(p public.profiles) returns boolean language sql stable set search_path = '' as $$
  select exists (select 1 from public.profiles m join public.gyms g on g.id = p.gym_id
    where m.gym_id = p.gym_id and m.photo_path is not null and (m.invited_by = p.id and (g.opens_at is null or m.created_at < g.opens_at) or m.id = p.invited_by)) $$;
revoke execute on function private.paired(public.profiles) from public, anon, authenticated;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('private.has_coupon(public.profiles)'::regprocedure);
  b := replace(f, 'p.photo_path is not null and', 'p.photo_path is not null and private.paired(p) and');
  if b = f then raise exception 'coupon'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''really'', true,', '''really'', true, ''paired'', private.paired(p),');
  if b = f then raise exception 'state'; end if; execute b;
  f := pg_get_functiondef('private.on_join()'::regprocedure);
  b := replace(f, 'new.name || '' is in'', ''They joined with your link.''', 'new.name || '' is in'', coalesce((select ''You both get '' || (g.perk ->> ''pct'') || ''% off at '' || (g.perk ->> ''name'') || ''.'' from public.gyms g where g.id = new.gym_id and g.perk is not null and private.phase(g.id) <> ''open''), ''They joined with your link.'')');
  if b = f then raise exception 'on_join'; end if; execute b;
end $do$;
