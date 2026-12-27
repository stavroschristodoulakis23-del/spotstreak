-- One gym at a time, one Captain who brings 50. The goal follows, so the bar can fill.
alter table public.gyms alter column need set default 50;
update public.gyms set need = 50 where need = 100;
