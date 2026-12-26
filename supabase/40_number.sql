-- Your number is your real place in the gym: an account that was deleted at the end doesn't leave a hole.
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.set_photo(text,boolean)'::regprocedure);
  b := replace(f, 'with x as (update public.gyms g set founders = founders + 1 where g.id = (select gym_id from public.profiles where id = auth.uid()) returning founders) update public.profiles p set founder_no = x.founders from x where p.id = auth.uid();',
    'perform 1 from public.gyms g where g.id = (select gym_id from public.profiles where id = auth.uid()) for no key update;
    update public.profiles p set founder_no = coalesce((select max(m.founder_no) from public.profiles m where m.gym_id = p.gym_id), 0) + 1 where p.id = auth.uid();');
  if b = f then raise exception 'number'; end if; execute b;
end $do$;
alter table public.gyms drop column founders;
