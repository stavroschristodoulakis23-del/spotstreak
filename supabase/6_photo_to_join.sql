-- A member counts once their face is in. The photo is the last step of joining.
do $do$
declare f text; b text; a text := 'where m.gym_id = p.gym_id)'; c text := 'where m.gym_id = g.id)';
begin
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, a, 'where m.gym_id = p.gym_id and m.photo_path is not null)');
  if b = f then raise exception 'my_state not changed'; end if; execute b;
  f := pg_get_functiondef('public.gym_list(text)'::regprocedure);
  b := replace(f, c, 'where m.gym_id = g.id and m.photo_path is not null)');
  if b = f then raise exception 'gym_list not changed'; end if; execute b;
end $do$;
create or replace function public.set_photo(p_path text) returns void language plpgsql security definer set search_path = '' as $$
begin
  if split_part(p_path, '/', 1) <> auth.uid()::text or not exists (select 1 from storage.objects where bucket_id = 'faces' and name = p_path)
    then raise exception 'photo_not_found'; end if;
  update public.profiles set photo_path = p_path where id = auth.uid();
  perform private.pulse((select gym_id from public.profiles where id = auth.uid()));
end $$;
