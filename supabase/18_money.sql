-- Shops, one-time codes, commission and ambassadors. Every sale keeps the percentages of its own day, so changing a percentage never changes the past.
create table private.money (one boolean primary key default true check (one), amb_pct numeric(5,2) not null default 25 check (amb_pct between 0 and 100), amb_months int not null default 12 check (amb_months between 1 and 120),
  amb_chain boolean not null default true, hold_days int not null default 14 check (hold_days between 0 and 90), code_minutes int not null default 10 check (code_minutes between 2 and 60), min_payout numeric(10,2) not null default 20 check (min_payout >= 0));
insert into private.money default values;
create table private.shops (id uuid primary key default gen_random_uuid(), name text not null check (length(name) between 2 and 24), line text not null default '' check (length(line) <= 40), look int not null default 0 check (look between 0 and 4),
  kind text not null default 'till' check (kind in ('till', 'online')), url text check (url is null or url ~ '^https://' and length(url) < 300), max_pct int not null default 20 check (max_pct in (5, 10, 15, 20)), max_off numeric(10,2) check (max_off > 0), min_spend numeric(10,2) check (min_spend > 0),
  fee numeric(5,2) not null default 10 check (fee between 0 and 60), gyms uuid[], active boolean not null default false, link_key text unique, created_at timestamptz not null default now());
create table private.shop_codes (shop_id uuid not null references private.shops on delete cascade, code text not null check (length(code) between 4 and 40), pct int not null check (pct in (5, 10, 15, 20)), use_id uuid, primary key (shop_id, code));
create table private.shop_tries (shop_id uuid not null references private.shops on delete cascade, at timestamptz not null default now());
create index on private.shop_tries (shop_id, at);
create table private.ambassadors (id uuid primary key default gen_random_uuid(), user_id uuid unique references public.profiles on delete set null, name text not null, code text not null unique, pct numeric(5,2) not null check (pct between 0 and 100), months int not null check (months between 1 and 120),
  created_at timestamptz not null default now(), accepted_at timestamptz, ended_at timestamptz);
alter table public.profiles add column amb_id uuid references private.ambassadors on delete set null, add column amb_until timestamptz, add column coupon_used_at timestamptz;
create index on public.profiles (amb_id);
create table private.bills (id uuid primary key default gen_random_uuid(), shop_id uuid not null references private.shops, n int not null, sales numeric(12,2) not null, amount numeric(12,2) not null, created_at timestamptz not null default now(), paid_at timestamptz);
create table private.payouts (id uuid primary key default gen_random_uuid(), amb_id uuid not null references private.ambassadors, amount numeric(12,2) not null, created_at timestamptz not null default now());
create table private.adjusts (id uuid primary key default gen_random_uuid(), amb_id uuid not null references private.ambassadors, amount numeric(10,2) not null check (amount <> 0 and abs(amount) <= 2000), note text not null check (length(note) between 2 and 80), created_at timestamptz not null default now(), payout_id uuid references private.payouts);
create table private.uses (id uuid primary key default gen_random_uuid(), user_id uuid references public.profiles on delete set null, shop_id uuid not null references private.shops, gym_id uuid references public.gyms on delete set null, kind text not null, code text not null, pct int not null, coupon boolean not null default false,
  created_at timestamptz not null default now(), expires_at timestamptz not null, status text not null default 'open' check (status in ('open', 'confirmed', 'expired', 'cancelled', 'returned')),
  before numeric(10,2), off numeric(10,2), paid numeric(10,2), fee_pct numeric(5,2), fee numeric(10,2), amb_id uuid references private.ambassadors, amb_pct numeric(5,2), amb_eur numeric(10,2) not null default 0, confirmed_at timestamptz, ready_at timestamptz, bill_id uuid references private.bills, payout_id uuid references private.payouts);
create unique index one_open_till on private.uses (user_id) where status = 'open' and kind = 'till';
create unique index live_till_code on private.uses (shop_id, code) where status = 'open';
create index on private.uses (shop_id, status); create index on private.uses (amb_id, status); create index on private.uses (user_id); create index on private.uses (bill_id); create index on private.uses (payout_id); create index on private.uses (gym_id);
create index on private.bills (shop_id); create index on private.payouts (amb_id); create index on private.adjusts (amb_id); create index on private.adjusts (payout_id);
do $do$ declare t text; begin foreach t in array array['money','shops','shop_codes','shop_tries','ambassadors','bills','payouts','adjusts','uses'] loop execute format('alter table private.%I enable row level security', t); execute format('revoke all on private.%I from public, anon, authenticated', t); end loop; end $do$;

-- ---------- Who brought whom ----------
create function private.brought() returns trigger language plpgsql security definer set search_path = '' as $$
declare a private.ambassadors;
begin
  if new.invited_by is null then return new; end if;
  select x.* into a from private.ambassadors x where x.user_id = new.invited_by and x.accepted_at is not null and x.ended_at is null;
  if a.id is null and (select amb_chain from private.money) then
    select x.* into a from private.ambassadors x join public.profiles i on i.amb_id = x.id where i.id = new.invited_by and x.accepted_at is not null and x.ended_at is null and x.user_id is distinct from new.id;
  end if;
  if a.id is not null then new.amb_id := a.id; new.amb_until := now() + make_interval(months => a.months); end if;
  return new;
end $$;
create trigger brought before insert on public.profiles for each row execute function private.brought();
-- The ambassador's own link. It counts once, right after joining, and never for yourself.
create function public.join_by(p_code text) returns void language plpgsql security definer set search_path = '' as $$
declare a private.ambassadors; p public.profiles := private.me();
begin
  select * into a from private.ambassadors where code = lower(btrim(p_code)) and accepted_at is not null and ended_at is null;
  if a.id is null or a.user_id = p.id or p.created_at < now() - interval '15 minutes' then return; end if;
  update public.profiles set amb_id = a.id, amb_until = now() + make_interval(months => a.months),
    invited_by = coalesce(invited_by, (select i.id from public.profiles i where i.id = a.user_id and i.gym_id = p.gym_id)) where id = p.id;
end $$;

-- ---------- Using a discount ----------
create function private.has_coupon(p public.profiles) returns boolean language sql stable set search_path = '' as $$
  select p.coupon_used_at is null and private.phase(p.gym_id) = 'open' and exists (select 1 from public.gyms g join private.shops s on s.id = (g.perk ->> 'shop')::uuid and s.active where g.id = p.gym_id and p.created_at < g.opens_at)
    and exists (select 1 from public.profiles m where m.invited_by = p.id and m.photo_path is not null) $$;
create function private.eur(n numeric) returns text language sql immutable set search_path = '' as $$ select to_char(n, 'FM999990.00') || '€' $$;
create function public.use_start(p_shop uuid, p_coupon boolean default false) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles; s private.shops; m private.money; v int; c text; u uuid;
begin
  perform private.me(); select * into p from public.profiles where id = auth.uid() for update;
  if private.phase(p.gym_id) <> 'open' then raise exception 'gym_not_open'; end if;
  select * into s from private.shops where id = p_shop and active and (gyms is null or p.gym_id = any (gyms));
  if s.id is null then raise exception 'shop_closed'; end if;
  select * into m from private.money;
  if (select count(*) from private.uses where user_id = p.id and created_at > now() - interval '1 hour') >= 6 then raise exception 'too_many_codes'; end if;
  update private.uses set status = 'expired' where user_id = p.id and status = 'open' and kind = 'till';
  if p_coupon then
    if not private.has_coupon(p) or (select perk ->> 'shop' from public.gyms where id = p.gym_id) <> s.id::text then raise exception 'no_coupon'; end if;
    v := (select (perk ->> 'pct')::int from public.gyms where id = p.gym_id);
  else
    if p.discount = 0 then raise exception 'no_discount'; end if;
    v := least(p.discount, s.max_pct);
  end if;
  if s.kind = 'till' then
    loop
      c := lpad((('x' || encode(extensions.gen_random_bytes(4), 'hex'))::bit(32)::bigint % 1000000)::text, 6, '0');
      exit when not exists (select 1 from private.uses where shop_id = s.id and status = 'open' and code = c);
    end loop;
    insert into private.uses (user_id, shop_id, gym_id, kind, code, pct, coupon, expires_at) values (p.id, s.id, p.gym_id, 'till', c, v, p_coupon, now() + make_interval(mins => m.code_minutes));
  else
    -- A web shop can't tell us at once, so the discount is spent when the code is shown.
    select code into c from private.shop_codes where shop_id = s.id and pct = v and use_id is null order by code limit 1 for update skip locked;
    if c is null then raise exception 'no_codes'; end if;
    insert into private.uses (user_id, shop_id, gym_id, kind, code, pct, coupon, expires_at) values (p.id, s.id, p.gym_id, 'online', c, v, p_coupon, now() + interval '7 days') returning id into u;
    update private.shop_codes set use_id = u where shop_id = s.id and code = c;
    perform private.spend(p.id, v, p_coupon);
  end if;
end $$;
create function private.spend(p_user uuid, p_pct int, p_coupon boolean) returns void language plpgsql set search_path = '' as $$
begin
  if p_coupon then update public.profiles set coupon_used_at = now() where id = p_user;
  else update public.profiles set discount = least(20, greatest(0, discount - p_pct) + held), held = 0 where id = p_user; end if;
end $$;
create function private.give_back(p_user uuid, p_pct int, p_coupon boolean) returns void language plpgsql set search_path = '' as $$
begin
  if p_coupon then update public.profiles set coupon_used_at = null where id = p_user;
  else update public.profiles set discount = least(20, discount + p_pct) where id = p_user; end if;
end $$;
create function public.use_cancel() returns void language sql security definer set search_path = '' as $$
  update private.uses set status = 'cancelled' where user_id = auth.uid() and status = 'open' and kind = 'till' $$;

-- One place where the money is worked out.
create function private.settle(p_use uuid, p_before numeric, p_off numeric, p_paid numeric) returns void language plpgsql set search_path = '' as $$
declare u private.uses; s private.shops; p public.profiles; a private.ambassadors; f numeric(10,2);
begin
  select * into u from private.uses where id = p_use for update;
  select * into s from private.shops where id = u.shop_id;
  select * into p from public.profiles where id = u.user_id;
  select * into a from private.ambassadors where id = p.amb_id and accepted_at is not null and ended_at is null and p.amb_until > now() and user_id is distinct from p.id;
  f := round(p_paid * s.fee / 100, 2);
  update private.uses set status = 'confirmed', before = p_before, off = p_off, paid = p_paid, fee_pct = s.fee, fee = f, amb_id = a.id, amb_pct = a.pct, amb_eur = coalesce(round(f * a.pct / 100, 2), 0),
    confirmed_at = now(), ready_at = now() + make_interval(days => (select hold_days from private.money)) where id = u.id;
  if u.user_id is not null then perform private.pulse(p.gym_id); end if;
end $$;

-- ---------- The shop's own page. The secret link is the key; only its fingerprint is stored. ----------
create function private.shop_by(p_key text) returns private.shops language plpgsql stable set search_path = '' as $$
declare s private.shops;
begin
  select * into s from private.shops where link_key = encode(sha256(convert_to(coalesce(p_key, ''), 'UTF8')), 'hex');
  if s.id is null then raise exception 'bad_link'; end if;
  return s;
end $$;
create function public.shop_home(p_key text) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare s private.shops := private.shop_by(p_key);
begin
  return jsonb_build_object('name', s.name, 'fee', s.fee, 'active', s.active, 'kind', s.kind,
    'month', (select jsonb_build_object('n', count(*), 'sales', coalesce(sum(paid), 0), 'fee', coalesce(sum(u.fee), 0)) from private.uses u where u.shop_id = s.id and u.status = 'confirmed' and u.confirmed_at >= date_trunc('month', now() at time zone 'Europe/Athens') at time zone 'Europe/Athens'),
    'list', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'at', to_char(confirmed_at at time zone 'Europe/Athens', 'FMDD Mon, HH24:MI'), 'code', code, 'pct', pct, 'paid', paid, 'status', status, 'back', status = 'confirmed' and ready_at > now() and bill_id is null) order by confirmed_at desc) from (select * from private.uses where shop_id = s.id and status in ('confirmed', 'returned') order by confirmed_at desc limit 40) q), '[]'));
end $$;
create function private.live_use(s private.shops, p_code text) returns private.uses language plpgsql set search_path = '' as $$
declare u private.uses;
begin
  if not s.active then raise exception 'shop_closed'; end if;
  if (select count(*) from private.shop_tries where shop_id = s.id and at > now() - interval '10 minutes') >= 20 then raise exception 'too_many_tries'; end if;
  select * into u from private.uses where shop_id = s.id and kind = 'till' and status = 'open' and expires_at > now() and code = regexp_replace(coalesce(p_code, ''), '\D', '', 'g') for update;
  return u;
end $$;
create function public.shop_check(p_key text, p_code text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare s private.shops := private.shop_by(p_key); u private.uses;
begin
  u := private.live_use(s, p_code);
  if u.id is null then insert into private.shop_tries values (s.id); return jsonb_build_object('ok', false); end if;
  return jsonb_build_object('ok', true, 'name', (select name from public.profiles where id = u.user_id), 'pct', u.pct, 'max_off', s.max_off, 'min', s.min_spend);
end $$;
create function public.shop_confirm(p_key text, p_code text, p_amount numeric) returns jsonb language plpgsql security definer set search_path = '' as $$
declare s private.shops := private.shop_by(p_key); u private.uses; b numeric(10,2) := round(p_amount, 2); o numeric(10,2);
begin
  u := private.live_use(s, p_code);
  if u.id is null then insert into private.shop_tries values (s.id); return jsonb_build_object('ok', false); end if;
  if b is null or b <= 0 or b > 5000 then raise exception 'bad_amount'; end if;
  if b < coalesce(s.min_spend, 0) then raise exception 'too_small'; end if;
  o := least(round(b * u.pct / 100, 2), coalesce(s.max_off, 99999));
  perform private.settle(u.id, b, o, b - o);
  perform private.spend(u.user_id, u.pct, u.coupon);
  perform private.notify(u.user_id, 'You saved ' || private.eur(o), 'You paid ' || private.eur(b - o) || ' at ' || s.name || '.', 'use', 3600);
  return jsonb_build_object('ok', true, 'off', o, 'paid', b - o);
end $$;
create function public.shop_return(p_key text, p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare s private.shops := private.shop_by(p_key); u private.uses;
begin
  update private.uses set status = 'returned' where id = p_id and shop_id = s.id and status = 'confirmed' and ready_at > now() and bill_id is null returning * into u;
  if u.id is null then raise exception 'too_late'; end if;
  if u.user_id is not null then perform private.give_back(u.user_id, u.pct, u.coupon); perform private.pulse(u.gym_id); end if;
end $$;

-- ---------- The ambassador's page ----------
create function private.balance(p_amb uuid) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('pending', coalesce(sum(e) filter (where st = 'pending'), 0), 'ready', coalesce(sum(e) filter (where st = 'ready'), 0), 'paid', (select coalesce(sum(amount), 0) from private.payouts where amb_id = p_amb)) from (
    select amb_eur e, case when b.paid_at is not null and u.ready_at <= now() then 'ready' else 'pending' end st from private.uses u left join private.bills b on b.id = u.bill_id where u.amb_id = p_amb and u.status = 'confirmed' and u.payout_id is null
    union all select amount, 'ready' from private.adjusts where amb_id = p_amb and payout_id is null) q $$;
create function private.amb_stats(p_amb uuid) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('joined', (select count(*) from public.profiles where amb_id = p_amb and photo_path is not null), 'nophoto', (select count(*) from public.profiles where amb_id = p_amb and photo_path is null),
    'active', (select count(*) from public.profiles p where p.amb_id = p_amb and p.week_start >= private.monday(p.gym_id)), 'spots', (select count(*) from public.profiles p where p.amb_id = p_amb and exists (select 1 from public.spots s where s.status = 'done' and p.id in (s.spotter_id, s.lifter_id))),
    'gyms', coalesce((select jsonb_agg(jsonb_build_object('name', name, 'n', n) order by n desc) from (select g.name, count(*) n from public.profiles p join public.gyms g on g.id = p.gym_id where p.amb_id = p_amb and p.photo_path is not null group by 1 order by 2 desc limit 5) q), '[]'),
    'months_list', (select jsonb_agg(jsonb_build_object('w', to_char(m, 'Mon'), 'n', (select coalesce(sum(u.amb_eur), 0) from private.uses u where u.amb_id = p_amb and u.status = 'confirmed' and u.confirmed_at >= m at time zone 'Europe/Athens' and u.confirmed_at < (m + interval '1 month') at time zone 'Europe/Athens')) order by m)
      from generate_series(date_trunc('month', now() at time zone 'Europe/Athens') - interval '5 months', date_trunc('month', now() at time zone 'Europe/Athens'), interval '1 month') m),
    'extras', coalesce((select jsonb_agg(jsonb_build_object('day', to_char(created_at, 'FMDD Mon'), 'eur', amount, 'note', note) order by created_at desc) from private.adjusts where amb_id = p_amb), '[]'),
    'payouts', coalesce((select jsonb_agg(jsonb_build_object('day', to_char(created_at, 'FMDD Mon YYYY'), 'eur', amount) order by created_at desc) from private.payouts where amb_id = p_amb), '[]')) || private.balance(p_amb) $$;
create function public.amb_home() returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare a private.ambassadors; p public.profiles := private.me();
begin
  select * into a from private.ambassadors where user_id = p.id;
  if a.id is null then raise exception 'no_ambassador'; end if;
  return jsonb_build_object('code', a.code, 'pct', a.pct, 'months', a.months, 'accepted', a.accepted_at is not null, 'ended', a.ended_at is not null, 'min', (select min_payout from private.money), 'hold', (select hold_days from private.money), 'chain', (select amb_chain from private.money)) || private.amb_stats(a.id);
end $$;
create function public.amb_accept() returns void language sql security definer set search_path = '' as $$
  update private.ambassadors set accepted_at = now() where user_id = auth.uid() and accepted_at is null and ended_at is null $$;
create function public.amb_name(p_code text) returns text language sql stable security definer set search_path = '' as $$ select name from private.ambassadors where code = lower(btrim(p_code)) and accepted_at is not null and ended_at is null $$;

-- ---------- The owner ----------
create function public.owner_money() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return jsonb_build_object('set', (select to_jsonb(m) - 'one' from private.money m),
    'shops', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'line', s.line, 'look', s.look, 'kind', s.kind, 'url', s.url, 'max_pct', s.max_pct, 'max_off', s.max_off, 'min_spend', s.min_spend, 'fee', s.fee, 'gyms', s.gyms, 'active', s.active, 'link', s.link_key is not null,
      'n', (select count(*) from private.uses u where u.shop_id = s.id and u.status = 'confirmed'), 'sales', (select coalesce(sum(paid), 0) from private.uses u where u.shop_id = s.id and u.status = 'confirmed'), 'earned', (select coalesce(sum(u.fee), 0) from private.uses u where u.shop_id = s.id and u.status = 'confirmed'),
      'waiting', (select coalesce(sum(u.fee), 0) from private.uses u where u.shop_id = s.id and u.status = 'confirmed' and u.bill_id is null and u.ready_at > now()), 'tobill', (select coalesce(sum(u.fee), 0) from private.uses u where u.shop_id = s.id and u.status = 'confirmed' and u.bill_id is null and u.ready_at <= now()),
      'open', (select count(*) from private.uses u where u.shop_id = s.id and u.status = 'open' and u.kind = 'online'),
      'left', case when s.kind = 'online' then (select jsonb_object_agg(v, (select count(*) from private.shop_codes c where c.shop_id = s.id and c.pct = v and c.use_id is null)) from generate_series(5, s.max_pct, 5) v) end,
      'bills', coalesce((select jsonb_agg(jsonb_build_object('id', b.id, 'day', to_char(b.created_at, 'FMDD Mon YYYY'), 'n', b.n, 'sales', b.sales, 'eur', b.amount, 'paid', b.paid_at is not null) order by b.created_at desc) from private.bills b where b.shop_id = s.id), '[]')) order by s.created_at) from private.shops s), '[]'),
    'ambs', coalesce((select jsonb_agg(jsonb_build_object('id', a.id, 'who', a.user_id, 'name', a.name, 'code', a.code, 'pct', a.pct, 'months', a.months, 'accepted', a.accepted_at is not null, 'ended', a.ended_at is not null) || private.amb_stats(a.id) order by a.created_at) from private.ambassadors a), '[]'),
    'total', (select jsonb_build_object('sales', coalesce(sum(paid), 0), 'fee', coalesce(sum(fee), 0), 'amb', coalesce(sum(amb_eur), 0), 'off', coalesce(sum(off), 0), 'n', count(*)) from private.uses where status = 'confirmed'));
end $$;
create function public.owner_uses(p_shop uuid) returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'day', to_char(coalesce(q.confirmed_at, q.created_at) at time zone 'Europe/Athens', 'FMDD Mon YYYY, HH24:MI'), 'code', q.code, 'pct', q.pct, 'status', q.status, 'before', q.before, 'off', q.off, 'paid', q.paid, 'fee', q.fee, 'amb', a.name, 'amb_eur', q.amb_eur, 'billed', q.bill_id is not null) order by coalesce(q.confirmed_at, q.created_at) desc)
    from (select * from private.uses where shop_id = p_shop and (status in ('confirmed', 'returned') or status = 'open' and kind = 'online') order by coalesce(confirmed_at, created_at) desc limit 1000) q left join private.ambassadors a on a.id = q.amb_id), '[]');
end $$;
create function public.owner_money_set(p jsonb) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  update private.money set amb_pct = (p ->> 'amb_pct')::numeric, amb_months = (p ->> 'amb_months')::int, amb_chain = (p ->> 'amb_chain')::boolean, hold_days = (p ->> 'hold_days')::int, code_minutes = (p ->> 'code_minutes')::int, min_payout = (p ->> 'min_payout')::numeric where one;
  perform private.note('Changed the money rules', '');
end $$;
create function public.owner_shop_set(p_id uuid, p jsonb) returns uuid language plpgsql security definer set search_path = '' as $$
declare i uuid := p_id; g uuid[] := case when jsonb_typeof(p -> 'gyms') = 'array' then array(select x::uuid from jsonb_array_elements_text(p -> 'gyms') x) end;
begin
  perform private.only_owner();
  if i is null then insert into private.shops (name, kind) values (btrim(p ->> 'name'), p ->> 'kind') returning id into i; end if;
  update private.shops set name = btrim(p ->> 'name'), line = btrim(coalesce(p ->> 'line', '')), look = (p ->> 'look')::int, kind = case when exists (select 1 from private.uses where shop_id = i) then kind else p ->> 'kind' end, url = nullif(btrim(coalesce(p ->> 'url', '')), ''), max_pct = (p ->> 'max_pct')::int, max_off = nullif(p ->> 'max_off', '')::numeric, min_spend = nullif(p ->> 'min_spend', '')::numeric,
    fee = (p ->> 'fee')::numeric, gyms = g, active = (p ->> 'active')::boolean where id = i;
  perform private.note(case when p_id is null then 'Added the shop' else 'Changed the shop' end, btrim(p ->> 'name'));
  return i;
end $$;
create function public.owner_shop_link(p_id uuid) returns text language plpgsql security definer set search_path = '' as $$
declare k text := encode(extensions.gen_random_bytes(16), 'hex');
begin
  perform private.only_owner();
  update private.shops set link_key = encode(sha256(convert_to(k, 'UTF8')), 'hex') where id = p_id;
  perform private.note('Made a new staff link for', (select name from private.shops where id = p_id));
  return k;
end $$;
create function public.owner_codes(p_id uuid, p_pct int, p_text text) returns int language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  perform private.only_owner();
  insert into private.shop_codes (shop_id, code, pct) select distinct p_id, c, p_pct from regexp_split_to_table(p_text, '[\s,;]+') c where length(c) between 4 and 40 on conflict do nothing;
  get diagnostics n = row_count;
  perform private.note('Added ' || n || ' codes of ' || p_pct || '% to', (select name from private.shops where id = p_id));
  return n;
end $$;
-- What the web shop reports: one line per order, the code and what the customer paid.
create function public.owner_online(p_id uuid, p_text text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare l text; f text[]; u private.uses; v numeric; ok int := 0; bad text[] := '{}';
begin
  perform private.only_owner();
  foreach l in array regexp_split_to_array(p_text, '\n') loop
    if btrim(l) = '' then continue; end if;
    f := regexp_match(btrim(l), '^(\S+?)[\s;,\t]+€?\s*(\d+(?:[.,]\d{1,2})?)\s*€?$');
    u := null;
    if f is not null then select * into u from private.uses where shop_id = p_id and kind = 'online' and status = 'open' and lower(code) = lower(f[1]); end if;
    if u.id is null then bad := bad || left(btrim(l), 40); continue; end if;
    v := replace(f[2], ',', '.')::numeric;
    if v <= 0 or v > 5000 then bad := bad || left(btrim(l), 40); continue; end if;
    perform private.settle(u.id, round(v / (1 - u.pct / 100.0), 2), round(v / (1 - u.pct / 100.0), 2) - v, v); ok := ok + 1;
  end loop;
  perform private.note('Entered ' || ok || ' orders of', (select name from private.shops where id = p_id));
  return jsonb_build_object('ok', ok, 'bad', to_jsonb(bad));
end $$;
create function public.owner_use_off(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare u private.uses;
begin
  perform private.only_owner();
  update private.uses set status = case when status = 'open' then 'cancelled' else 'returned' end where id = p_id and status in ('open', 'confirmed') and bill_id is null and payout_id is null returning * into u;
  if u.id is null then raise exception 'too_late'; end if;
  if u.user_id is not null then perform private.give_back(u.user_id, u.pct, u.coupon); end if;
  perform private.note('Took back a sale at', (select name from private.shops where id = u.shop_id));
end $$;
create function public.owner_bill(p_shop uuid) returns void language plpgsql security definer set search_path = '' as $$
declare b uuid;
begin
  perform private.only_owner();
  perform 1 from private.shops where id = p_shop for update;
  insert into private.bills (shop_id, n, sales, amount) select p_shop, count(*), sum(paid), sum(fee) from private.uses where shop_id = p_shop and status = 'confirmed' and bill_id is null and ready_at <= now() having count(*) > 0 returning id into b;
  if b is null then raise exception 'nothing_yet'; end if;
  update private.uses set bill_id = b where shop_id = p_shop and status = 'confirmed' and bill_id is null and ready_at <= now();
  perform private.note('Closed a bill for', (select name from private.shops where id = p_shop));
end $$;
create function public.owner_bill_paid(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  update private.bills set paid_at = now() where id = p_id and paid_at is null;
  if found then perform private.note('Got paid by', (select s.name from private.bills b join private.shops s on s.id = b.shop_id where b.id = p_id)); end if;
end $$;
create function public.owner_amb_set(p_user uuid, p_pct numeric, p_months int, p_on boolean) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles; c text; i int := 1;
begin
  perform private.only_owner();
  select * into p from public.profiles where id = p_user;
  if p.id is null then return; end if;
  if exists (select 1 from private.ambassadors where user_id = p_user) then
    update private.ambassadors set pct = p_pct, months = p_months, ended_at = case when p_on then null else coalesce(ended_at, now()) end where user_id = p_user;
  else
    c := coalesce(nullif(regexp_replace(lower(p.name), '[^a-z0-9]', '', 'g'), ''), 'spot') || lpad((('x' || encode(extensions.gen_random_bytes(2), 'hex'))::bit(16)::int % 1000)::text, 3, '0');
    while exists (select 1 from private.ambassadors where code = c) loop c := c || i; i := i + 1; end loop;
    insert into private.ambassadors (user_id, name, code, pct, months) values (p_user, p.name, c, p_pct, p_months);
    perform private.notify(p_user, 'Be an ambassador', 'Open SpotStreak to see the offer.', 'amb', 259200);
  end if;
  perform private.pulse(p.gym_id);
  perform private.note(case when p_on then 'Set as ambassador (' || p_pct || '%)' else 'Ended as ambassador' end, p.name);
end $$;
create function public.owner_brought(p_user uuid, p_amb uuid) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  if p_amb is not null and exists (select 1 from private.ambassadors where id = p_amb and user_id = p_user) then raise exception 'not_for_self'; end if;
  update public.profiles p set amb_id = p_amb, amb_until = case when p_amb is not null then p.created_at + make_interval(months => (select months from private.ambassadors where id = p_amb)) end where id = p_user;
  perform private.note('Changed who brought', (select name from public.profiles where id = p_user));
end $$;
create function public.owner_adjust(p_amb uuid, p_eur numeric, p_note text) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  insert into private.adjusts (amb_id, amount, note) values (p_amb, round(p_eur, 2), btrim(p_note));
  perform private.note(case when p_eur > 0 then 'Bonus of ' else 'Correction of ' end || private.eur(round(p_eur, 2)) || ' for', (select name from private.ambassadors where id = p_amb));
end $$;
create function public.owner_pay(p_amb uuid, p_eur numeric) returns void language plpgsql security definer set search_path = '' as $$
declare v numeric(12,2); o uuid; a private.ambassadors;
begin
  perform private.only_owner();
  select * into a from private.ambassadors where id = p_amb for update;
  v := (private.balance(p_amb) ->> 'ready')::numeric;
  -- The amount on the owner's screen must still be true at this moment.
  if v <= 0 or v <> round(p_eur, 2) then raise exception 'amount_changed'; end if;
  insert into private.payouts (amb_id, amount) values (p_amb, v) returning id into o;
  update private.uses u set payout_id = o from private.bills b where b.id = u.bill_id and b.paid_at is not null and u.amb_id = p_amb and u.status = 'confirmed' and u.payout_id is null and u.ready_at <= now();
  update private.adjusts set payout_id = o where amb_id = p_amb and payout_id is null;
  if a.user_id is not null then perform private.notify(a.user_id, 'You got paid ' || private.eur(v), 'Thank you for growing SpotStreak.', 'amb', 259200); end if;
  perform private.note('Paid ' || private.eur(v) || ' to', a.name);
end $$;
create function public.owner_perk(p_gym uuid, p_shop uuid, p_pct int) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  if p_shop is not null and p_pct not in (5, 10, 15, 20) then raise exception 'bad_pct'; end if;
  update public.gyms set perk = case when p_shop is not null then (select jsonb_build_object('name', s.name, 'pct', p_pct, 'shop', s.id) from private.shops s where s.id = p_shop) end where id = p_gym;
  perform private.pulse(p_gym);
  perform private.note('Changed the welcome coupon of', (select name from public.gyms where id = p_gym));
end $$;

-- ---------- What the member's app gets ----------
create function private.money_for(p public.profiles) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'shops', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'line', s.line, 'look', s.look, 'kind', s.kind, 'max', s.max_pct, 'max_off', s.max_off, 'min', s.min_spend,
      'out', s.kind = 'online' and p.discount > 0 and not exists (select 1 from private.shop_codes c where c.shop_id = s.id and c.pct = least(p.discount, s.max_pct) and c.use_id is null)) order by s.created_at) from private.shops s where s.active and (s.gyms is null or p.gym_id = any (s.gyms))), '[]'),
    'coupon', case when private.has_coupon(p) then (select g.perk from public.gyms g where g.id = p.gym_id) end,
    'use', (select jsonb_build_object('id', u.id, 'code', u.code, 'pct', u.pct, 'kind', u.kind, 'coupon', u.coupon, 'shop', s.name, 'look', s.look, 'url', s.url, 'max_off', s.max_off, 'min', s.min_spend, 'left', greatest(0, extract(epoch from u.expires_at - now()))::int, 'till', to_char(u.expires_at at time zone 'Europe/Athens', 'FMDD Mon')) from private.uses u join private.shops s on s.id = u.shop_id where u.user_id = p.id and u.status = 'open' and u.expires_at > now() order by u.created_at desc limit 1),
    'used', (select jsonb_build_object('id', u.id, 'shop', s.name, 'off', u.off, 'paid', u.paid) from private.uses u join private.shops s on s.id = u.shop_id where u.user_id = p.id and u.kind = 'till' and u.status = 'confirmed' and u.confirmed_at > now() - interval '1 hour' order by u.confirmed_at desc limit 1),
    'amb', (select jsonb_build_object('st', case when a.accepted_at is null then 'asked' when a.ended_at is null then 'yes' else 'ended' end, 'code', a.code) from private.ambassadors a where a.user_id = p.id and (a.ended_at is null or a.accepted_at is not null))) $$;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, 'return h || jsonb_build_object(', 'return h || private.money_for(p) || jsonb_build_object(');
  if b = f then raise exception 'my_state'; end if; execute b;
  f := pg_get_functiondef('public.owner_gyms()'::regprocedure);
  b := replace(f, '''hidden'', not g.open,', '''hidden'', not g.open, ''perk'', g.perk,');
  if b = f then raise exception 'owner_gyms'; end if; execute b;
  f := pg_get_functiondef('public.owner_person(uuid)'::regprocedure);
  b := replace(f, '''made'',', '''amb'', (select jsonb_build_object(''id'', a.id, ''pct'', a.pct, ''months'', a.months, ''on'', a.ended_at is null) from private.ambassadors a where a.user_id = p.id), ''by'', (select a.name from private.ambassadors a where a.id = p.amb_id), ''by_until'', to_char(p.amb_until, ''FMDD Mon YYYY''), ''uses'', (select count(*) from private.uses x where x.user_id = p.id and x.status = ''confirmed''), ''made'',');
  if b = f then raise exception 'owner_person'; end if; execute b;
  f := pg_get_functiondef('public.owner_export(uuid)'::regprocedure);
  b := replace(f, '''boosts'',', '''discounts used'', coalesce((select jsonb_agg(jsonb_build_object(''when'', x.created_at, ''shop'', s.name, ''percent'', x.pct, ''paid'', x.paid, ''result'', x.status)) from private.uses x join private.shops s on s.id = x.shop_id where x.user_id = p.id), ''[]''), ''boosts'',');
  if b = f then raise exception 'owner_export'; end if; execute b;
  f := pg_get_functiondef('private.shut_out(uuid,text)'::regprocedure);
  b := replace(f, 'delete from public.live where user_id = t.id;', 'delete from public.live where user_id = t.id; update private.uses set status = ''cancelled'' where user_id = t.id and status = ''open'' and kind = ''till''; update private.ambassadors set ended_at = coalesce(ended_at, now()) where user_id = t.id;');
  if b = f then raise exception 'shut_out'; end if; execute b;
  f := pg_get_functiondef('private.tidy()'::regprocedure);
  b := replace(f, 'delete from private.notices where created_at < now() - interval ''12 months''', 'delete from private.notices where created_at < now() - interval ''12 months''; delete from private.shop_tries where at < now() - interval ''1 day''; delete from private.uses where status in (''expired'', ''cancelled'') and kind = ''till'' and created_at < now() - interval ''30 days''; update private.uses set status = ''expired'' where kind = ''till'' and status = ''open'' and expires_at < now()');
  if b = f then raise exception 'tidy'; end if; execute b;
end $do$;

revoke execute on all functions in schema private from public, anon, authenticated;
grant execute on function private.can_see_face(text), private.owner_ok() to authenticated;
do $do$
declare r record;
begin
  for r in select p.oid::regprocedure s, p.proname n from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('join_by','use_start','use_cancel','shop_home','shop_check','shop_confirm','shop_return','amb_home','amb_accept','amb_name','owner_money','owner_uses','owner_money_set','owner_shop_set','owner_shop_link','owner_codes','owner_online','owner_use_off','owner_bill','owner_bill_paid','owner_amb_set','owner_brought','owner_adjust','owner_pay','owner_perk') loop
    execute format('revoke execute on function %s from public, anon, authenticated', r.s);
    execute format('grant execute on function %s to authenticated%s', r.s, case when r.n like 'shop\_%' then ', anon' else '' end);
  end loop;
end $do$;
