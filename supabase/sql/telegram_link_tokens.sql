-- telegram_link_tokens: one-time tokens for linking Telegram to an account
-- (attendix-bot, supabase/functions/attendix-bot/link.ts), plus the one-time
-- use of "send card" links (telegram_card_link_uses). Run once, manually,
-- BEFORE deploying the new attendix-bot; without it the app cannot create a
-- link and cards cannot be posted. Running it again does no harm.
--
-- The app asks attendix-bot (action 'link_token', with the user's JWT) for a
-- link. The bot stores only the SHA-256 hash of a random token for exactly
-- that account, valid 15 minutes. "/start <token>" in Telegram marks the
-- token as used (one UPDATE: unused and not expired) and links that account.
-- Old links (?start=<userId>) are refused by the bot. Existing links
-- (notifications.telegram_chat_id) stay as they are; check them first with
-- supabase/sql/telegram_link_audit.sql.
--
-- Only the service role (the Edge Function) reads or writes these tables:
-- RLS on, no policies, no grants for public/anon/authenticated. Not
-- tenant-scoped: a Telegram link belongs to the account, like the
-- notifications row.

create table if not exists public.telegram_link_tokens (
  token_hash text primary key check (token_hash ~ '^[0-9a-f]{64}$'),
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  used_at timestamptz
);

create index if not exists telegram_link_tokens_user_id_idx on public.telegram_link_tokens (user_id, created_at);
create index if not exists telegram_link_tokens_expires_at_idx on public.telegram_link_tokens (expires_at);

alter table public.telegram_link_tokens enable row level security;
revoke all on public.telegram_link_tokens from public, anon, authenticated;

-- Creates a link token for [p_user_id] and returns its expiry, or null when
-- the account already made [p_max] links within [p_window_seconds] (rate
-- limit; used, expired and open links all count). An advisory lock per
-- account serialises parallel calls, so the limit holds and only one link is
-- ever open: earlier open links of the account stop working. Rows that
-- expired more than a day ago are deleted (they count for the limit until
-- then; the window is far shorter).
create or replace function public.telegram_link_token_issue(
  p_user_id uuid,
  p_token_hash text,
  p_ttl_seconds integer,
  p_max integer,
  p_window_seconds integer
)
returns timestamptz
language plpgsql
security definer
set search_path = public
as $$
declare
  v_count integer;
  v_expires timestamptz := now() + make_interval(secs => p_ttl_seconds);
begin
  perform pg_advisory_xact_lock(hashtextextended('telegram_link_tokens:' || p_user_id::text, 0));
  select count(*) into v_count
    from public.telegram_link_tokens
    where user_id = p_user_id
      and created_at > now() - make_interval(secs => p_window_seconds);
  if v_count >= p_max then
    return null;
  end if;
  update public.telegram_link_tokens
    set expires_at = now()
    where user_id = p_user_id and used_at is null and expires_at > now();
  insert into public.telegram_link_tokens (token_hash, user_id, expires_at)
    values (p_token_hash, p_user_id, v_expires);
  delete from public.telegram_link_tokens where expires_at < now() - interval '1 day';
  return v_expires;
end;
$$;

revoke all on function public.telegram_link_token_issue(uuid, text, integer, integer, integer) from public, anon, authenticated;
grant execute on function public.telegram_link_token_issue(uuid, text, integer, integer, integer) to service_role;

-- "Send card" links (startgroup c<id>_<expiry>_<signature>) work 30 minutes
-- and once: the bot stores the signature here before it posts the card.
create table if not exists public.telegram_card_link_uses (
  signature text primary key,
  attendance_id bigint not null,
  used_at timestamptz not null default now()
);

create index if not exists telegram_card_link_uses_used_at_idx on public.telegram_card_link_uses (used_at);

alter table public.telegram_card_link_uses enable row level security;
revoke all on public.telegram_card_link_uses from public, anon, authenticated;

-- When the bot linked the chat (for later audits; null for links made
-- before this script).
alter table public.notifications add column if not exists telegram_linked_at timestamptz;

-- notifications.telegram_chat_id / telegram_linked_at: only the bot (service
-- role) sets them. The policy users_manage_own_notifications lets an account
-- update its whole own row (and only its own), so without this an account
-- could put any Telegram id there itself. Clearing the chat ('' or null,
-- "Trennen") stays allowed; any other change by another role keeps the
-- stored value instead of failing the save. Only the roles listed below may
-- set a chat (allowlist). The Flutter app no longer sends telegram_chat_id
-- when it saves the settings. The old Ionic app still saves the whole row: a
-- page there that loaded before the bot linked the chat still clears it (as
-- before).
create or replace function public.notifications_guard_telegram_chat_id()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user in ('service_role', 'postgres', 'supabase_admin') then
    return new;
  end if;
  if tg_op = 'INSERT' then
    if coalesce(new.telegram_chat_id, '') <> '' then
      new.telegram_chat_id := '';
    end if;
    new.telegram_linked_at := null;
  else
    if new.telegram_chat_id is distinct from old.telegram_chat_id
      and coalesce(new.telegram_chat_id, '') <> '' then
      new.telegram_chat_id := old.telegram_chat_id;
    end if;
    if coalesce(new.telegram_chat_id, '') = '' then
      new.telegram_linked_at := null;
    else
      new.telegram_linked_at := old.telegram_linked_at;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists notifications_guard_telegram_chat_id on public.notifications;
create trigger notifications_guard_telegram_chat_id
  before insert or update on public.notifications
  for each row execute function public.notifications_guard_telegram_chat_id();

-- Check (as the SQL editor's postgres role):
--   select count(*) from public.telegram_link_tokens;            -- 0
--   select tgname from pg_trigger where tgname = 'notifications_guard_telegram_chat_id';
-- Roll back:
--   drop trigger if exists notifications_guard_telegram_chat_id on public.notifications;
--   drop function if exists public.notifications_guard_telegram_chat_id();
--   drop function if exists public.telegram_link_token_issue(uuid, text, integer, integer, integer);
--   drop table if exists public.telegram_card_link_uses;
--   drop table if exists public.telegram_link_tokens;
--   (notifications.telegram_linked_at can stay)
