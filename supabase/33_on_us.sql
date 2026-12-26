-- 1. Used your 20%? The first spot of a coming week is on us, so nobody starts again from an empty bar.
alter table public.profiles add column on_us date[] not null default '{}';
create function private.on_us(p public.profiles, w date) returns int language sql immutable set search_path = '' as $$
  select coalesce(w = p.first_week or w = any(p.on_us), false)::int $$;
revoke execute on function private.on_us(public.profiles, date) from public, anon, authenticated;
create or replace function private.spend(p_user uuid, p_pct int, p_coupon boolean) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles; m date;
begin
  if p_coupon then update public.profiles set coupon_used_at = now() where id = p_user; return; end if;
  update public.profiles set discount = least(20, greatest(0, discount - p_pct) + held), held = 0 where id = p_user returning * into p;
  if p.id is null or p_pct < 20 then return; end if;
  -- This week if nothing counted in it yet, otherwise the next one. It never finishes a week by itself.
  m := private.monday(p.gym_id);
  if private.on_us(p, m) = 1 or exists (select 1 from public.week_partners w where w.user_id = p.id and w.week_start = m) then m := m + 7; end if;
  update public.profiles set on_us = array_append(array(select x from unnest(on_us) x where x <> m and x > m - 400), m) where id = p.id;
end $$;
-- 2. Because of you: who came with your free workout, joined, and trains here.
create function private.because(p public.profiles) returns uuid[] language sql stable security definer set search_path = '' as $$
  select coalesce(array_agg(o.id order by g.joined_at), '{}') from private.guests g join public.profiles o on o.id = g.joined_id
  where g.from_id = p.id and o.gym_id = p.gym_id and o.photo_path is not null and not private.is_blocked(p.id, o.id) $$;
revoke execute on function private.because(public.profiles) from public, anon, authenticated;
-- 3. No coaches.
drop function public.owner_coach(uuid, boolean);
update public.profiles set coach = false where coach;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('private.week_count(uuid)'::regprocedure);
  b := replace(f, '(p.week_start = p.first_week)::int', 'private.on_us(p, p.week_start)');
  if b = f then raise exception 'week_count'; end if; execute b;
  select pg_get_functiondef(oid) into f from pg_proc where proname = 'finished' and pronamespace = 'private'::regnamespace;
  b := replace(f, '(x.week_start = p.first_week)::int', 'private.on_us(p, x.week_start)');
  if b = f then raise exception 'finished'; end if; execute b;
  select pg_get_functiondef(oid) into f from pg_proc where proname = 'uncount' and pronamespace = 'private'::regnamespace;
  b := replace(f, '(p_week = p.first_week)::int', 'private.on_us(p, p_week)');
  if b = f then raise exception 'uncount 1'; end if; f := b;
  b := regexp_replace(f, '\n[^\n]*c\.coach[^\n]*', '');
  if b = f then raise exception 'uncount 2'; end if; execute b;
  f := pg_get_functiondef('private.counts(uuid,uuid)'::regprocedure);
  b := regexp_replace(f, '\n[^\n]*c\.coach[^\n]*', '');
  if b = f then raise exception 'counts'; end if; execute b;
  f := pg_get_functiondef('private.person(uuid,uuid)'::regprocedure);
  b := replace(f, '''coach'', o.coach, ', '');
  if b = f then raise exception 'person'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''first_week'', p.week_start = p.first_week', '''first_week'', private.on_us(p, p.week_start) = 1, ''next_on_us'', p.week_start + 7 = any(p.on_us), ''because'', private.because(p)');
  if b = f then raise exception 'state 1'; end if; f := b;
  b := replace(f, 'union select unnest(cand) union', 'union select unnest(cand) union select unnest(private.because(p)) union');
  if b = f then raise exception 'state 2'; end if; execute b;
  f := pg_get_functiondef('private.can_see_face(text)'::regprocedure);
  b := replace(f, 'or private.is_owner()', 'or exists (select 1 from private.guests g join public.profiles o on o.id = g.joined_id join public.profiles m on m.id = g.from_id where m.id = auth.uid() and o.id::text = p_owner and o.gym_id = m.gym_id and not private.is_blocked(m.id, o.id))
    or private.is_owner()');
  if b = f then raise exception 'face'; end if; execute b;
end $do$;
