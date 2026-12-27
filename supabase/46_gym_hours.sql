-- The app knows when spots are on: the week ends on the last day with spots, and a Captain picks hours inside them.
drop policy "open gyms" on public.gyms;
create policy "open gyms" on public.gyms for select to authenticated using (open and not test);
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''spots_open'', can,', '''spots_open'', can, ''hours'', case when v_gym.spot_from is not null then jsonb_build_object(''from'', to_char(v_gym.spot_from, ''HH24:MI''), ''to'', to_char(v_gym.spot_to, ''HH24:MI''), ''days'', v_gym.spot_days) end,');
  if b = f then raise exception 'state'; end if; execute b;
  f := pg_get_functiondef('public.captain_hours(text,text)'::regprocedure);
  b := replace(f, 'p_from >= p_to then raise', 'p_from >= p_to or exists (select 1 from public.gyms g where g.id = p.gym_id and g.spot_from is not null and (p_from::time < g.spot_from or p_to::time > g.spot_to)) then raise');
  if b = f then raise exception 'hours'; end if; execute b;
end $do$;
