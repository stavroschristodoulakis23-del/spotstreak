-- The long goal: 40 finished weeks within a year and the gym gives free months. Only at gyms that agreed to it.
alter table public.gyms add column free_months int not null default 0 check (free_months between 0 and 3);
create table private.free_claims (id uuid primary key default gen_random_uuid(), user_id uuid references public.profiles on delete set null, gym_id uuid references public.gyms on delete set null, months int not null check (months between 1 and 3),
  from_week date not null, won_at timestamptz not null default now(), given_at timestamptz);
create index on private.free_claims (user_id); create index on private.free_claims (gym_id);
alter table private.free_claims enable row level security;
revoke all on private.free_claims from public, anon, authenticated;

create function private.need_weeks() returns int language sql immutable set search_path = '' as $$ select 40 $$;
-- Finished weeks since a day. The free first spot counts, as it does everywhere else.
create function private.finished(p public.profiles, p_from date) returns table (w date) language sql stable set search_path = '' as $$
  select x.week_start from public.week_partners x where x.user_id = p.id and x.week_start >= p_from group by x.week_start having count(*) + (x.week_start = p.first_week)::int >= 2 $$;
-- The last 52 weeks. After a win the next year starts a year after the first of the weeks that won.
create function private.goal_from(p public.profiles) returns date language sql stable set search_path = '' as $$
  select greatest(private.monday(p.gym_id) - 357, (select max(c.from_week) + 364 from private.free_claims c where c.user_id = p.id)) $$;

create function private.goal_check(p_user uuid) returns void language plpgsql set search_path = '' as $$
declare p public.profiles; g public.gyms; f date; first_w date; n int;
begin
  select * into p from public.profiles where id = p_user for update;
  select * into g from public.gyms where id = p.gym_id;
  if p.id is null or g.free_months = 0 then return; end if;
  f := private.goal_from(p);
  if f > private.monday(p.gym_id) then return; end if;
  select count(*), min(w) into n, first_w from private.finished(p, f);
  if n < private.need_weeks() then return; end if;
  insert into private.free_claims (user_id, gym_id, months, from_week) values (p.id, p.gym_id, g.free_months, first_w);
  perform private.notify(p.id, 'You did it: ' || case g.free_months when 1 then '1 free month' else g.free_months || ' free months' end, 'Show it at the front desk of ' || g.name || '.', 'goal', 604800);
end $$;
-- A spot was taken back. If the weeks are no longer enough and the gym has not given anything yet, the win goes too.
create function private.goal_undo(p_user uuid) returns void language plpgsql set search_path = '' as $$
declare p public.profiles;
begin
  select * into p from public.profiles where id = p_user;
  delete from private.free_claims c where c.user_id = p_user and c.given_at is null and (select count(*) from private.finished(p, c.from_week) where w < c.from_week + 364) < private.need_weeks();
end $$;

create function private.goal_state(p public.profiles) returns jsonb language sql stable set search_path = '' as $$
  select case when g.free_months > 0 or c.id is not null then jsonb_build_object('months', g.free_months, 'need', private.need_weeks(), 'weeks', least(private.need_weeks(), (select count(*) from private.finished(p, private.goal_from(p)))),
    'won', case when c.id is not null then jsonb_build_object('id', c.id, 'months', c.months, 'gym', cg.name) end,
    'next', case when private.goal_from(p) > private.monday(p.gym_id) then to_char(private.goal_from(p), 'FMDD Mon YYYY') end) end
  from public.gyms g left join lateral (select * from private.free_claims x where x.user_id = p.id and x.given_at is null order by x.won_at limit 1) c on true left join public.gyms cg on cg.id = c.gym_id where g.id = p.gym_id $$;

-- The front desk gives the months and taps on the member's phone.
create function public.free_given(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  update private.free_claims set given_at = now() where id = p_id and user_id = p.id and given_at is null;
  if not found then raise exception 'not_found'; end if;
end $$;

create function public.owner_free(p_gym uuid, p_months int) returns void language plpgsql security definer set search_path = '' as $$
declare u uuid;
begin
  perform private.only_owner();
  update public.gyms set free_months = p_months where id = p_gym;
  if not found then raise exception 'not_found'; end if;
  if p_months > 0 then for u in select id from public.profiles where gym_id = p_gym order by id loop perform private.goal_check(u); end loop; end if;
  perform private.pulse(p_gym);
  perform private.note('Set the free months of', (select name from public.gyms where id = p_gym) || ' to ' || p_months);
end $$;
-- Tapped by mistake: it goes back to the member.
create function public.owner_free_back(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare c private.free_claims;
begin
  perform private.only_owner();
  update private.free_claims set given_at = null where id = p_id and given_at is not null and user_id is not null returning * into c;
  if c.id is null then raise exception 'not_found'; end if;
  perform private.pulse((select gym_id from public.profiles where id = c.user_id));
  perform private.note('Put back the free months of', (select name from public.profiles where id = c.user_id));
end $$;

do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('private.counts(uuid,uuid)'::regprocedure);
  b := replace(f, 'gift = true where id = p_user;', 'gift = true where id = p_user;
    perform private.goal_check(p_user);');
  if b = f then raise exception 'counts'; end if; execute b;
  f := pg_get_functiondef('private.uncount(uuid,uuid,date,uuid)'::regprocedure);
  b := replace(f, 'gift = gift and week_start <> p_week where id = p_user;', 'gift = gift and week_start <> p_week where id = p_user;
    perform private.goal_undo(p_user);');
  if b = f then raise exception 'uncount'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''perk'', v_gym.perk,', '''perk'', v_gym.perk, ''goal'', private.goal_state(p),');
  if b = f then raise exception 'my_state'; end if; execute b;
  f := pg_get_functiondef('public.owner_gym(uuid)'::regprocedure);
  b := replace(f, '''asked'', private.asked(g.id),', '''asked'', private.asked(g.id), ''free'', jsonb_build_object(''months'', g.free_months, ''list'', coalesce((select jsonb_agg(jsonb_build_object(''id'', q.id, ''who'', q.user_id, ''name'', q.name, ''months'', q.months, ''won'', to_char(q.won_at at time zone g.tz, ''FMDD Mon YYYY''), ''given'', to_char(q.given_at at time zone g.tz, ''FMDD Mon YYYY'')) order by q.given_at is not null, q.won_at desc)
      from (select c.*, u.name from private.free_claims c left join public.profiles u on u.id = c.user_id where c.gym_id = g.id order by c.given_at is not null, c.won_at desc limit 100) q), ''[]'')),');
  if b = f then raise exception 'owner_gym'; end if; execute b;
  f := pg_get_functiondef('public.owner_export(uuid)'::regprocedure);
  b := replace(f, '''boosts'', jsonb_build_object(', '''free months'', coalesce((select jsonb_agg(jsonb_build_object(''months'', c.months, ''earned'', c.won_at, ''given'', c.given_at) order by c.won_at) from private.free_claims c where c.user_id = p.id), ''[]''), ''boosts'', jsonb_build_object(');
  if b = f then raise exception 'owner_export'; end if; execute b;
end $do$;

revoke execute on function private.need_weeks(), private.finished(public.profiles, date), private.goal_from(public.profiles), private.goal_check(uuid), private.goal_undo(uuid), private.goal_state(public.profiles) from public, anon, authenticated;
revoke execute on function public.free_given(uuid), public.owner_free(uuid, int), public.owner_free_back(uuid) from public, anon, authenticated;
grant execute on function public.free_given(uuid), public.owner_free(uuid, int), public.owner_free_back(uuid) to authenticated;
