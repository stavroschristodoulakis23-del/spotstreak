-- The countdown needs the exact moment; the coupon needs a real shop (perk) and one friend who joined with a photo.
alter table public.gyms add column perk jsonb check (perk is null or (perk ? 'name' and perk ? 'pct'));
create or replace function private.opens(p_gym uuid) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('in_days', o::date - t::date, 'dow', extract(isodow from o)::int, 'at', to_char(o, 'HH24:MI'), 'date', to_char(o, 'FMDD Mon'), 'left', ceil(extract(epoch from g.opens_at - now()))::int)
  from public.gyms g, lateral (select g.opens_at at time zone g.tz as o, now() at time zone g.tz as t) x where g.id = p_gym and g.opens_at > now() $$;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, 'where m.invited_by = p.id)', 'where m.invited_by = p.id and m.photo_path is not null)');
  if b = f then raise exception 'invited not changed'; end if; f := b;
  b := replace(f, '''gym_id'', p.gym_id,', '''perk'', v_gym.perk, ''gym_id'', p.gym_id,');
  if b = f then raise exception 'perk not added'; end if; execute b;
end $do$;
