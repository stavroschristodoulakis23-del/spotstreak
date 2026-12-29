-- AskLifeguard: an umbrella calls the lifeguard. No names, no accounts, nothing about the guest is kept.
create table public.pools (slug text primary key, name text not null, key text not null unique default replace(gen_random_uuid()::text, '-', ''), review text check (review ~ '^https://'));
-- One row per sign. The code is inside the QR. The label is the hotel's own number or word for that umbrella, and only the lifeguard sees it.
create table public.pool_spots (code text primary key default substr(replace(gen_random_uuid()::text, '-', ''), 1, 12), pool text not null references public.pools on delete cascade, label text not null check (length(label) between 1 and 24), unique (pool, label));
create table public.pool_calls (id uuid primary key default gen_random_uuid(), pool text not null references public.pools on delete cascade, spot text not null references public.pool_spots on delete cascade, at timestamptz not null default now(), went timestamptz, done timestamptz, cancelled boolean not null default false);
create index pool_calls_open on public.pool_calls (pool, at desc);
create unique index pool_calls_one on public.pool_calls (spot) where done is null and not cancelled;
alter table public.pools enable row level security;
alter table public.pool_calls enable row level security;
alter table public.pool_spots enable row level security;
revoke all on public.pools, public.pool_spots, public.pool_calls from anon, authenticated;

-- Closes what was forgotten: ten minutes after "going", or half an hour with nobody.
create function public.pool_tidy(p_pool text) returns void language sql security definer set search_path = '' as $$
  update public.pool_calls set done = now() where pool = p_pool and done is null and not cancelled and went < now() - interval '10 minutes';
  update public.pool_calls set cancelled = true where pool = p_pool and done is null and not cancelled and went is null and at < now() - interval '30 minutes';
$$;
create function public.pool_state(p_id uuid) returns json language plpgsql security definer set search_path = '' as $$
declare c public.pool_calls; p public.pools; begin
  select * into c from public.pool_calls where id = p_id; if not found then return null; end if;
  perform public.pool_tidy(c.pool);
  select * into c from public.pool_calls where id = p_id; select * into p from public.pools where slug = c.pool;
  return json_build_object('id', c.id, 'hotel', p.name, 'review', p.review, 'secs', extract(epoch from now() - c.at)::int,
    'state', case when c.cancelled then 'off' when c.done is not null then 'done' when c.went is not null then 'going' else 'called' end);
end $$;
create function public.pool_call(p_code text) returns json language plpgsql security definer set search_path = '' as $$
declare i uuid; o text; begin
  select pool into o from public.pool_spots where code = p_code; if not found then raise exception 'no such sign'; end if;
  perform public.pool_tidy(o);
  insert into public.pool_calls (pool, spot) values (o, p_code) on conflict (spot) where done is null and not cancelled do nothing;
  select id into i from public.pool_calls where spot = p_code and done is null and not cancelled;
  return public.pool_state(i);
end $$;
create function public.pool_cancel(p_id uuid) returns json language plpgsql security definer set search_path = '' as $$
begin update public.pool_calls set cancelled = true where id = p_id and done is null; return public.pool_state(p_id); end $$;
create function public.pool_guard(p_key text, p_id uuid default null, p_do text default null) returns json language plpgsql security definer set search_path = '' as $$
declare p public.pools; begin
  select * into p from public.pools where key = p_key; if not found then raise exception 'wrong link'; end if;
  if p_do = 'go' then update public.pool_calls set went = now() where id = p_id and pool = p.slug and went is null and done is null and not cancelled;
  elsif p_do = 'done' then update public.pool_calls set done = now() where id = p_id and pool = p.slug and went is not null and done is null and not cancelled; end if;
  perform public.pool_tidy(p.slug);
  return json_build_object('hotel', p.name, 'calls', coalesce((select json_agg(json_build_object('id', c.id, 'label', s.label, 'going', c.went is not null) order by c.went is null, c.at) from public.pool_calls c join public.pool_spots s on s.code = c.spot where c.pool = p.slug and c.done is null and not c.cancelled), '[]'::json));
end $$;
revoke all on function public.pool_tidy(text), public.pool_state(uuid), public.pool_call(text), public.pool_cancel(uuid), public.pool_guard(text, uuid, text) from public, anon, authenticated;
grant execute on function public.pool_state(uuid), public.pool_call(text), public.pool_cancel(uuid), public.pool_guard(text, uuid, text) to anon, authenticated;
insert into public.pools (slug, name) values ('demo', 'Your Hotel');
insert into public.pool_spots (pool, label) select 'demo', g::text from generate_series(1, 50) g;
