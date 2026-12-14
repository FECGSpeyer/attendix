-- ============================================
-- RPC select_todays_birthdays for the birthday-sync Edge Function
-- (supabase/functions/birthday-sync/index.ts).
--
-- Correction of supabase/sql/add_select_todays_birthdays.sql in the old repo
-- (FECGSpeyer/attendance): same signature and result, additionally without
-- unconfirmed applicants (pending not false, as the people list of „Heute“).
-- The Function also drops them itself, so the order of SQL and deploy does
-- not matter. Paused persons stay in, as on „Heute“.
-- Kept from the old version: only active rows (left IS NULL) with a
-- confirmed birthday, callable only by the service role. New: SECURITY
-- INVOKER instead of DEFINER.
--
-- Run in the SQL editor (idempotent, safe to repeat). Look first:
--   select pg_get_functiondef('public.select_todays_birthdays(int, int)'::regprocedure);
-- ============================================

CREATE OR REPLACE FUNCTION public.select_todays_birthdays(
  p_month int,
  p_day   int
)
RETURNS TABLE (
  id          bigint,
  "firstName" text,
  "lastName"  text,
  birthday    timestamptz,
  "tenantId"  bigint,
  "appId"     text
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  SELECT id, "firstName", "lastName", birthday, "tenantId", "appId"
  FROM public.player
  WHERE "left" IS NULL
    AND pending IS FALSE
    AND "correctBirthday" IS TRUE
    AND birthday IS NOT NULL
    AND extract(month FROM birthday AT TIME ZONE 'UTC') = p_month
    AND extract(day   FROM birthday AT TIME ZONE 'UTC') = p_day;
$$;

-- SECURITY INVOKER (was DEFINER): the only caller, the service role, reads
-- past RLS anyway, so a grant given by mistake later reads no more than
-- the caller's own RLS allows. Still nobody but the service role may call
-- it (a new function is executable by PUBLIC by default).
REVOKE ALL ON FUNCTION public.select_todays_birthdays(int, int) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.select_todays_birthdays(int, int) FROM anon, authenticated;
GRANT EXECUTE ON FUNCTION public.select_todays_birthdays(int, int) TO service_role;

-- Same index as before (the lookup stays fast as the player table grows).
CREATE INDEX IF NOT EXISTS player_birthday_md_idx
  ON public.player (
    (extract(month FROM (birthday AT TIME ZONE 'UTC'))),
    (extract(day   FROM (birthday AT TIME ZONE 'UTC')))
  )
  WHERE "left" IS NULL AND "correctBirthday" IS TRUE AND birthday IS NOT NULL;

-- Check (all three must be false, the last one true):
--   select has_function_privilege('anon', 'public.select_todays_birthdays(int, int)', 'execute'),
--          has_function_privilege('authenticated', 'public.select_todays_birthdays(int, int)', 'execute'),
--          exists (select 1 from pg_proc p, aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a
--                  where p.oid = 'public.select_todays_birthdays(int, int)'::regprocedure and a.grantee = 0),
--          has_function_privilege('service_role', 'public.select_todays_birthdays(int, int)', 'execute');
