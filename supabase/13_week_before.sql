-- One more message, a week before the opening. A moved date says so.
alter table public.gyms add column told_week timestamptz;
update public.gyms set told_week = opens_at where opens_at is not null;
create or replace function private.opening_news() returns void language plpgsql set search_path = '' as $$
declare g record; o timestamp; d text; h text; n int;
begin
  for g in select * from public.gyms where opens_at > now() or told_open is distinct from opens_at for update skip locked loop
    continue when g.opens_at is null;
    o := g.opens_at at time zone g.tz;
    h := to_char(o, case when extract(minute from o) = 0 then 'FMHH12 AM' else 'FMHH12:MI AM' end);
    n := o::date - (now() at time zone g.tz)::date;
    d := case when n = 0 then 'today' when n = 1 then 'tomorrow' when n < 7 then to_char(o, 'FMDay') else to_char(o, 'FMDay FMDD Mon') end;
    if g.opens_at <= now() then
      perform private.notify(m.id, 'It’s on', 'Be one of the first to go live at ' || g.name || '.', 'opening', 10800) from public.profiles m where m.gym_id = g.id;
      update public.gyms set told_open = g.opens_at where id = g.id;
    elsif g.told_day is distinct from g.opens_at then
      perform private.notify(m.id, case when g.told_day > now() then 'New day: ' || d || ', ' || h else 'We start ' || d || ' at ' || h end, 'First spots at ' || g.name || '.', 'opening', 86400) from public.profiles m where m.gym_id = g.id;
      update public.gyms set told_day = g.opens_at, told_week = case when g.opens_at < now() + interval '9 days' then g.opens_at end, told_24 = case when g.opens_at < now() + interval '30 hours' then g.opens_at end,
        told_hour = case when g.opens_at < now() + interval '90 minutes' then g.opens_at end where id = g.id;
    elsif g.told_week is distinct from g.opens_at and g.opens_at between now() + interval '5 days' and now() + interval '7 days' then
      perform private.notify(m.id, 'One week to go', 'Bring your training partner. First spots ' || to_char(o, 'FMDay') || ', ' || h || '.', 'opening', 86400) from public.profiles m where m.gym_id = g.id;
      update public.gyms set told_week = g.opens_at where id = g.id;
    elsif g.told_24 is distinct from g.opens_at and g.opens_at <= now() + interval '24 hours' then
      select count(*) into n from public.profiles m where m.gym_id = g.id and m.photo_path is not null;
      perform private.notify(m.id, initcap(d) || ', ' || h, case when n >= 30 then n || ' people are in at ' else 'First spots at ' end || g.name || '.', 'opening', 43200) from public.profiles m where m.gym_id = g.id;
      update public.gyms set told_24 = g.opens_at where id = g.id;
    elsif g.told_hour is distinct from g.opens_at and g.opens_at <= now() + interval '1 hour' then
      perform private.notify(m.id, 'One hour to go', 'Pack your bag. First spots at ' || h || '.', 'opening', 3600) from public.profiles m where m.gym_id = g.id;
      update public.gyms set told_hour = g.opens_at where id = g.id;
    end if;
  end loop;
  delete from private.outbox where created_at < now() - interval '2 days';
end $$;
