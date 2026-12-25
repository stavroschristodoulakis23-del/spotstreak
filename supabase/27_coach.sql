-- A coach of the gym can help the list start. The owner marks them, after the gym and the coach agreed.
alter table public.profiles add column coach boolean not null default false;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('private.person(uuid,uuid)'::regprocedure);
  b := replace(f, '''photo'', o.photo_path,', '''photo'', o.photo_path, ''coach'', o.coach,');
  if b = f then raise exception 'person'; end if; execute b;
  -- One of the two spots of a week can be with a coach. The other needs a member.
  f := pg_get_functiondef('private.counts(uuid,uuid)'::regprocedure);
  b := replace(f, 'if private.week_count(p_user) >= 2 then return; end if;', 'if private.week_count(p_user) >= 2 then return; end if;
  if exists (select 1 from public.profiles c where c.id = p_partner and c.coach) and exists (select 1 from public.week_partners w join public.profiles c on c.id = w.partner_id and c.coach join public.profiles u on u.id = w.user_id and u.week_start = w.week_start where w.user_id = p_user) then return; end if;');
  if b = f then raise exception 'counts'; end if; execute b;
  f := pg_get_functiondef('private.uncount(uuid,uuid,date,uuid)'::regprocedure);
  b := replace(f, 'exit when n >= 2;', 'exit when n >= 2;
    continue when exists (select 1 from public.profiles c where c.id = x and c.coach) and exists (select 1 from public.week_partners w join public.profiles c on c.id = w.partner_id and c.coach where w.user_id = p_user and w.week_start = p_week);');
  if b = f then raise exception 'uncount'; end if; execute b;
  f := pg_get_functiondef('public.owner_person(uuid)'::regprocedure);
  b := replace(f, '''name'', p.name, ''email'', u.email,', '''name'', p.name, ''coach'', p.coach, ''email'', u.email,');
  if b = f then raise exception 'owner_person'; end if; execute b;
  f := pg_get_functiondef('public.owner_export(uuid)'::regprocedure);
  b := replace(f, '''has photo'', p.photo_path is not null', '''has photo'', p.photo_path is not null, ''coach'', p.coach');
  if b = f then raise exception 'owner_export'; end if; execute b;
end $do$;
create function public.owner_coach(p_id uuid, p_on boolean) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles;
begin
  perform private.only_owner();
  update public.profiles set coach = coalesce(p_on, false) where id = p_id returning * into p;
  if p.id is null then return; end if;
  perform private.pulse(p.gym_id);
  if p.coach then perform private.notify(p.id, 'You’re a coach on SpotStreak', 'Go live when you’re free to spot.', 'profile', 86400); end if;
  perform private.note(case when p.coach then 'Made a coach:' else 'No longer a coach:' end, p.name);
end $$;
revoke execute on function public.owner_coach(uuid, boolean) from public, anon, authenticated;
grant execute on function public.owner_coach(uuid, boolean) to authenticated;
