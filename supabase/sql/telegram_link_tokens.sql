-- telegram_link_tokens: one-time tokens for linking Telegram to an account
-- (attendix-bot, supabase/functions/attendix-bot/link.ts). Run once, manually,
-- BEFORE deploying the new attendix-bot; without the table the app cannot
-- create a link.
--
-- The app asks attendix-bot (action 'link_token', with the user's JWT) for a
-- link. The bot stores only the SHA-256 hash of a random token for exactly
-- that account, valid 15 minutes. "/start <token>" in Telegram marks the
-- token as used (one UPDATE: unused and not expired) and links that account.
-- Old links (?start=<userId>) are refused by the bot. Existing links
-- (notifications.telegram_chat_id) stay as they are.
--
-- Only the service role (the Edge Function) reads or writes the table: RLS
-- on, no policies, no grants for anon/authenticated. Not tenant-scoped: a
-- Telegram link belongs to the account, like the notifications row.

create table if not exists public.telegram_link_tokens (
  token_hash text primary key check (token_hash ~ '^[0-9a-f]{64}$'),
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  used_at timestamptz
);

create index if not exists telegram_link_tokens_user_id_idx on public.telegram_link_tokens (user_id);
create index if not exists telegram_link_tokens_expires_at_idx on public.telegram_link_tokens (expires_at);

alter table public.telegram_link_tokens enable row level security;
revoke all on public.telegram_link_tokens from anon, authenticated;

-- notifications.telegram_chat_id: only the bot (service role) sets a chat.
-- The policy users_manage_own_notifications lets an account update its whole
-- own row, so without this an account could put any Telegram id there
-- itself. Clearing ('' or null, "Trennen") stays allowed; any other change
-- by a signed-in user keeps the stored value instead of failing the save.
-- The Flutter app no longer sends telegram_chat_id when it saves the
-- settings. The old Ionic app still saves the whole row: a page there that
-- loaded before the bot linked the chat still clears it (as before).
create or replace function public.notifications_guard_telegram_chat_id()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user not in ('anon', 'authenticated') then
    return new;
  end if;
  if tg_op = 'INSERT' then
    if coalesce(new.telegram_chat_id, '') <> '' then
      new.telegram_chat_id := '';
    end if;
  elsif new.telegram_chat_id is distinct from old.telegram_chat_id
    and coalesce(new.telegram_chat_id, '') <> '' then
    new.telegram_chat_id := old.telegram_chat_id;
  end if;
  return new;
end;
$$;

drop trigger if exists notifications_guard_telegram_chat_id on public.notifications;
create trigger notifications_guard_telegram_chat_id
  before insert or update of telegram_chat_id on public.notifications
  for each row execute function public.notifications_guard_telegram_chat_id();

-- Check (as the SQL editor's postgres role):
--   select count(*) from public.telegram_link_tokens;            -- 0
--   select tgname from pg_trigger where tgname = 'notifications_guard_telegram_chat_id';
-- Roll back:
--   drop trigger if exists notifications_guard_telegram_chat_id on public.notifications;
--   drop function if exists public.notifications_guard_telegram_chat_id();
--   drop table if exists public.telegram_link_tokens;
