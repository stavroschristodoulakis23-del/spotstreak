-- "My gym isn't here": one wish per account, seen only by the owner. If the owner opens that gym, the phone that asked to know gets one message.
create table private.gym_asks (id uuid not null unique default gen_random_uuid(), user_id uuid primary key references auth.users on delete cascade,
  name text not null check (length(name) between 2 and 60), key text not null, created_at timestamptz not null default now(),
  endpoint text check (length(endpoint) < 1000 and endpoint ~ '^https://(fcm\.googleapis\.com|[a-z0-9.-]+\.push\.services\.mozilla\.com|updates\.push\.services\.mozilla\.com|[a-z0-9.-]+\.push\.apple\.com|web\.push\.apple\.com|[a-z0-9.-]+\.notify\.windows\.com)/'),
  p256dh text check (length(p256dh) between 80 and 100), auth text check (length(auth) between 20 and 30), gym_id uuid references public.gyms on delete set null, sent_at timestamptz);
create index on private.gym_asks (gym_id);
alter table private.gym_asks enable row level security;
revoke all on private.gym_asks from public, anon, authenticated;

-- "Iron Gym", "IRON-GYM" and "iron" are the same wish.
create function private.gym_key(p text) returns text language sql immutable set search_path = '' as $$
  with a as (select translate(lower(p), 'άέήίόύώϊϋΐΰς', 'αεηιουωιυιυσ') t), b as (select t, regexp_replace(regexp_replace(t, '(gym|fitness|club|γυμναστηριο)', '', 'g'), '[^[:alnum:]]', '', 'g') k from a)
  select case when length(k) >= 2 then k else regexp_replace(t, '[^[:alnum:]]', '', 'g') end from b $$;

create function public.ask_gym(p_name text) returns void language plpgsql security definer set search_path = '' as $$
declare n text := regexp_replace(btrim(coalesce(p_name, '')), '\s+', ' ', 'g');
begin
  if auth.uid() is null then raise exception 'signed_out'; end if;
  if n = '' then delete from private.gym_asks where user_id = auth.uid(); return; end if;
  if length(n) not between 2 and 60 or length(private.gym_key(n)) < 2 then raise exception 'bad_name'; end if;
  insert into private.gym_asks (user_id, name, key) values (auth.uid(), n, private.gym_key(n))
    on conflict (user_id) do update set name = excluded.name, key = excluded.key, created_at = now(), gym_id = null, sent_at = null;
end $$;
create function public.ask_push(p_endpoint text, p_p256dh text, p_auth text) returns void language sql security definer set search_path = '' as $$
  update private.gym_asks set endpoint = p_endpoint, p256dh = p_p256dh, auth = p_auth where user_id = auth.uid() $$;
create function public.owner_asks() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.is_owner() then raise exception 'owner_only'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('name', q.name, 'n', q.n) order by q.n desc, q.name) from (
    select mode() within group (order by a.name) as name, count(*) n from private.gym_asks a where a.gym_id is null group by a.key order by 2 desc limit 20) q), '[]');
end $$;

-- A new gym starts with a day: the Monday closest to two weeks from now, 5 PM. Nobody waits without a clock.
create or replace function public.open_gym(p_name text, p_lat double precision, p_lng double precision) returns uuid language plpgsql security definer set search_path = '' as $$
declare g uuid; d date := (now() at time zone 'Europe/Athens')::date + 11; a record;
begin
  if not private.is_owner() then raise exception 'owner_only'; end if;
  update public.gyms set lat = p_lat, lng = p_lng, open = true where lower(name) = lower(btrim(p_name)) returning id into g;
  if g is null then
    insert into public.gyms (name, lat, lng, open, spot_from, spot_to, opens_at) values (btrim(p_name), p_lat, p_lng, true,
      case when p_name !~* '^\s*test' then time '17:00' end, case when p_name !~* '^\s*test' then time '21:30' end,
      (d + (8 - extract(isodow from d)::int) % 7 + time '17:00') at time zone 'Europe/Athens') returning id into g;
    for a in update private.gym_asks set gym_id = g where gym_id is null and (key = private.gym_key(p_name) or length(private.gym_key(p_name)) >= 4 and starts_with(key, private.gym_key(p_name))) returning id, user_id, endpoint loop
      continue when a.endpoint is null or exists (select 1 from public.profiles where id = a.user_id);
      begin
        perform net.http_post(url := 'https://xzrcdqmdutdnhxuxftil.supabase.co/functions/v1/push', body := jsonb_build_object('id', a.id));
      exception when others then raise warning 'ask news: %', sqlerrm;
      end;
    end loop;
  end if;
  return g;
end $$;

create or replace function public.push_take(p_id uuid) returns jsonb language plpgsql security definer set search_path = '' as $$
declare o private.outbox; a private.gym_asks; k jsonb := (select jsonb_build_object('pub', pub, 'priv', priv) from private.push_key);
begin
  update private.outbox set sent_at = now() where id = p_id and sent_at is null and created_at > now() - make_interval(secs => ttl) returning * into o;
  if o.id is not null then
    return jsonb_build_object('title', o.title, 'body', o.body, 'tag', o.tag, 'ttl', o.ttl, 'key', k,
      'subs', coalesce((select jsonb_agg(jsonb_build_object('endpoint', endpoint, 'p256dh', p256dh, 'auth', auth)) from private.push_subs where user_id = o.user_id), '[]'));
  end if;
  update private.gym_asks set sent_at = now() where id = p_id and sent_at is null and gym_id is not null and endpoint is not null returning * into a;
  if a.id is null then return null; end if;
  return jsonb_build_object('title', 'Your gym is here', 'body', (select g.name from public.gyms g where g.id = a.gym_id) || ' is on SpotStreak. Be one of the first in.', 'tag', 'ask', 'ttl', 172800, 'key', k,
    'subs', jsonb_build_array(jsonb_build_object('endpoint', a.endpoint, 'p256dh', a.p256dh, 'auth', a.auth)));
end $$;
create or replace function public.push_gone(p_endpoint text) returns void language sql security definer set search_path = '' as $$
  delete from private.push_subs where endpoint = p_endpoint;
  update private.gym_asks set endpoint = null, p256dh = null, auth = null where endpoint = p_endpoint $$;

revoke execute on function private.gym_key(text) from public, anon, authenticated;
revoke execute on function public.ask_gym(text), public.ask_push(text, text, text), public.owner_asks() from public, anon, authenticated;
grant execute on function public.ask_gym(text), public.ask_push(text, text, text), public.owner_asks() to authenticated;
