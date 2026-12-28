-- No waiting before a gym opens: "it is here" is said only about a gym that is open now. Any other goes on the list for the email.
do $do$
declare f text := pg_get_functiondef('public.wait_gym(text,text)'::regprocedure); b text;
begin
  b := replace(f, 'g.opens_at is not null', 'g.opens_at <= now()');
  if b = f then raise exception 'wait_gym'; end if; execute b;
end $do$;
