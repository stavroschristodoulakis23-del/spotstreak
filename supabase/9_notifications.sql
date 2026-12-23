create extension if not exists pg_net;
create extension if not exists pg_cron;
-- Notifications. The database queues a message; the edge function "push" encrypts and sends it to that member's phones.
create table private.push_key (one boolean primary key default true check (one), pub text not null, priv jsonb not null);
create table private.push_subs (
  endpoint text primary key check (length(endpoint) < 1000 and endpoint ~ '^https://(fcm\.googleapis\.com|[a-z0-9.-]+\.push\.services\.mozilla\.com|updates\.push\.services\.mozilla\.com|[a-z0-9.-]+\.push\.apple\.com|web\.push\.apple\.com|[a-z0-9.-]+\.notify\.windows\.com)/'),
  user_id uuid not null references public.profiles on delete cascade, p256dh text not null check (length(p256dh) between 80 and 100), auth text not null check (length(auth) between 20 and 30), created_at timestamptz not null default now());
create index on private.push_subs (user_id);
create table private.outbox (id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles on delete cascade,
  title text not null, body text not null, tag text not null, ttl int not null, created_at timestamptz not null default now(), sent_at timestamptz);
create index on private.outbox (user_id);
create index on private.outbox (created_at);
alter table public.gyms add column told_day timestamptz, add column told_hour timestamptz, add column told_open timestamptz;
update public.gyms set told_open = opens_at, told_day = opens_at, told_hour = opens_at where opens_at <= now();

create function private.notify(p_user uuid, p_title text, p_body text, p_tag text, p_ttl int) returns void language plpgsql set search_path = '' as $$
declare v uuid;
begin
  if not exists (select 1 from private.push_subs where user_id = p_user) then return; end if;
  insert into private.outbox (user_id, title, body, tag, ttl) values (p_user, p_title, p_body, p_tag, p_ttl) returning id into v;
  perform net.http_post(url := 'https://xzrcdqmdutdnhxuxftil.supabase.co/functions/v1/push', body := jsonb_build_object('id', v));
exception when others then raise warning 'notify: %', sqlerrm; -- a failed notification never blocks a spot
end $$;

create function public.push_key() returns text language sql stable security definer set search_path = '' as $$ select pub from private.push_key $$;
create function public.save_push(p_endpoint text, p_p256dh text, p_auth text) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles := private.me();
begin
  insert into private.push_subs (endpoint, user_id, p256dh, auth) values (p_endpoint, p.id, p_p256dh, p_auth)
    on conflict (endpoint) do update set user_id = excluded.user_id, p256dh = excluded.p256dh, auth = excluded.auth;
  delete from private.push_subs where user_id = p.id and endpoint not in (select endpoint from private.push_subs where user_id = p.id order by created_at desc limit 5);
end $$;
create function public.drop_push(p_endpoint text) returns void language sql security definer set search_path = '' as $$
  delete from private.push_subs where endpoint = p_endpoint and user_id = auth.uid() $$;
-- Only the edge function may call these three.
create function public.push_init(p_pub text, p_priv jsonb) returns void language sql security definer set search_path = '' as $$
  insert into private.push_key (pub, priv) values (p_pub, p_priv) on conflict do nothing $$;
create function public.push_take(p_id uuid) returns jsonb language plpgsql security definer set search_path = '' as $$
declare o private.outbox;
begin
  update private.outbox set sent_at = now() where id = p_id and sent_at is null and created_at > now() - make_interval(secs => ttl) returning * into o;
  if o.id is null then return null; end if;
  return jsonb_build_object('title', o.title, 'body', o.body, 'tag', o.tag, 'ttl', o.ttl, 'key', (select jsonb_build_object('pub', pub, 'priv', priv) from private.push_key),
    'subs', coalesce((select jsonb_agg(jsonb_build_object('endpoint', endpoint, 'p256dh', p256dh, 'auth', auth)) from private.push_subs where user_id = o.user_id), '[]'));
end $$;
create function public.push_gone(p_endpoint text) returns void language sql security definer set search_path = '' as $$ delete from private.push_subs where endpoint = p_endpoint $$;

create function private.on_spot() returns trigger language plpgsql security definer set search_path = '' as $$
declare n text;
begin
  if tg_op = 'INSERT' then
    select name into n from public.profiles where id = new.lifter_id;
    perform private.notify(new.spotter_id, n || ' is in', new.place || '. Tap to answer.', 'spot', 90);
  elsif new.status = 'going' and old.status = 'asked' then
    select name into n from public.profiles where id = new.spotter_id;
    perform private.notify(new.lifter_id, n || ' is on the way', 'Stay where you are: ' || lower(new.place) || '.', 'spot', 300);
  elsif new.status = 'cancelled' and old.status = 'going' then
    perform private.notify(x, 'Spot cancelled', 'No problem. Others are ready.', 'spot', 300) from unnest(array[new.spotter_id, new.lifter_id]) x where x is distinct from auth.uid() and x is not null;
  end if;
  return null;
end $$;
create trigger on_spot after insert or update of status on public.spots for each row execute function private.on_spot();

create function private.on_boost() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform private.notify(new.to_id, (select name from public.profiles where id = new.from_id) || ' gave you +5%', 'Your discount just went up.', 'boost', 86400);
  return null;
end $$;
create trigger on_boost after insert on public.boosts for each row execute function private.on_boost();

create function private.on_join() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform private.notify(new.invited_by, new.name || ' is in', case when exists (select 1 from public.gyms g where g.id = new.gym_id and g.perk is not null and private.phase(g.id) <> 'open')
    and (select count(*) from public.profiles where invited_by = new.invited_by and photo_path is not null) = 1 then 'Your coupon is unlocked.' else 'They joined with your link.' end, 'friend', 86400);
  return null;
end $$;
create trigger on_join after update of photo_path on public.profiles for each row when (old.photo_path is null and new.photo_path is not null and new.invited_by is not null) execute function private.on_join();

-- Runs every minute: the day is set, one hour to go, we are open. Each is sent once.
create function private.opening_news() returns void language plpgsql set search_path = '' as $$
declare g record; o timestamp;
begin
  for g in select * from public.gyms where opens_at > now() and told_day is distinct from opens_at for update skip locked loop
    o := g.opens_at at time zone g.tz;
    perform private.notify(m.id, 'We start ' || case when o::date = (now() at time zone g.tz)::date then 'today' else to_char(o, 'FMDay') end || ' at ' || to_char(o, case when extract(minute from o) = 0 then 'FMHH12 AM' else 'FMHH12:MI AM' end), 'First spots at ' || g.name || '.', 'opening', 86400) from public.profiles m where m.gym_id = g.id;
    update public.gyms set told_day = g.opens_at, told_hour = case when g.opens_at < now() + interval '90 minutes' then g.opens_at end where id = g.id;
  end loop;
  for g in select * from public.gyms where opens_at between now() and now() + interval '1 hour' and told_hour is distinct from opens_at for update skip locked loop
    perform private.notify(m.id, 'One hour to go', 'First spots at ' || g.name || '.', 'opening', 3600) from public.profiles m where m.gym_id = g.id;
    update public.gyms set told_hour = g.opens_at where id = g.id;
  end loop;
  for g in select * from public.gyms where opens_at <= now() and told_open is distinct from opens_at for update skip locked loop
    perform private.notify(m.id, 'It’s on', 'See who’s ready to spot at ' || g.name || '.', 'opening', 10800) from public.profiles m where m.gym_id = g.id;
    update public.gyms set told_open = g.opens_at where id = g.id;
  end loop;
  delete from private.outbox where created_at < now() - interval '2 days';
end $$;

-- A phone in a pocket needs longer than 45 seconds.
do $do$
declare f text; b text; n text;
begin
  foreach n in array array['private.expire_spots(uuid)', 'public.live_offers()', 'public.my_state(double precision,double precision)'] loop
    f := pg_get_functiondef(n::regprocedure);
    b := replace(replace(f, '45 seconds', '90 seconds'), 'greatest(0, 45 -', 'greatest(0, 90 -');
    if b = f then raise exception '% not changed', n; end if; execute b;
  end loop;
end $do$;

revoke execute on all functions in schema private from public, anon;
revoke execute on function private.notify(uuid, text, text, text, int), private.on_spot(), private.on_boost(), private.on_join(), private.opening_news() from authenticated;
revoke execute on function public.push_key(), public.save_push(text, text, text), public.drop_push(text), public.push_init(text, jsonb), public.push_take(uuid), public.push_gone(text) from public, anon, authenticated;
grant execute on function public.push_key(), public.save_push(text, text, text), public.drop_push(text) to authenticated;
grant execute on function public.push_init(text, jsonb), public.push_take(uuid), public.push_gone(text) to service_role;
select cron.schedule('opening-news', '* * * * *', 'select private.opening_news()');
