-- "Add your spotter": a code for one person, for 24 hours, opened at the gym. When someone new joins with it and adds a photo, the spot counts for both.
create table private.spot_codes (code text primary key default substr(replace(gen_random_uuid()::text, '-', ''), 1, 12), from_id uuid not null references public.profiles on delete cascade, gym_id uuid not null references public.gyms on delete cascade,
  created_at timestamptz not null default now(), user_id uuid unique references public.profiles on delete set null, taken_at timestamptz, done_at timestamptz);
create index on private.spot_codes (from_id); create index on private.spot_codes (gym_id);
alter table private.spot_codes enable row level security;
revoke all on private.spot_codes from public, anon, authenticated;
-- My face on the record card of someone I spotted: only if I say so.
alter table public.profiles add column card_photo boolean not null default false;
create function public.set_card_photo(p_on boolean) returns void language sql security definer set search_path = '' as $$ update public.profiles set card_photo = coalesce(p_on, false) where id = auth.uid() $$;

create function private.code_open(c private.spot_codes) returns boolean language sql stable set search_path = '' as $$
  select c.taken_at is null and c.created_at > now() - interval '24 hours' and private.phase(c.gym_id) = 'open' and private.ban_of(c.from_id) is null and exists (select 1 from public.profiles p where p.id = c.from_id and p.gym_id = c.gym_id) $$;
-- One such spot per week.
create function private.added(p public.profiles) returns boolean language sql stable set search_path = '' as $$
  select exists (select 1 from private.spot_codes c join public.gyms g on g.id = c.gym_id where c.from_id = p.id and date_trunc('week', c.done_at at time zone g.tz)::date = private.monday(p.gym_id)) $$;
-- Someone who joined with my code and still needs a photo.
create function private.adding(p public.profiles) returns text language sql stable set search_path = '' as $$
  select m.name from private.spot_codes c join public.profiles m on m.id = c.user_id where c.from_id = p.id and c.done_at is null and c.taken_at > now() - interval '24 hours' and m.photo_path is null and m.gym_id = c.gym_id order by c.taken_at desc limit 1 $$;

create function public.spot_code(p_lat double precision, p_lng double precision) returns jsonb language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me(); v text; w text;
begin
  if p.photo_path is null then raise exception 'photo_needed'; end if;
  if not private.spots_open(p.gym_id) then raise exception 'closed_now'; end if;
  if not private.at_gym(p.gym_id, p_lat, p_lng) then raise exception 'not_at_gym'; end if;
  perform 1 from public.profiles where id = p.id for update;
  if private.added(p) then return jsonb_build_object('used', true); end if;
  w := private.adding(p);
  if w is not null then return jsonb_build_object('wait', w); end if;
  select c.code into v from private.spot_codes c where c.from_id = p.id and c.gym_id = p.gym_id and c.taken_at is null and c.created_at > now() - interval '12 hours' order by c.created_at desc limit 1;
  if v is null then insert into private.spot_codes (from_id, gym_id) values (p.id, p.gym_id) returning code into v; end if;
  return jsonb_build_object('code', v);
end $$;
-- What someone sees before signing in: a first name, and only with a code that still works.
create function public.spot_from(p_code text) returns text language sql stable security definer set search_path = '' as $$
  select p.name from private.spot_codes c join public.profiles p on p.id = c.from_id where c.code = p_code and private.code_open(c) $$;

create or replace function public.create_profile(p_name text, p_gym uuid, p_adult boolean, p_born int, p_code text default null) returns void language plpgsql security definer set search_path = '' as $$
declare c private.spot_codes;
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if p_adult is not true or p_born is null or p_born < 1920 or extract(year from now())::int - p_born < 18 then raise exception 'adults_only'; end if;
  if not exists (select 1 from public.gyms where id = p_gym and open) then raise exception 'gym_not_open'; end if;
  select * into c from private.spot_codes where code = p_code for update;
  insert into public.profiles (id, name, gym_id, adult_confirmed_at, week_start, first_week, born, invited_by)
    values (auth.uid(), btrim(p_name), p_gym, now(), private.monday(p_gym), private.monday(p_gym), p_born,
      (select i.id from public.profiles i where (i.invite_code = p_code or i.id = c.from_id) and i.gym_id = p_gym and i.id <> auth.uid() limit 1));
  if c.gym_id = p_gym and private.code_open(c) then update private.spot_codes set user_id = auth.uid(), taken_at = now() where code = c.code; end if;
  perform private.pulse(p_gym);
end $$;

-- The new member's photo is in: the spot is written down. It takes the place of the free first one, so they start at 1 of 2.
create function private.add_done(p_new public.profiles) returns boolean language plpgsql set search_path = '' as $$
declare c private.spot_codes; f public.profiles;
begin
  select * into c from private.spot_codes where user_id = p_new.id and done_at is null and taken_at > now() - interval '24 hours' for update;
  if c.code is null then return false; end if;
  perform 1 from public.profiles where id in (c.from_id, p_new.id) order by id for update;
  select * into f from public.profiles where id = c.from_id;
  if f.gym_id <> c.gym_id or p_new.gym_id <> c.gym_id or private.phase(c.gym_id) <> 'open' or private.ban_of(f.id) is not null or private.is_blocked(f.id, p_new.id) or private.added(f) then return false; end if;
  perform private.roll_week(f.id); perform private.roll_week(p_new.id);
  update private.spot_codes set done_at = now() where code = c.code;
  insert into public.spots (gym_id, spotter_id, lifter_id, place, status, spotter_ok, lifter_ok, accepted_at, done_at) values (c.gym_id, p_new.id, f.id, 'Somewhere else', 'done', true, true, c.created_at, now());
  update public.profiles set first_week = first_week - 7 where id = p_new.id and first_week = week_start;
  perform private.counts(f.id, p_new.id); perform private.counts(p_new.id, f.id);
  return true;
end $$;
create or replace function private.on_join() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if private.add_done(new) then
    perform private.notify(new.invited_by, new.name || ' is in', case when exists (select 1 from public.week_partners w join public.profiles p on p.id = w.user_id and p.week_start = w.week_start where w.user_id = new.invited_by and w.partner_id = new.id)
      then 'Your spot counts for both of you.' else 'Their first spot is with you.' end, 'friend', 86400);
    return null;
  end if;
  perform private.notify(new.invited_by, new.name || ' is in', case when exists (select 1 from public.gyms g where g.id = new.gym_id and g.perk is not null and private.phase(g.id) <> 'open')
    and (select count(*) from public.profiles where invited_by = new.invited_by and photo_path is not null) = 1 then 'Your coupon is unlocked.' else 'They joined with your link.' end, 'friend', 86400);
  return null;
end $$;

do $do$
declare f text; b text;
begin
  -- A spot that is born finished asks nobody.
  f := pg_get_functiondef('private.on_spot()'::regprocedure);
  b := replace(f, 'if tg_op = ''INSERT'' then', 'if tg_op = ''INSERT'' and new.status = ''done'' then return null; elsif tg_op = ''INSERT'' then');
  if b = f then raise exception 'on_spot'; end if; execute b;
  f := pg_get_functiondef('public.gym_list(text)'::regprocedure);
  b := replace(f, 'from public.profiles i where i.invite_code = p_code)', 'from public.profiles i where i.invite_code = p_code union all select jsonb_build_object(''name'', i.name, ''gym'', c.gym_id, ''spot'', private.code_open(c)) from private.spot_codes c join public.profiles i on i.id = c.from_id where c.code = p_code limit 1)');
  if b = f then raise exception 'gym_list'; end if; execute b;
  f := pg_get_functiondef('private.person(uuid,uuid)'::regprocedure);
  b := replace(f, '''photo'', o.photo_path,', '''photo'', o.photo_path, ''card'', o.card_photo,');
  if b = f then raise exception 'person'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''perk'', v_gym.perk,', '''perk'', v_gym.perk, ''card'', p.card_photo, ''added'', private.added(p), ''adding'', private.adding(p), ''newin'', (select jsonb_build_object(''id'', extract(epoch from c.done_at)::bigint, ''who'', c.user_id) from private.spot_codes c where c.from_id = p.id and c.user_id is not null and c.done_at > now() - interval ''2 days'' order by c.done_at desc limit 1),');
  if b = f then raise exception 'my_state'; end if; execute b;
  f := pg_get_functiondef('private.tidy()'::regprocedure);
  b := replace(f, 'delete from private.shop_tries', 'delete from private.spot_codes where created_at < now() - interval ''60 days'' or (taken_at is null and created_at < now() - interval ''2 days''); delete from private.shop_tries');
  if b = f then raise exception 'tidy'; end if; execute b;
  -- How many joined this way, for the owner.
  f := pg_get_functiondef('public.owner_overview()'::regprocedure);
  b := replace(f, '''joins'', private.joins(),', '''joins'', private.joins(), ''scans'', (select count(*) from private.spot_codes c where c.done_at > now() - interval ''30 days''),');
  if b = f then raise exception 'owner_overview'; end if; execute b;
end $do$;

revoke execute on function private.code_open(private.spot_codes), private.added(public.profiles), private.adding(public.profiles), private.add_done(public.profiles) from public, anon, authenticated;
revoke execute on function public.set_card_photo(boolean), public.spot_code(double precision, double precision), public.spot_from(text) from public, anon, authenticated;
grant execute on function public.set_card_photo(boolean), public.spot_code(double precision, double precision), public.spot_from(text) to authenticated;
grant execute on function public.spot_from(text) to anon;
