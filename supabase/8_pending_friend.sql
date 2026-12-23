-- The friend who signed up through my link but has no photo yet, so I can nudge them.
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''perk'', v_gym.perk,', '''perk'', v_gym.perk, ''pending'', (select m.name from public.profiles m where m.invited_by = p.id and m.photo_path is null order by m.created_at desc limit 1),');
  if b = f then raise exception 'pending not added'; end if; execute b;
end $do$;
