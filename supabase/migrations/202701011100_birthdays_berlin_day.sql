-- Geburtstage nach dem Kalendertag in Europe/Berlin finden, wie die App sie
-- auf „Heute“ zeigt (DateTime.toLocal). Einige Geburtstage sind als
-- Mitternacht deutscher Zeit gespeichert (z. B. 1999-12-31 23:00 UTC für den
-- 1.1.2000). Mit dem UTC-Tag kam die Geburtstags-Benachrichtigung für sie
-- einen Tag zu früh. Für die als Mitternacht UTC gespeicherten Geburtstage
-- ändert sich nichts (00:00 UTC ist in Berlin derselbe Tag).
-- Gleiche Signatur und Rückgabe wie bisher; ältere Aufrufer laufen weiter.
-- Rückweg: supabase/sql/birthdays_berlin_day_rollback.sql

create or replace function public.select_todays_birthdays(
  p_month int,
  p_day   int
)
returns table (
  id          bigint,
  "firstName" text,
  "lastName"  text,
  birthday    timestamptz,
  "tenantId"  bigint,
  "appId"     text
)
language sql
stable
security invoker
set search_path = public
as $$
  select id, "firstName", "lastName", birthday, "tenantId", "appId"
  from public.player
  where "left" is null
    and pending is false
    and "correctBirthday" is true
    and birthday is not null
    and extract(month from birthday at time zone 'Europe/Berlin') = p_month
    and extract(day   from birthday at time zone 'Europe/Berlin') = p_day;
$$;

revoke all on function public.select_todays_birthdays(int, int) from public;
revoke all on function public.select_todays_birthdays(int, int) from anon, authenticated;
grant execute on function public.select_todays_birthdays(int, int) to service_role;

drop index if exists public.player_birthday_md_idx;
create index if not exists player_birthday_berlin_md_idx
  on public.player (
    (extract(month from (birthday at time zone 'Europe/Berlin'))),
    (extract(day   from (birthday at time zone 'Europe/Berlin')))
  )
  where "left" is null and "correctBirthday" is true and birthday is not null;
