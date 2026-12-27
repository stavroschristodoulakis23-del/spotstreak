-- One hour before opening: the gym's name instead of the bag.
do $$
declare f text := pg_get_functiondef('private.opening_news()'::regprocedure); a text := '''Pack your bag. First spots at '' || h || ''.'''; b text := '''See you at '' || g.name || ''.''';
begin
  if position(a in f) = 0 then raise exception 'opening_news: line not found'; end if;
  execute replace(f, a, b);
end $$;
