-- Found with 40 phones at once: "for update" also stops everyone who only points at the row (a new spot points at its gym and
-- its two people). "for no key update" keeps the same safety between two changes, and lets those through.
do $do$
declare r record; n int := 0;
begin
  for r in select p.oid, pg_get_functiondef(p.oid) d from pg_proc p where p.pronamespace in ('public'::regnamespace, 'private'::regnamespace) and p.prokind = 'f' and p.prosrc ~ '\mfor update\M' loop
    execute regexp_replace(r.d, '\mfor update\M', 'for no key update', 'g'); n := n + 1;
  end loop;
  if n = 0 then raise exception 'nothing changed'; end if;
end $do$;
-- Two people who trained together and delete their accounts in the same second: one after the other.
create or replace function public.delete_account() returns void language sql security definer set search_path = '' as $$
  select pg_advisory_xact_lock(31);
  delete from auth.users where id = auth.uid() $$;
