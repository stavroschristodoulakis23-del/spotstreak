-- The wish has its own page. The list says what this account asked for; a gym that is already here is matched at once.
create or replace function public.ask_gym(p_name text) returns void language plpgsql security definer set search_path = '' as $$
declare n text := regexp_replace(btrim(coalesce(p_name, '')), '\s+', ' ', 'g'); k text := private.gym_key(n); g uuid;
begin
  if auth.uid() is null then raise exception 'signed_out'; end if;
  if n = '' then delete from private.gym_asks where user_id = auth.uid(); return; end if;
  if length(n) not between 2 and 60 or length(k) < 2 then raise exception 'bad_name'; end if;
  select x.id into g from public.gyms x where x.open and (k = private.gym_key(x.name) or length(private.gym_key(x.name)) >= 4 and starts_with(k, private.gym_key(x.name)))
    order by k = private.gym_key(x.name) desc, length(x.name) desc limit 1;
  insert into private.gym_asks (user_id, name, key, gym_id, sent_at) values (auth.uid(), n, k, g, case when g is not null then now() end)
    on conflict (user_id) do update set name = excluded.name, key = excluded.key, created_at = now(), gym_id = excluded.gym_id, sent_at = excluded.sent_at;
end $$;
create or replace function public.gym_list(p_code text default null) returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('gyms', coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'phase', private.phase(g.id), 'opens', private.opens(g.id),
      'members', (select count(*) from public.profiles m where m.gym_id = g.id)) order by g.name) from public.gyms g where g.open), '[]'),
    'invite', (select jsonb_build_object('name', i.name, 'gym', i.gym_id) from public.profiles i where i.invite_code = p_code),
    'ask', (select jsonb_build_object('name', a.name, 'gym', a.gym_id, 'told', a.endpoint is not null) from private.gym_asks a where a.user_id = auth.uid())) $$;
