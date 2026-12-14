-- quick_processor: cooldown and hourly limit of the Edge Function
-- `quick-processor` (notifications to the leaders about sign-ins, sign-outs,
-- notes and pauses).
-- Run once before deploying that function version; without it every call is
-- refused (function missing → the check fails, the function answers 500).
--
-- quick_processor_sends + quick_processor_take: one notification per key
-- (person_attendances row, type and changed_at, or player pause entry)
-- within the cooldown,
-- and a limit per account and hour. Only the service role (the Edge
-- Function) reads or writes it: RLS on, no policies, the function is not
-- executable by anon/authenticated. Only keys and times are stored.
--
-- Rollback:
--   drop function if exists public.quick_processor_take(text, text, integer, integer);
--   drop table if exists public.quick_processor_sends;

create table if not exists public.quick_processor_sends (
  id bigint generated always as identity primary key,
  key text not null,
  "userId" text,
  sent_at timestamptz not null default now()
);

alter table public.quick_processor_sends enable row level security;
revoke all on table public.quick_processor_sends from anon, authenticated;

create index if not exists quick_processor_sends_key_idx
  on public.quick_processor_sends (key, sent_at desc);
create index if not exists quick_processor_sends_user_idx
  on public.quick_processor_sends ("userId", sent_at desc);
create index if not exists quick_processor_sends_sent_idx
  on public.quick_processor_sends (sent_at);

-- Takes one send for [p_key]: false when [p_key] was sent within
-- [p_cooldown_seconds] or when [p_user_id] (null = internal caller, no hourly
-- limit) already sent [p_user_hour_limit] times in the last hour. Locks the
-- key first, then the account, so two parallel calls never both pass.
create or replace function public.quick_processor_take(
  p_key text,
  p_user_id text,
  p_cooldown_seconds integer,
  p_user_hour_limit integer
) returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  user_sends integer;
begin
  perform pg_advisory_xact_lock(hashtext('quick_processor_key'), hashtext(p_key));
  if p_user_id is not null then
    perform pg_advisory_xact_lock(hashtext('quick_processor_user'), hashtext(p_user_id));
  end if;

  if exists (
    select 1 from public.quick_processor_sends
    where key = p_key and sent_at > now() - make_interval(secs => p_cooldown_seconds)
  ) then
    return false;
  end if;

  if p_user_id is not null then
    select count(*) into user_sends
      from public.quick_processor_sends
      where "userId" = p_user_id and sent_at > now() - interval '1 hour';
    if user_sends >= p_user_hour_limit then
      return false;
    end if;
  end if;

  insert into public.quick_processor_sends (key, "userId") values (p_key, p_user_id);

  -- Only the last day is needed.
  delete from public.quick_processor_sends where sent_at < now() - interval '1 day';
  return true;
end;
$$;

revoke all on function public.quick_processor_take(text, text, integer, integer) from public, anon, authenticated;
grant execute on function public.quick_processor_take(text, text, integer, integer) to service_role;
