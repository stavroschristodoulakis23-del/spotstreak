-- Reports reach the owner, who closes them: no action, or the account is closed with a reason the person can read.
alter table public.reports add column closed_at timestamptz, add column removed boolean;
create table private.bans (key text primary key, name text not null, reason text not null check (reason in ('uncomfortable', 'unsafe', 'no_show', 'fake_photo')), created_at timestamptz not null default now());
alter table private.bans enable row level security;
revoke all on private.bans from public, anon, authenticated;

-- The address itself is not kept, only its fingerprint, so a closed account can't simply start again.
create function private.mail_key(p_user uuid) returns text language sql stable set search_path = '' as $$
  select encode(sha256(convert_to(lower(email), 'UTF8')), 'hex') from auth.users where id = p_user $$;
create function private.ban_of(p_user uuid) returns text language sql stable set search_path = '' as $$
  select b.reason from private.bans b where b.key = private.mail_key(p_user) $$;
create function public.my_ban() returns text language sql stable security definer set search_path = '' as $$ select private.ban_of(auth.uid()) $$;

create or replace function private.me() returns public.profiles language plpgsql stable set search_path = '' as $$
declare p public.profiles;
begin
  select * into p from public.profiles where id = auth.uid();
  if p.id is null then raise exception 'no_profile'; end if;
  if private.ban_of(p.id) is not null then raise exception 'account_closed'; end if;
  return p;
end $$;
create function private.no_return() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if private.ban_of(new.id) is not null then raise exception 'account_closed'; end if;
  return new;
end $$;
create trigger no_return before insert on public.profiles for each row execute function private.no_return();

create or replace function private.notify(p_user uuid, p_title text, p_body text, p_tag text, p_ttl int) returns void language plpgsql set search_path = '' as $$
declare v uuid;
begin
  if not exists (select 1 from private.push_subs where user_id = p_user) or p_tag <> 'closed' and private.ban_of(p_user) is not null then return; end if;
  insert into private.outbox (user_id, title, body, tag, ttl) values (p_user, p_title, p_body, p_tag, p_ttl) returning id into v;
  perform net.http_post(url := 'https://xzrcdqmdutdnhxuxftil.supabase.co/functions/v1/push', body := jsonb_build_object('id', v));
exception when others then raise warning 'notify: %', sqlerrm; -- a failed notification never blocks a spot
end $$;
create function private.on_report() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform private.notify(p.id, 'New report', 'Open My gyms to read it.', 'report', 86400) from public.profiles p join auth.users u on u.id = p.id join private.owners o on o.email = lower(u.email);
  return null;
end $$;
create trigger on_report after insert on public.reports for each row execute function private.on_report();

create function public.owner_reports() returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.is_owner() then raise exception 'owner_only'; end if;
  return jsonb_build_object(
    'open', coalesce((select jsonb_agg(jsonb_build_object('id', r.id, 'who', t.id, 'name', t.name, 'photo', t.photo_path, 'gym', g.name, 'reason', r.reason, 'from', f.name, 'spot', r.spot_id is not null,
      'days', (now() at time zone g.tz)::date - (r.created_at at time zone g.tz)::date,
      'people', (select count(distinct x.reporter_id) from public.reports x where x.reported_id = t.id)) order by r.created_at)
      from public.reports r join public.profiles t on t.id = r.reported_id join public.gyms g on g.id = t.gym_id left join public.profiles f on f.id = r.reporter_id where r.closed_at is null), '[]'),
    'closed', coalesce((select jsonb_agg(jsonb_build_object('key', b.key, 'name', b.name, 'reason', b.reason) order by b.created_at desc) from private.bans b), '[]'));
end $$;
create function public.close_report(p_id bigint, p_remove boolean) returns void language plpgsql security definer set search_path = '' as $$
declare r public.reports; t public.profiles;
begin
  if not private.is_owner() then raise exception 'owner_only'; end if;
  select * into r from public.reports where id = p_id and closed_at is null for update;
  if r.id is null then return; end if;
  select * into t from public.profiles where id = r.reported_id;
  if p_remove and t.id is not null then
    if t.id = auth.uid() then raise exception 'not_yourself'; end if;
    insert into private.bans (key, name, reason) values (private.mail_key(t.id), t.name, r.reason) on conflict (key) do nothing;
    delete from public.live where user_id = t.id;
    update public.spots set status = 'cancelled' where status in ('asked', 'going') and t.id in (spotter_id, lifter_id);
    perform private.notify(t.id, 'Your account is closed', 'Open SpotStreak to see why.', 'closed', 86400);
    perform private.pulse(t.gym_id);
  end if;
  for r in update public.reports set closed_at = now(), removed = p_remove where closed_at is null and (id = p_id or p_remove and reported_id = t.id) returning * loop
    perform private.notify(r.reporter_id, 'We checked your report', case when p_remove then 'We closed that account.' else 'We didn’t close the account. You still won’t see each other.' end, 'report', 86400);
  end loop;
end $$;
create function public.lift_ban(p_key text) returns void language plpgsql security definer set search_path = '' as $$
begin
  if not private.is_owner() then raise exception 'owner_only'; end if;
  delete from private.bans where key = p_key;
end $$;

-- The owner sees the photo of someone with an open report.
create or replace function private.can_see_face(p_owner text) returns boolean language sql stable security definer set search_path = '' as $$
  select p_owner = auth.uid()::text or exists (
    select 1 from public.profiles o join public.profiles m on m.id = auth.uid() where o.id::text = p_owner and not private.is_blocked(m.id, o.id)
      and ((o.gym_id = m.gym_id and exists (select 1 from public.live l where l.user_id = o.id and l.last_seen > now() - interval '2 hours'))
        or exists (select 1 from public.spots s where s.status in ('asked','going','done') and ((s.spotter_id = o.id and s.lifter_id = m.id) or (s.spotter_id = m.id and s.lifter_id = o.id)))))
    or (private.is_owner() and exists (select 1 from public.reports r where r.reported_id::text = p_owner and r.closed_at is null)) $$;

-- What the privacy policy promises about time.
create function private.tidy() returns void language sql set search_path = '' as $$
  delete from public.reports where closed_at < now() - interval '12 months';
  delete from private.bans where created_at < now() - interval '24 months';
  delete from private.gym_asks where created_at < now() - interval '12 months' $$;

revoke execute on function private.mail_key(uuid), private.ban_of(uuid), private.no_return(), private.on_report(), private.tidy(), private.notify(uuid, text, text, text, int) from public, anon, authenticated;
revoke execute on function public.my_ban(), public.owner_reports(), public.close_report(bigint, boolean), public.lift_ban(text) from public, anon, authenticated;
grant execute on function public.my_ban(), public.owner_reports(), public.close_report(bigint, boolean), public.lift_ban(text) to authenticated;
-- The first sign-up function did not ask for the year of birth. Nobody may call it any more.
revoke execute on function public.create_profile(text, uuid, boolean, text, text) from public, anon, authenticated;
select cron.schedule('tidy', '17 3 * * *', 'select private.tidy()');
