-- The usual places get a ninth one: a single spot that people find at a glance. A gym with its own list keeps it.
do $do$
declare f text; b text;
begin
  f := pg_get_functiondef('private.places(uuid)'::regprocedure);
  b := replace(f, '"Smith machine", "Leg press"]', '"Smith machine", "Leg press", "Pull-up bar"]');
  if b = f then raise exception 'places'; end if; execute b;
end $do$;
