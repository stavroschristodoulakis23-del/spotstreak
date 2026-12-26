-- A brand buys spots. Its name shows while someone waits and when the spot is done. One brand at a time.
-- "funded": part of the money helps someone, and the line says how. "powered": only the name.
create table private.funds (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(name) between 2 and 16),
  color text not null default '#e8ff3c' check (color ~ '^#[0-9a-f]{6}$'),
  kind text not null default 'powered' check (kind in ('funded', 'powered')),
  line text not null default '' check (length(line) <= 60),
  bought int not null check (bought between 1 and 10000000),
  done int not null default 0,
  price numeric(12,2) check (price >= 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  ended_at timestamptz
);
create unique index funds_one on private.funds (active) where active;
alter table private.funds enable row level security;
alter table public.spots add column fund_id uuid references private.funds (id) on delete set null;
create index spots_fund on public.spots (fund_id) where fund_id is not null;

create function private.fund_card(p_id uuid) returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('name', f.name, 'color', f.color, 'kind', f.kind, 'line', f.line, 'of', f.bought, 'done', least(f.bought, f.done)) from private.funds f where f.id = p_id $$;
create function private.fund_now() returns uuid language sql stable security definer set search_path = '' as $$
  select f.id from private.funds f where f.active and f.done < f.bought $$;
revoke execute on function private.fund_card(uuid), private.fund_now() from public, anon, authenticated;

create function public.owner_funds() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return coalesce((select jsonb_agg(jsonb_build_object('id', f.id, 'name', f.name, 'color', f.color, 'kind', f.kind, 'line', f.line, 'bought', f.bought, 'price', f.price, 'active', f.active,
    'done', f.done, 'from', to_char(f.created_at at time zone 'Europe/Athens', 'FMDD Mon YYYY'), 'to', to_char(f.ended_at at time zone 'Europe/Athens', 'FMDD Mon YYYY'),
    'people', (select count(distinct u) from public.spots s, unnest(array[s.spotter_id, s.lifter_id]) u where s.fund_id = f.id and s.status = 'done' and u is not null),
    'gyms', (select count(distinct s.gym_id) from public.spots s where s.fund_id = f.id and s.status = 'done'),
    'week', (select count(*) from public.spots s where s.fund_id = f.id and s.status = 'done' and s.done_at > now() - interval '7 days')) order by f.active desc, f.created_at desc) from private.funds f), '[]');
end $$;
create function public.owner_fund_set(p_id uuid, p jsonb) returns uuid language plpgsql security definer set search_path = '' as $$
declare v uuid; b int := (p ->> 'bought')::int;
begin
  perform private.only_owner();
  if length(trim(coalesce(p ->> 'name', ''))) not between 2 and 16 or b is null or b not between 1 and 10000000 or coalesce(p ->> 'color', '') !~ '^#[0-9a-f]{6}$' or length(coalesce(p ->> 'line', '')) > 60
    or p ->> 'kind' = 'funded' and trim(coalesce(p ->> 'line', '')) = '' then raise exception 'bad_fund'; end if;
  if p_id is null then
    update private.funds set active = false, ended_at = now() where active and done >= bought;
    if exists (select 1 from private.funds where active) then raise exception 'fund_running'; end if;
    insert into private.funds (name, color, kind, line, bought, price) values (trim(p ->> 'name'), p ->> 'color', p ->> 'kind', trim(coalesce(p ->> 'line', '')), b, (p ->> 'price')::numeric) returning id into v;
    perform private.note('Started a brand:', trim(p ->> 'name'));
  else
    update private.funds set name = trim(p ->> 'name'), color = p ->> 'color', kind = p ->> 'kind', line = trim(coalesce(p ->> 'line', '')), bought = b, price = (p ->> 'price')::numeric where id = p_id and active returning id into v;
    if v is null then raise exception 'not_found'; end if;
    perform private.note('Changed the brand', trim(p ->> 'name'));
  end if;
  return v;
end $$;
create function public.owner_fund_stop(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare n text;
begin
  perform private.only_owner();
  update private.funds set active = false, ended_at = now() where id = p_id and active returning name into n;
  if n is null then raise exception 'not_found'; end if;
  perform private.note('Stopped the brand', n);
end $$;
revoke execute on function public.owner_funds(), public.owner_fund_set(uuid, jsonb), public.owner_fund_stop(uuid) from public, anon;
grant execute on function public.owner_funds(), public.owner_fund_set(uuid, jsonb), public.owner_fund_stop(uuid) to authenticated;

do $do$
declare f text; b text;
begin
  -- A brand pays for real help: the two met with the number, and the same two count for it once a week.
  select pg_get_functiondef(oid) into f from pg_proc where proname = 'finish_spot' and pronamespace = 'private'::regnamespace;
  b := replace(f, '  perform private.pulse(s.gym_id);', '  if s.met_at is not null and not exists (select 1 from public.spots o where o.fund_id is not null and o.status = ''done'' and o.id <> s.id and o.done_at >= (private.monday(s.gym_id)::timestamp at time zone (select g.tz from public.gyms g where g.id = s.gym_id))
      and least(o.spotter_id, o.lifter_id) = least(s.spotter_id, s.lifter_id) and greatest(o.spotter_id, o.lifter_id) = greatest(s.spotter_id, s.lifter_id)) then
    with x as (update private.funds set done = done + 1 where active and done < bought returning id) update public.spots p set fund_id = x.id from x where p.id = s.id;
  end if;
  perform private.pulse(s.gym_id);');
  if b = f then raise exception 'finish'; end if; execute b;
  -- A spot that is taken back is given back to the brand too.
  select pg_get_functiondef(oid) into f from pg_proc where proname = 'owner_spot_off' and pronamespace = 'public'::regnamespace;
  b := replace(f, 'update public.spots set status = ''cancelled'' where id = p_id;', 'update public.spots set status = ''cancelled'' where id = p_id;
  update private.funds set done = greatest(0, done - 1) where id = s.fund_id;');
  if b = f then raise exception 'off'; end if; execute b;
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, '''kinds'', case', '''fund'', private.fund_card(private.fund_now()), ''funded'', (select jsonb_object_agg(x.id, private.fund_card(x.fund_id)) from public.spots x where x.fund_id is not null and x.status = ''done'' and x.done_at > now() - interval ''1 hour'' and p.id in (x.spotter_id, x.lifter_id)), ''kinds'', case');
  if b = f then raise exception 'state'; end if; execute b;
end $do$;
