-- Year of birth replaces the "I'm 18" tick. Used only to keep the app for adults; nobody else sees it.
alter table public.profiles add column born int check (born between 1920 and 2100);
create function public.create_profile(p_name text, p_gym uuid, p_adult boolean, p_born int, p_code text default null) returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if p_adult is not true or p_born is null or p_born < 1920 or extract(year from now())::int - p_born < 18 then raise exception 'adults_only'; end if;
  if not exists (select 1 from public.gyms where id = p_gym and open) then raise exception 'gym_not_open'; end if;
  insert into public.profiles (id, name, gym_id, adult_confirmed_at, week_start, first_week, born, invited_by)
    values (auth.uid(), btrim(p_name), p_gym, now(), private.monday(p_gym), private.monday(p_gym), p_born,
      (select i.id from public.profiles i where i.invite_code = p_code and i.gym_id = p_gym and i.id <> auth.uid()));
  perform private.pulse(p_gym);
end $$;
revoke execute on function public.create_profile(text, uuid, boolean, int, text) from public, anon, authenticated;
grant execute on function public.create_profile(text, uuid, boolean, int, text) to authenticated;
revoke execute on function public.create_profile(text, uuid, boolean, text, text) from authenticated;
