-- You see who is live only while you are live yourself. Everyone else gets the number, never a name or a photo.
create function private.is_live(p_user uuid) returns boolean language sql stable set search_path = '' as $$
  select exists (select 1 from public.live l where l.user_id = p_user and l.last_seen > now() - interval '2 hours') $$;
revoke execute on function private.is_live(uuid) from public, anon, authenticated;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.live_offers()'::regprocedure);
  b := replace(f, 'where l.gym_id = p.gym_id and o.id <> p.id', 'where private.is_live(p.id) and l.gym_id = p.gym_id and o.id <> p.id');
  if b = f then raise exception 'offers'; end if; execute b;
  f := pg_get_functiondef('private.can_see_face(text)'::regprocedure);
  b := replace(f, '((o.gym_id = m.gym_id and exists (', '((o.gym_id = m.gym_id and private.is_live(m.id) and exists (');
  if b = f then raise exception 'face'; end if; execute b;
  -- The button now says "Spot me", so the message says what the other person needs.
  f := pg_get_functiondef('private.on_spot()'::regprocedure);
  b := replace(f, 'n || '' is in'', new.place', 'n || '' needs a spot'', new.place');
  if b = f then raise exception 'on_spot'; end if; execute b;
end $do$;
