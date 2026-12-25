-- "Change someone's life": every 4 finished weeks a member earns one free workout to give to someone who was never a member. Only at gyms that agreed. It takes the place of "give +5%".
alter table public.gyms add column guest boolean not null default false;
alter table public.profiles add column guest_weeks int not null default 0 check (guest_weeks between 0 and 4);
create table private.guests (code text primary key default substr(replace(gen_random_uuid()::text, '-', ''), 1, 16), from_id uuid references public.profiles on delete set null, gym_id uuid not null references public.gyms on delete cascade,
  earned_at timestamptz not null default now(), sent_at timestamptz, came_at timestamptz, joined_id uuid references public.profiles on delete set null, joined_at timestamptz);
create index on private.guests (from_id); create index on private.guests (gym_id); create index on private.guests (joined_id);
alter table private.guests enable row level security;
revoke all on private.guests from public, anon, authenticated;
revoke execute on function public.give_boost(uuid) from authenticated;

-- At 4 weeks the invitation comes. One at a time: a sent one that nobody used gives its place to the new one.
create function private.guest_earn(p_user uuid) returns void language plpgsql set search_path = '' as $$
declare p public.profiles;
begin
  select * into p from public.profiles where id = p_user for update;
  if p.guest_weeks < 4 or not exists (select 1 from public.gyms g where g.id = p.gym_id and g.guest) or exists (select 1 from private.guests x where x.from_id = p_user and x.gym_id = p.gym_id and x.sent_at is null and x.came_at is null) then return; end if;
  delete from private.guests x where x.from_id = p_user and x.came_at is null;
  insert into private.guests (from_id, gym_id) values (p_user, p.gym_id);
  update public.profiles set guest_weeks = 0 where id = p_user;
  perform private.notify(p_user, 'You earned it', 'One free workout, for someone who needs it. Choose wisely.', 'guest', 604800);
end $$;
-- Weeks wait while an invitation is still in your hands.
create function private.guest_week(p_user uuid) returns void language plpgsql set search_path = '' as $$
begin
  update public.profiles p set guest_weeks = guest_weeks + 1 where id = p_user and guest_weeks < 4 and not exists (select 1 from private.guests x where x.from_id = p_user and x.gym_id = p.gym_id and x.sent_at is null and x.came_at is null);
  perform private.guest_earn(p_user);
end $$;
create function private.guest_back(p_user uuid) returns void language plpgsql set search_path = '' as $$
begin
  update public.profiles set guest_weeks = guest_weeks - 1 where id = p_user and guest_weeks > 0;
  if found then return; end if;
  delete from private.guests where from_id = p_user and sent_at is null and came_at is null and earned_at > now() - interval '14 days';
  if found then update public.profiles set guest_weeks = 3 where id = p_user; end if;
end $$;

create function private.guest_ok(x private.guests) returns boolean language sql stable set search_path = '' as $$
  select x.from_id is not null and private.ban_of(x.from_id) is null and exists (select 1 from public.gyms g where g.id = x.gym_id and g.guest) $$;
create function public.guest_sent(p_code text) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  update private.guests set sent_at = coalesce(sent_at, now()) where code = p_code and from_id = p.id and came_at is null;
  if not found then raise exception 'not_found'; end if;
end $$;
-- What the guest sees, without an account: who chose them and where. After the workout, the link to join.
create function public.guest_pass(p_code text) returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('from', p.name, 'gym', g.name, 'came', x.came_at is not null, 'join', case when x.came_at is not null then p.invite_code end)
  from private.guests x join public.profiles p on p.id = x.from_id join public.gyms g on g.id = x.gym_id where x.code = p_code and private.guest_ok(x) and (x.came_at is null or x.came_at > now() - interval '60 days') $$;
-- The front desk taps on the guest's phone.
create function public.guest_came(p_code text) returns text language plpgsql security definer set search_path = '' as $$
declare x private.guests;
begin
  select * into x from private.guests where code = p_code for update;
  if x.code is null or not private.guest_ok(x) then return 'gone'; end if;
  if x.came_at is not null then return 'used'; end if;
  update private.guests set came_at = now(), sent_at = coalesce(sent_at, now()) where code = p_code;
  perform private.notify(x.from_id, 'They came', 'You made that happen. Show them around.', 'guest', 21600);
  perform private.pulse(x.gym_id);
  return 'ok';
end $$;
-- The guest became a member, by any link or code of the one who brought them.
create function private.guest_joined(p_new public.profiles) returns boolean language plpgsql set search_path = '' as $$
begin
  update private.guests set joined_id = p_new.id, joined_at = now() where code = (select x.code from private.guests x where x.from_id = p_new.invited_by and x.gym_id = p_new.gym_id and x.came_at > now() - interval '60 days' and x.joined_at is null order by x.came_at desc limit 1);
  return found;
end $$;
create or replace function private.on_join() returns trigger language plpgsql security definer set search_path = '' as $$
declare v_spot boolean := private.add_done(new); v_guest boolean := private.guest_joined(new);
begin
  if v_guest then
    perform private.notify(new.invited_by, new.name || ' joined', 'You started it.', 'friend', 86400);
    return null;
  end if;
  if v_spot then
    perform private.notify(new.invited_by, new.name || ' is in', case when exists (select 1 from public.week_partners w join public.profiles p on p.id = w.user_id and p.week_start = w.week_start where w.user_id = new.invited_by and w.partner_id = new.id)
      then 'Your spot counts for both of you.' else 'Their first spot is with you.' end, 'friend', 86400);
    return null;
  end if;
  perform private.notify(new.invited_by, new.name || ' is in', case when exists (select 1 from public.gyms g where g.id = new.gym_id and g.perk is not null and private.phase(g.id) <> 'open')
    and (select count(*) from public.profiles where invited_by = new.invited_by and photo_path is not null) = 1 then 'Your coupon is unlocked.' else 'They joined with your link.' end, 'friend', 86400);
  return null;
end $$;

create function private.guest_state(p public.profiles) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('need', 4, 'weeks', p.guest_weeks,
    'have', (select jsonb_build_object('code', x.code, 'sent', x.sent_at is not null) from private.guests x where x.from_id = p.id and x.gym_id = p.gym_id and x.came_at is null order by x.earned_at desc limit 1),
    'came', (select extract(epoch from max(x.came_at))::bigint from private.guests x where x.from_id = p.id and x.came_at > now() - interval '3 days'))
  from public.gyms g where g.id = p.gym_id and g.guest $$;

create function public.owner_guest(p_gym uuid, p_on boolean) returns void language plpgsql security definer set search_path = '' as $$
declare u uuid;
begin
  perform private.only_owner();
  update public.gyms set guest = coalesce(p_on, false) where id = p_gym;
  if not found then raise exception 'not_found'; end if;
  if p_on then for u in select id from public.profiles where gym_id = p_gym and guest_weeks >= 4 order by id loop perform private.guest_earn(u); end loop; end if;
  perform private.pulse(p_gym);
  perform private.note(case when p_on then 'Turned on the free workouts of' else 'Turned off the free workouts of' end, (select name from public.gyms where id = p_gym));
end $$;

do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('private.counts(uuid,uuid)'::regprocedure);
  b := replace(f, 'perform private.goal_check(p_user);', 'perform private.goal_check(p_user);
    perform private.guest_week(p_user);');
  if b = f then raise exception 'counts'; end if; execute b;
  f := pg_get_functiondef('private.uncount(uuid,uuid,date,uuid)'::regprocedure);
  b := replace(f, 'perform private.goal_undo(p_user);', 'perform private.goal_undo(p_user);
    perform private.guest_back(p_user);');
  if b = f then raise exception 'uncount'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''goal'', private.goal_state(p),', '''goal'', private.goal_state(p), ''guest'', private.guest_state(p),');
  if b = f then raise exception 'my_state'; end if; execute b;
  f := pg_get_functiondef('public.owner_gym(uuid)'::regprocedure);
  b := replace(f, '''asked'', private.asked(g.id),', '''asked'', private.asked(g.id), ''guest'', jsonb_build_object(''on'', g.guest, ''sent'', (select count(*) from private.guests x where x.gym_id = g.id and x.sent_at is not null), ''came'', (select count(*) from private.guests x where x.gym_id = g.id and x.came_at is not null), ''joined'', (select count(*) from private.guests x where x.gym_id = g.id and x.joined_at is not null),
      ''list'', coalesce((select jsonb_agg(jsonb_build_object(''from'', q.a, ''day'', to_char(q.came_at at time zone g.tz, ''FMDD Mon YYYY''), ''joined'', q.joined_at is not null, ''name'', q.b) order by q.came_at desc) from (select x.*, a.name a, b.name b from private.guests x left join public.profiles a on a.id = x.from_id left join public.profiles b on b.id = x.joined_id where x.gym_id = g.id and x.came_at is not null order by x.came_at desc limit 30) q), ''[]'')),');
  if b = f then raise exception 'owner_gym'; end if; execute b;
  f := pg_get_functiondef('public.owner_export(uuid)'::regprocedure);
  b := replace(f, '''boosts'', jsonb_build_object(', '''free workouts you gave'', coalesce((select jsonb_agg(jsonb_build_object(''earned'', x.earned_at, ''sent'', x.sent_at, ''used'', x.came_at) order by x.earned_at) from private.guests x where x.from_id = p.id), ''[]''), ''boosts'', jsonb_build_object(');
  if b = f then raise exception 'owner_export'; end if; execute b;
end $do$;

revoke execute on function private.guest_earn(uuid), private.guest_week(uuid), private.guest_back(uuid), private.guest_ok(private.guests), private.guest_joined(public.profiles), private.guest_state(public.profiles) from public, anon, authenticated;
revoke execute on function public.guest_sent(text), public.guest_pass(text), public.guest_came(text), public.owner_guest(uuid, boolean) from public, anon, authenticated;
grant execute on function public.guest_sent(text), public.owner_guest(uuid, boolean), public.guest_pass(text), public.guest_came(text) to authenticated;
grant execute on function public.guest_pass(text), public.guest_came(text) to anon;
