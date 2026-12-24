-- The owner's page on a computer: people as a table with filters, sorting and more pages, six months of money, all sales together, new people per week.
drop function public.owner_people(text, uuid);
create function public.owner_people(p_q text default '', p_gym uuid default null, p_show text default 'all', p_sort text default 'new', p_up boolean default false, p_skip int default 0) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare q text := btrim(coalesce(p_q, ''));
begin
  perform private.only_owner();
  return coalesce((select jsonb_agg(to_jsonb(t) - 'made' - 'pos' || jsonb_build_object('joined', to_char(t.made at time zone 'Europe/Athens', 'FMDD Mon YYYY')) order by t.pos) from (
    select x.*, count(*) over () as "of", row_number() over (order by
      case when p_sort = 'name' and p_up then lower(x.name) end, case when p_sort = 'name' and not p_up then lower(x.name) end desc,
      case when p_sort = 'new' and p_up then x.made end, case when p_sort in ('spots', 'streak', 'discount', 'invited') then
        case p_sort when 'spots' then x.spots when 'streak' then x.streak when 'discount' then x.discount else x.invited end * case when p_up then 1 else -1 end end,
      x.made desc, x.id) pos
    from (select p.id, p.name, g.name gym, p.photo_path is not null photo, p.created_at made, p.streak, p.discount, p.week_start >= private.monday(g.id) opened,
        (select count(*) from public.spots s where s.status = 'done' and p.id in (s.spotter_id, s.lifter_id)) spots,
        (select count(*) from public.profiles m where m.invited_by = p.id and m.photo_path is not null) invited,
        private.ban_of(p.id) is not null closed, exists (select 1 from private.ambassadors a where a.user_id = p.id and a.ended_at is null) amb
      from public.profiles p join public.gyms g on g.id = p.gym_id join auth.users u on u.id = p.id
      where (p_gym is null or p.gym_id = p_gym) and (q = '' or position('@' in q) > 0 and lower(u.email) = lower(q) or position('@' in q) = 0 and starts_with(lower(p.name), lower(q)))) x
    where case p_show when 'nophoto' then not x.photo when 'nospot' then x.spots = 0 when 'quiet' then not x.opened when 'amb' then x.amb when 'closed' then x.closed else true end
    order by pos limit 50 offset greatest(p_skip, 0)) t), '[]');
end $$;
revoke execute on function public.owner_people(text, uuid, text, text, boolean, int) from public, anon, authenticated;
grant execute on function public.owner_people(text, uuid, text, text, boolean, int) to authenticated;

create function private.joins() returns jsonb language sql stable set search_path = '' as $$
  select jsonb_agg(jsonb_build_object('w', to_char(m, 'DD Mon'), 'n', (select count(*) from public.profiles p where p.created_at >= m at time zone 'Europe/Athens' and p.created_at < (m + interval '7 days') at time zone 'Europe/Athens')) order by m)
  from generate_series(date_trunc('week', now() at time zone 'Europe/Athens') - interval '7 weeks', date_trunc('week', now() at time zone 'Europe/Athens'), interval '7 days') m $$;
create function private.money_months() returns jsonb language sql stable set search_path = '' as $$
  select jsonb_agg(jsonb_build_object('w', to_char(m, 'Mon'), 'n', t.n, 'sales', t.sales, 'fee', t.fee, 'amb', t.amb) order by m)
  from generate_series(date_trunc('month', now() at time zone 'Europe/Athens') - interval '5 months', date_trunc('month', now() at time zone 'Europe/Athens'), interval '1 month') m,
  lateral (select count(*) n, coalesce(sum(u.paid), 0) sales, coalesce(sum(u.fee), 0) fee, coalesce(sum(u.amb_eur), 0) amb from private.uses u where u.status = 'confirmed' and u.confirmed_at >= m at time zone 'Europe/Athens' and u.confirmed_at < (m + interval '1 month') at time zone 'Europe/Athens') t $$;
revoke execute on function private.joins(), private.money_months() from public, anon, authenticated;
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('public.owner_overview()'::regprocedure);
  b := replace(f, '''weeks'', private.weeks(null),', '''weeks'', private.weeks(null), ''joins'', private.joins(),');
  if b = f then raise exception 'owner_overview'; end if; execute b;
  f := pg_get_functiondef('public.owner_money()'::regprocedure);
  b := replace(f, '''total'', (select', '''months'', private.money_months(), ''total'', (select');
  if b = f then raise exception 'owner_money'; end if; execute b;
  f := pg_get_functiondef('public.owner_uses(uuid)'::regprocedure);
  b := replace(replace(f, 'where shop_id = p_shop and', 'where (p_shop is null or shop_id = p_shop) and'), '''id'', q.id,', '''id'', q.id, ''shop'', (select s.name from private.shops s where s.id = q.shop_id), ''at'', extract(epoch from coalesce(q.confirmed_at, q.created_at))::bigint,');
  if b = f or position('p_shop is null' in b) = 0 or position('''shop''' in b) = 0 then raise exception 'owner_uses'; end if; execute b;
end $do$;
