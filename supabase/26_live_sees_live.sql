-- You see who is live only while you are live yourself. Everyone else gets the number, never a name or a photo.
create function private.is_live(p_user uuid) returns boolean language sql stable set search_path = '' as $$
  select exists (select 1 from public.live l where l.user_id = p_user and l.last_seen > now() - interval '2 hours') $$;
revoke execute on function private.is_live(uuid) from public, anon, authenticated;
alter table private.spot_codes add column gave boolean not null default false;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.live_offers()'::regprocedure);
  b := replace(f, 'where l.gym_id = p.gym_id and o.id <> p.id', 'where private.is_live(p.id) and l.gym_id = p.gym_id and o.id <> p.id');
  if b = f then raise exception 'offers'; end if; execute b;
  f := pg_get_functiondef('private.can_see_face(text)'::regprocedure);
  b := replace(f, '((o.gym_id = m.gym_id and exists (', '((o.gym_id = m.gym_id and private.is_live(m.id) and exists (');
  if b = f then raise exception 'face'; end if; execute b;
  -- Whoever opens the code says who spotted whom, so the history stays right.
  f := pg_get_functiondef('private.add_done(public.profiles)'::regprocedure);
  b := replace(f, 'values (c.gym_id, p_new.id, f.id,', 'values (c.gym_id, case when c.gave then f.id else p_new.id end, case when c.gave then p_new.id else f.id end,');
  if b = f then raise exception 'add_done'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''added'', private.added(p),', '''added'', private.added(p), ''gave'', true,');
  if b = f then raise exception 'my_state'; end if; execute b;
end $do$;
create function public.spot_gave(p_gave boolean) returns void language sql security definer set search_path = '' as $$
  update private.spot_codes set gave = coalesce(p_gave, false) where code = (select c.code from private.spot_codes c where c.from_id = auth.uid() and c.taken_at is null order by c.created_at desc limit 1) $$;
revoke execute on function public.spot_gave(boolean) from public, anon, authenticated;
grant execute on function public.spot_gave(boolean) to authenticated;
