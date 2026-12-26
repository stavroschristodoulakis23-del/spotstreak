-- Going back from the photo step to correct the gym, the name or the year. Only while the photo is still missing.
create function public.fix_start(p_name text, p_gym uuid, p_born integer) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles;
begin
  select * into p from public.profiles where id = auth.uid() for update;
  if p.id is null then raise exception 'no_profile'; end if;
  if private.ban_of(p.id) is not null then raise exception 'account_closed'; end if;
  if p.photo_path is not null or p.founder_no is not null or exists (select 1 from public.spots where p.id in (spotter_id, lifter_id)) or exists (select 1 from private.captains where user_id = p.id) then raise exception 'already_in'; end if;
  if p_born is null or p_born < 1920 or extract(year from now())::int - p_born < 18 then raise exception 'adults_only'; end if;
  if not exists (select 1 from public.gyms where id = p_gym and open) then raise exception 'gym_not_open'; end if;
  if p_gym <> p.gym_id then
    update private.spot_codes set user_id = null, taken_at = null where user_id = p.id;
    update public.profiles set gym_id = p_gym, week_start = private.monday(p_gym), first_week = private.monday(p_gym),
      invited_by = (select i.id from public.profiles i where i.id = p.invited_by and i.gym_id = p_gym) where id = p.id;
    perform private.pulse(p.gym_id);
  end if;
  update public.profiles set name = btrim(p_name), born = p_born where id = p.id;
  perform private.pulse(p_gym);
end $$;
revoke execute on function public.fix_start(text, uuid, integer) from public, anon;
grant execute on function public.fix_start(text, uuid, integer) to authenticated;
