-- Rückweg zu supabase/migrations/202701011100_birthdays_berlin_day.sql:
-- Geburtstage wieder nach dem UTC-Tag finden (Stand supabase/sql/select_todays_birthdays.sql).
create or replace function public.select_todays_birthdays(p_month int, p_day int)
returns table (id bigint, "firstName" text, "lastName" text, birthday timestamptz, "tenantId" bigint, "appId" text)
language sql stable security invoker set search_path = public
as $$
  select id, "firstName", "lastName", birthday, "tenantId", "appId"
  from public.player
  where "left" is null and pending is false and "correctBirthday" is true and birthday is not null
    and extract(month from birthday at time zone 'UTC') = p_month
    and extract(day   from birthday at time zone 'UTC') = p_day;
$$;
revoke all on function public.select_todays_birthdays(int, int) from public;
revoke all on function public.select_todays_birthdays(int, int) from anon, authenticated;
grant execute on function public.select_todays_birthdays(int, int) to service_role;
drop index if exists public.player_birthday_berlin_md_idx;
create index if not exists player_birthday_md_idx
  on public.player ((extract(month from (birthday at time zone 'UTC'))), (extract(day from (birthday at time zone 'UTC'))))
  where "left" is null and "correctBirthday" is true and birthday is not null;
