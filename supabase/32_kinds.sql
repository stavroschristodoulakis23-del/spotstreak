-- A spot can be four things: someone behind you for one set, taking turns, help with your form, or filming your set. All count the same.
alter table public.spots add column kind text not null default 'spot' check (kind in ('spot', 'turns', 'form', 'film'));
-- Some gyms don't allow filming. The owner turns it off there.
alter table public.gyms add column film boolean not null default true;
create function private.kind_name(k text) returns text language sql immutable set search_path = '' as $$
  select case k when 'turns' then 'Take turns' when 'form' then 'Help with form' when 'film' then 'Film my set' else 'Quick spot' end $$;
revoke execute on function private.kind_name(text) from public, anon, authenticated;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.ask_spot(uuid,text,double precision,double precision,text)'::regprocedure);
  b := regexp_replace(f, 'p_top text DEFAULT NULL::text\)', 'p_top text DEFAULT NULL::text, p_kind text DEFAULT ''spot''::text)');
  if b = f then raise exception 'ask 1'; end if; f := b;
  b := replace(f, '(gym_id, spotter_id, lifter_id, place) values (p.gym_id, p_spotter, p.id, p_place)', '(gym_id, spotter_id, lifter_id, place, kind) values (p.gym_id, p_spotter, p.id, p_place, case when p_kind in (''turns'', ''form'', ''film'') then p_kind else ''spot'' end)');
  if b = f then raise exception 'ask 2'; end if;
  f := b;
  b := replace(f, 'if not private.spots_open(p.gym_id) then', 'if p_kind = ''film'' and not (select g.film from public.gyms g where g.id = p.gym_id) then raise exception ''film_off''; end if;
  if not private.spots_open(p.gym_id) then');
  if b = f then raise exception 'ask 3'; end if;
  -- One version only, so an app that doesn't send the kind yet still finds it.
  drop function public.ask_spot(uuid, text, double precision, double precision, text);
  execute b;
  revoke execute on function public.ask_spot(uuid, text, double precision, double precision, text, text) from public, anon;
  grant execute on function public.ask_spot(uuid, text, double precision, double precision, text, text) to authenticated;

  f := pg_get_functiondef('private.on_spot()'::regprocedure);
  b := replace(f, 'new.place || ''. Tap to answer.''', 'private.kind_name(new.kind) || '', '' || new.place || ''. Tap to answer.''');
  if b = f then raise exception 'push'; end if; execute b;

  f := pg_get_functiondef('public.my_home()'::regprocedure);
  b := replace(f, '''place'', s.place, ''status''', '''place'', s.place, ''kind'', s.kind, ''status''');
  if b = f then raise exception 'home'; end if; execute b;

  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''really'', true,', '''really'', true, ''kinds'', case when v_gym.film then ''["spot","turns","form","film"]''::jsonb else ''["spot","turns","form"]''::jsonb end,');
  if b = f then raise exception 'state'; end if; execute b;

  -- Taking turns lasts longer than one set.
  f := pg_get_functiondef('private.finish_met()'::regprocedure);
  b := replace(f, 'now() - interval ''15 minutes''', 'now() - case when kind = ''turns'' then interval ''30 minutes'' else interval ''15 minutes'' end');
  if b = f then raise exception 'finish'; end if; execute b;

  -- What people ask for, per gym. A spot added with a code has no kind.
  f := pg_get_functiondef('public.owner_gym(uuid)'::regprocedure);
  b := replace(f, '''places'', coalesce(', '''kinds'', (select jsonb_build_object(''spot'', count(*) filter (where s.kind = ''spot''), ''turns'', count(*) filter (where s.kind = ''turns''), ''form'', count(*) filter (where s.kind = ''form''), ''film'', count(*) filter (where s.kind = ''film'')) from public.spots s where s.gym_id = g.id and s.status = ''done'' and s.place <> ''Somewhere else''), ''film'', g.film,
    ''places'', coalesce(');
  if b = f then raise exception 'gym'; end if; execute b;

  f := pg_get_functiondef('public.owner_export(uuid)'::regprocedure);
  b := replace(f, '''where'', s.place,', '''where'', s.place, ''kind'', private.kind_name(s.kind),');
  if b = f then raise exception 'export'; end if; execute b;
end $do$;

create function public.owner_film(p_gym uuid, p_on boolean) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  update public.gyms set film = coalesce(p_on, true) where id = p_gym;
  if not found then raise exception 'not_found'; end if;
  perform private.pulse(p_gym);
  perform private.note(case when p_on then 'Turned on Film my set at' else 'Turned off Film my set at' end, (select name from public.gyms where id = p_gym));
end $$;
revoke execute on function public.owner_film(uuid, boolean) from public, anon;
grant execute on function public.owner_film(uuid, boolean) to authenticated;
