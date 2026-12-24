-- Corrections by the owner: spots that weren't real, returns after a bill, wrong clicks with money, and a member's name, gym or discount.
create table private.pair_ok (a uuid not null references public.profiles on delete cascade, b uuid not null references public.profiles on delete cascade, at timestamptz not null default now(), primary key (a, b));
create index on private.pair_ok (b);
-- A purchase that came back after its bill was closed. It comes off the shop's next bill.
create table private.credits (use_id uuid primary key references private.uses, shop_id uuid not null references private.shops, amount numeric(10,2) not null, created_at timestamptz not null default now(), bill_id uuid references private.bills);
create index on private.credits (shop_id); create index on private.credits (bill_id);
alter table private.adjusts add column use_id uuid references private.uses;
create index on private.adjusts (use_id);
alter table private.notices add column user_id uuid references public.profiles on delete cascade;
create index on private.notices (user_id);
do $do$ declare t text; begin foreach t in array array['pair_ok','credits'] loop execute format('alter table private.%I enable row level security', t); execute format('revoke all on private.%I from public, anon, authenticated', t); end loop; end $do$;

-- ---------- Spots ----------
-- Quick: marked done less than a minute after the yes, or less than 5 minutes after another spot of the same person.
create function private.quick(s public.spots) returns boolean language sql stable set search_path = '' as $$
  select s.done_at - s.accepted_at < interval '60 seconds' or exists (select 1 from public.spots x where x.status = 'done' and x.id <> s.id and x.done_at <= s.done_at and x.done_at > s.done_at - interval '5 minutes'
    and (s.spotter_id in (x.spotter_id, x.lifter_id) or s.lifter_id in (x.spotter_id, x.lifter_id))) $$;
create function private.odd_pairs() returns jsonb language sql stable set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('a', q.a, 'b', q.b, 'an', x.name, 'bn', y.name, 'gym', g.name, 'n', q.n, 'quick', q.quick, 'last', to_char(q.last at time zone 'Europe/Athens', 'FMDD Mon')) order by q.quick desc, q.last desc), '[]') from (
    select least(s.spotter_id, s.lifter_id) a, greatest(s.spotter_id, s.lifter_id) b, count(*) n, count(*) filter (where private.quick(s)) quick, max(s.done_at) last
    from public.spots s left join private.pair_ok k on k.a = least(s.spotter_id, s.lifter_id) and k.b = greatest(s.spotter_id, s.lifter_id)
    where s.status = 'done' and s.spotter_id is not null and s.lifter_id is not null and s.done_at > greatest(now() - interval '60 days', coalesce(k.at, '-infinity')) group by 1, 2 having count(*) filter (where private.quick(s)) >= 2 order by quick desc limit 50) q
  join public.profiles x on x.id = q.a join public.profiles y on y.id = q.b join public.gyms g on g.id = x.gym_id $$;
-- Finished spots, and those the owner took back (cancelled after they were done).
create function public.owner_spots(p_a uuid default null, p_b uuid default null, p_gym uuid default null, p_skip int default 0) returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.only_owner();
  return jsonb_build_object('odd', private.odd_pairs(), 'list', coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'day', to_char(q.done_at at time zone 'Europe/Athens', 'FMDD Mon YYYY, HH24:MI'), 'gym', g.name, 'place', q.place, 'sid', x.id, 'sn', x.name, 'lid', y.id, 'ln', y.name,
      'secs', extract(epoch from q.done_at - q.accepted_at)::int, 'quick', q.status = 'done' and (select private.quick(o) from public.spots o where o.id = q.id), 'off', q.status = 'cancelled', 'of', q."of") order by q.done_at desc)
    from (select s.*, t."of" from (select s.id, count(*) over () "of" from public.spots s where s.done_at is not null and s.status in ('done', 'cancelled') and (p_gym is null or s.gym_id = p_gym) and (p_a is null or p_a in (s.spotter_id, s.lifter_id)) and (p_b is null or p_b in (s.spotter_id, s.lifter_id)) order by s.done_at desc limit 50 offset greatest(p_skip, 0)) t join public.spots s on s.id = t.id) q
    join public.gyms g on g.id = q.gym_id left join public.profiles x on x.id = q.spotter_id left join public.profiles y on y.id = q.lifter_id), '[]'));
end $$;
-- One side of a spot that is taken back. Another real spot of that week can take its place; if the week is no longer finished, its 5% goes too.
create function private.uncount(p_user uuid, p_partner uuid, p_week date, p_gym uuid) returns void language plpgsql set search_path = '' as $$
declare p public.profiles; tz text; was int; n int; x uuid;
begin
  if p_user is null then return; end if;
  perform private.roll_week(p_user);
  select * into p from public.profiles where id = p_user for update;
  select g.tz into tz from public.gyms g where g.id = p_gym;
  if exists (select 1 from public.spots s where s.status = 'done' and p_user in (s.spotter_id, s.lifter_id) and p_partner in (s.spotter_id, s.lifter_id) and date_trunc('week', s.done_at at time zone tz)::date = p_week) then return; end if;
  select count(*) + (p_week = p.first_week)::int into was from public.week_partners where user_id = p_user and week_start = p_week;
  delete from public.week_partners where user_id = p_user and week_start = p_week and partner_id = p_partner;
  if not found then return; end if;
  n := was - 1;
  for x in select o from (select case when s.spotter_id = p_user then s.lifter_id else s.spotter_id end o, min(s.done_at) d from public.spots s where s.status = 'done' and p_user in (s.spotter_id, s.lifter_id) and date_trunc('week', s.done_at at time zone tz)::date = p_week group by 1) q where o is not null order by d loop
    exit when n >= 2;
    insert into public.week_partners (user_id, week_start, partner_id) values (p_user, p_week, x) on conflict do nothing;
    if found then n := n + 1; end if;
  end loop;
  if was >= 2 and n < 2 then
    update public.profiles set streak = greatest(0, streak - 1), discount = greatest(0, discount - 5), gift = gift and week_start <> p_week where id = p_user;
  end if;
end $$;
create function public.owner_spot_off(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare s public.spots; w date;
begin
  perform private.only_owner();
  select * into s from public.spots where id = p_id for update;
  if s.id is null or s.status <> 'done' then raise exception 'too_late'; end if;
  update public.spots set status = 'cancelled' where id = p_id;
  select date_trunc('week', s.done_at at time zone g.tz)::date into w from public.gyms g where g.id = s.gym_id;
  perform private.uncount(s.spotter_id, s.lifter_id, w, s.gym_id); perform private.uncount(s.lifter_id, s.spotter_id, w, s.gym_id);
  perform private.notify(p.id, 'A spot doesn’t count any more', 'We took back the one with ' || coalesce(o.name, 'someone') || '.', 'spot', 86400) from public.profiles p left join public.profiles o on o.id in (s.spotter_id, s.lifter_id) and o.id <> p.id where p.id in (s.spotter_id, s.lifter_id);
  perform private.pulse(s.gym_id);
  perform private.note('Took back a spot of', coalesce((select string_agg(name, ' and ' order by name) from public.profiles where id in (s.spotter_id, s.lifter_id)), ''));
end $$;
create function public.owner_pair_ok(p_a uuid, p_b uuid) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.only_owner();
  insert into private.pair_ok (a, b) values (least(p_a, p_b), greatest(p_a, p_b)) on conflict (a, b) do update set at = now();
  perform private.note('Found nothing wrong with', (select string_agg(name, ' and ' order by name) from public.profiles where id in (p_a, p_b)));
end $$;

-- ---------- Money ----------
create or replace function public.owner_use_off(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare u private.uses;
begin
  perform private.only_owner();
  select * into u from private.uses where id = p_id and status in ('open', 'confirmed') for update;
  if u.id is null then raise exception 'too_late'; end if;
  update private.uses set status = case when u.status = 'open' then 'cancelled' else 'returned' end where id = p_id;
  if u.bill_id is not null then insert into private.credits (use_id, shop_id, amount) values (u.id, u.shop_id, u.fee); end if;
  -- The ambassador already has this money, so it comes off their next payment.
  if u.payout_id is not null and u.amb_eur > 0 then insert into private.adjusts (amb_id, amount, note, use_id) values (u.amb_id, -u.amb_eur, 'A purchase was returned', u.id); end if;
  if u.user_id is not null then perform private.give_back(u.user_id, u.pct, u.coupon); perform private.pulse((select gym_id from public.profiles where id = u.user_id)); end if;
  perform private.note('Took back a sale at', (select name from private.shops where id = u.shop_id));
end $$;
create function public.owner_use_on(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare u private.uses;
begin
  perform private.only_owner();
  select * into u from private.uses where id = p_id and status = 'returned' for update;
  if u.id is null or exists (select 1 from private.credits where use_id = p_id and bill_id is not null) or exists (select 1 from private.adjusts where use_id = p_id and payout_id is not null) then raise exception 'too_late'; end if;
  delete from private.credits where use_id = p_id; delete from private.adjusts where use_id = p_id;
  update private.uses set status = 'confirmed' where id = p_id;
  if u.user_id is not null then
    if u.coupon then update public.profiles set coupon_used_at = u.confirmed_at where id = u.user_id; else update public.profiles set discount = greatest(0, discount - u.pct) where id = u.user_id; end if;
    perform private.pulse((select gym_id from public.profiles where id = u.user_id));
  end if;
  perform private.note('Put back a sale at', (select name from private.shops where id = u.shop_id));
end $$;
-- A wrong amount typed at the till. The percentages stay those of that day.
create function public.owner_use_fix(p_id uuid, p_before numeric) returns void language plpgsql security definer set search_path = '' as $$
declare u private.uses; b numeric(10,2) := round(p_before, 2); o numeric(10,2); f numeric(10,2);
begin
  perform private.only_owner();
  select * into u from private.uses where id = p_id and status = 'confirmed' for update;
  if u.id is null or u.bill_id is not null then raise exception 'too_late'; end if;
  if b is null or b <= 0 or b > 5000 then raise exception 'bad_amount'; end if;
  o := least(round(b * u.pct / 100, 2), coalesce((select max_off from private.shops where id = u.shop_id), 99999)); f := round((b - o) * u.fee_pct / 100, 2);
  update private.uses set before = b, off = o, paid = b - o, fee = f, amb_eur = coalesce(round(f * amb_pct / 100, 2), 0) where id = p_id;
  perform private.note('Changed the amount of a sale from ' || private.eur(u.before) || ' to ' || private.eur(b) || ' at', (select name from private.shops where id = u.shop_id));
end $$;
create or replace function public.owner_bill(p_shop uuid) returns void language plpgsql security definer set search_path = '' as $$
declare b uuid; k numeric(12,2);
begin
  perform private.only_owner();
  perform 1 from private.shops where id = p_shop for update;
  select coalesce(sum(amount), 0) into k from private.credits where shop_id = p_shop and bill_id is null;
  insert into private.bills (shop_id, n, sales, amount) select p_shop, count(*), sum(paid), sum(fee) - k from private.uses where shop_id = p_shop and status = 'confirmed' and bill_id is null and ready_at <= now() having count(*) > 0 and sum(fee) - k > 0 returning id into b;
  if b is null then raise exception 'nothing_yet'; end if;
  update private.uses set bill_id = b where shop_id = p_shop and status = 'confirmed' and bill_id is null and ready_at <= now();
  update private.credits set bill_id = b where shop_id = p_shop and bill_id is null;
  perform private.note('Closed a bill for', (select name from private.shops where id = p_shop));
end $$;
-- One step back: a paid bill becomes unpaid, an unpaid bill opens again.
create function public.owner_bill_undo(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare b private.bills;
begin
  perform private.only_owner();
  select * into b from private.bills where id = p_id for update;
  if b.id is null then return; end if;
  if b.paid_at is not null then
    if exists (select 1 from private.uses where bill_id = p_id and payout_id is not null) then raise exception 'amb_paid'; end if;
    update private.bills set paid_at = null where id = p_id;
  else
    -- Something of it was returned meanwhile, so the shop has seen this bill.
    if exists (select 1 from private.uses u where u.bill_id = p_id and u.status = 'returned') then raise exception 'bill_has_return'; end if;
    update private.uses set bill_id = null where bill_id = p_id; update private.credits set bill_id = null where bill_id = p_id;
    delete from private.bills where id = p_id;
  end if;
  perform private.note(case when b.paid_at is not null then 'Marked as not paid a bill of' else 'Opened again the bill of' end, (select name from private.shops where id = b.shop_id));
end $$;
create function public.owner_pay_undo(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare o private.payouts; a private.ambassadors;
begin
  perform private.only_owner();
  select * into o from private.payouts where id = p_id for update;
  if o.id is null then return; end if;
  if exists (select 1 from private.adjusts j join private.uses u on u.id = j.use_id where u.payout_id = p_id) then raise exception 'too_late'; end if;
  select * into a from private.ambassadors where id = o.amb_id;
  update private.uses set payout_id = null where payout_id = p_id; update private.adjusts set payout_id = null where payout_id = p_id;
  delete from private.payouts where id = p_id;
  if a.user_id is not null then perform private.notify(a.user_id, 'Your payment isn’t on its way yet', 'We marked ' || private.eur(o.amount) || ' as paid by mistake.', 'amb', 259200); end if;
  perform private.note('Took back the payment of ' || private.eur(o.amount) || ' to', a.name);
end $$;

-- ---------- People ----------
create function public.owner_person_set(p_id uuid, p_name text, p_gym uuid, p_discount int) returns void language plpgsql security definer set search_path = '' as $$
declare p public.profiles; w text[] := '{}';
begin
  perform private.only_owner();
  perform private.roll_week(p_id);
  select * into p from public.profiles where id = p_id for update;
  if p.id is null then return; end if;
  if char_length(btrim(p_name)) not between 1 and 14 then raise exception 'bad_name'; end if;
  if p_discount not in (0, 5, 10, 15, 20) or not exists (select 1 from public.gyms where id = p_gym) then raise exception 'bad_pct'; end if;
  if btrim(p_name) <> p.name then w := w || 'name'::text; end if;
  if p_discount <> p.discount then w := w || ('discount from ' || p.discount || '% to ' || p_discount || '%'); end if;
  if p_gym <> p.gym_id then
    w := w || 'gym'::text;
    delete from public.live where user_id = p_id;
    update public.spots set status = 'cancelled' where status in ('asked', 'going') and p_id in (spotter_id, lifter_id);
    update private.uses set status = 'cancelled' where user_id = p_id and status = 'open' and kind = 'till';
  end if;
  if w = '{}' then return; end if;
  update public.profiles set name = btrim(p_name), gym_id = p_gym, discount = p_discount where id = p_id;
  perform private.pulse(p.gym_id); if p_gym <> p.gym_id then perform private.pulse(p_gym); end if;
  perform private.notify(p_id, 'We changed your profile', case when p_gym <> p.gym_id then 'You’re at ' || (select name from public.gyms where id = p_gym) || ' now.' when p_discount <> p.discount then 'Your discount is ' || p_discount || '% now.' else 'Your name is ' || btrim(p_name) || ' now.' end, 'profile', 86400);
  perform private.note('Changed the ' || array_to_string(w, ' and ') || ' of', btrim(p_name));
end $$;
drop function public.owner_send(uuid, text, text);
create function public.owner_send(p_gym uuid, p_title text, p_body text, p_user uuid default null) returns int language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  perform private.only_owner();
  insert into private.notices (gym_id, title, body, user_id) values (case when p_user is null then p_gym end, btrim(p_title), btrim(p_body), p_user);
  select count(private.send1(p.id, btrim(p_title), left(btrim(p_body), 160))) into n from public.profiles p where case when p_user is not null then p.id = p_user else p_gym is null or p.gym_id = p_gym end;
  perform private.note('Sent “' || btrim(p_title) || '” to', coalesce((select name from public.profiles where id = p_user), (select name from public.gyms where id = p_gym), 'everyone'));
  return n;
end $$;
create function private.send1(p_id uuid, p_title text, p_body text) returns int language plpgsql set search_path = '' as $$
begin perform private.notify(p_id, p_title, p_body, 'news', 86400); return 1; end $$;
-- Only a gym that nobody ever used. The others are hidden instead.
create function public.owner_gym_delete(p_gym uuid) returns void language plpgsql security definer set search_path = '' as $$
declare v text;
begin
  perform private.only_owner();
  begin
    delete from public.gyms where id = p_gym returning name into v;
  exception when foreign_key_violation then raise exception 'gym_used'; end;
  if v is not null then perform private.note('Deleted the gym', v); end if;
end $$;

do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.my_state(double precision,double precision)'::regprocedure);
  b := replace(f, 'where (x.gym_id is null or x.gym_id = p.gym_id)', 'where (x.user_id = p.id or x.user_id is null and (x.gym_id is null or x.gym_id = p.gym_id))');
  if b = f then raise exception 'my_state'; end if; execute b;
  f := pg_get_functiondef('public.owner_money()'::regprocedure);
  b := replace(f, 'u.bill_id is null and u.ready_at <= now()),', 'u.bill_id is null and u.ready_at <= now()) - (select coalesce(sum(k.amount), 0) from private.credits k where k.shop_id = s.id and k.bill_id is null), ''credit'', (select coalesce(sum(k.amount), 0) from private.credits k where k.shop_id = s.id and k.bill_id is null),');
  if b = f then raise exception 'owner_money'; end if; execute b;
  f := pg_get_functiondef('private.amb_stats(uuid)'::regprocedure);
  b := replace(f, 'jsonb_build_object(''day'', to_char(created_at, ''FMDD Mon YYYY'')', 'jsonb_build_object(''id'', id, ''day'', to_char(created_at, ''FMDD Mon YYYY'')');
  if b = f then raise exception 'amb_stats'; end if; execute b;
  f := pg_get_functiondef('public.owner_overview()'::regprocedure);
  b := replace(f, '''joins'', private.joins(),', '''joins'', private.joins(), ''odd'', jsonb_array_length(private.odd_pairs()),');
  if b = f then raise exception 'owner_overview'; end if; execute b;
  f := pg_get_functiondef('public.owner_person(uuid)'::regprocedure);
  b := replace(f, '''gym'', g.name,', '''gym'', g.name, ''gid'', g.id,');
  if b = f then raise exception 'owner_person'; end if; execute b;
end $do$;

revoke execute on all functions in schema private from public, anon, authenticated;
grant execute on function private.can_see_face(text), private.owner_ok() to authenticated;
do $do$
declare r record;
begin
  for r in select p.oid::regprocedure s from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('owner_spots', 'owner_spot_off', 'owner_pair_ok', 'owner_use_off', 'owner_use_on', 'owner_use_fix', 'owner_bill', 'owner_bill_undo', 'owner_pay_undo', 'owner_person_set', 'owner_send', 'owner_gym_delete') loop
    execute format('revoke execute on function %s from public, anon, authenticated', r.s);
    execute format('grant execute on function %s to authenticated', r.s);
  end loop;
end $do$;
