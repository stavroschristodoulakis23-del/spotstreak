-- One missed week every 8 weeks is forgiven: streak and discount stay. It is spent only when exactly one week was missed and there is something to protect.
alter table public.profiles add column week_off date;
create or replace function private.roll_week(p_user uuid) returns void language plpgsql set search_path = '' as $$
declare p public.profiles; g public.gyms; cur date; missed int; off date;
begin
  select * into p from public.profiles where id = p_user for update;
  if p.id is null then return; end if;
  select * into g from public.gyms where id = p.gym_id;
  cur := private.monday(p.gym_id);
  if g.opens_at is null or g.opens_at > now() or p.week_start < date_trunc('week', g.opens_at at time zone g.tz)::date then
    update public.profiles set week_start = cur, first_week = cur where id = p_user and (week_start, first_week) is distinct from (cur, cur);
    return;
  end if;
  if p.week_start >= cur then return; end if;
  missed := (cur - p.week_start) / 7 - (private.week_count(p_user) >= 2)::int;
  off := p.week_off;
  if missed = 1 and (p.streak > 0 or p.discount > 0) and (off is null or cur - off >= 56) then missed := 0; off := cur; end if;
  update public.profiles set week_start = cur, week_off = off,
    streak = case when missed > 0 then 0 else streak end,
    discount = greatest(0, discount - 5 * least(missed, 4)) where id = p_user;
end $$;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''perk'', v_gym.perk,', '''perk'', v_gym.perk, ''week_off'', case when p.week_off is not null then jsonb_build_object(''now'', p.week_off = p.week_start, ''back'', case when p.week_start - p.week_off < 56 then to_char(p.week_off + 56, ''FMDD Mon'') end) end,');
  if b = f then raise exception 'week_off not added'; end if; execute b;
end $do$;
