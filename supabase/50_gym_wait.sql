-- "My gym doesn't have one": a gym and an email, without an account. One email goes out when that gym opens.
create table private.gym_waits (
  id uuid primary key default gen_random_uuid(), email text not null, name text not null, key text not null,
  created_at timestamptz not null default now(), sent_at timestamptz, unique (email, key));
create table private.wait_tries (who text not null, at timestamptz not null default now());
create index on private.wait_tries (who, at);
alter table private.gym_waits enable row level security; alter table private.wait_tries enable row level security;
revoke all on private.gym_waits, private.wait_tries from public, anon, authenticated;

-- Answers the same whether the email was already there or not, so nobody can find out who is on the list.
create function public.wait_gym(p_name text, p_email text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare n text := regexp_replace(btrim(coalesce(p_name, '')), '\s+', ' ', 'g'); e text := lower(btrim(coalesce(p_email, ''))); k text := private.gym_key(n); x public.gyms; h jsonb; w text;
begin
  if length(n) not between 2 and 60 or length(k) < 2 then raise exception 'bad_name'; end if;
  if length(e) > 254 or e !~ '^[^\s@]+@[^\s@]+\.[a-z]{2,}$' then raise exception 'bad_email'; end if;
  select g.* into x from public.gyms g where g.open and not g.test and g.opens_at is not null
    and (k = private.gym_key(g.name) or length(private.gym_key(g.name)) >= 4 and starts_with(k, private.gym_key(g.name))) order by k = private.gym_key(g.name) desc, length(g.name) desc limit 1;
  if x.id is not null then return jsonb_build_object('gym', jsonb_build_object('id', x.id, 'name', x.name)); end if;
  begin h := current_setting('request.headers', true)::jsonb; exception when others then h := null; end;
  w := md5(coalesce(h ->> 'cf-connecting-ip', split_part(h ->> 'x-forwarded-for', ',', 1), 'none') || current_date);
  if (select count(*) from private.wait_tries where who = w and at > now() - interval '1 hour') >= 20 or (select count(*) from private.wait_tries where at > now() - interval '1 day') >= 2000 then raise exception 'too_many_tries'; end if;
  insert into private.wait_tries (who) values (w);
  if (select count(*) from private.gym_waits where email = e) < 5 then
    insert into private.gym_waits (email, name, key) values (e, n, k) on conflict (email, key) do nothing;
  end if;
  return '{}'::jsonb;
end $$;
revoke all on function public.wait_gym(text, text) from public;
grant execute on function public.wait_gym(text, text) to anon, authenticated;

-- The owner sees how many wait for each gym: one person once, with or without an account.
create or replace function public.owner_asks() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.is_owner() then raise exception 'owner_only'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('name', q.name, 'n', q.n) order by q.n desc, q.name) from (
    select coalesce((select g.name from public.gyms g where private.gym_key(g.name) = a.key limit 1), mode() within group (order by a.name)) as name, count(distinct a.who) n from (
      select b.key, b.name, coalesce(lower(u.email), b.user_id::text) who from private.gym_asks b left join auth.users u on u.id = b.user_id where b.gym_id is null
      union all select w.key, w.name, w.email from private.gym_waits w where w.sent_at is null) a group by a.key order by 2 desc limit 20) q), '[]');
end $$;

do $$
declare f text := pg_get_functiondef('private.tidy()'::regprocedure); a text := 'delete from private.gym_asks where created_at < now() - interval ''12 months'';';
begin
  if position(a in f) = 0 then raise exception 'tidy: line not found'; end if;
  execute replace(f, a, a || ' delete from private.gym_waits where created_at < now() - interval ''12 months'' or sent_at < now() - interval ''30 days''; delete from private.wait_tries where at < now() - interval ''1 day'';');
end $$;
