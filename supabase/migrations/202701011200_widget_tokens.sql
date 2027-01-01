-- widget_tokens: access of the iOS widget "Nächster Termin" (CarPlay) to the
-- Edge Function next-event-widget. The widget runs without the app and so
-- without a login session: the app asks the function for a random token (with
-- the user's JWT) and hands it to the widget. Only the SHA-256 hash is stored.
-- The token can read the account's own next Termine and answer them, nothing
-- else. It is deleted on logout and no longer valid after 180 days without use.
--
-- Only the service role (the Edge Function) reads or writes this table: RLS
-- on, no policies, no grants. Not tenant-scoped: it belongs to the account,
-- the function reads the account's groups itself.

create table if not exists public.widget_tokens (
  token_hash text primary key check (token_hash ~ '^[0-9a-f]{64}$'),
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  last_used_at timestamptz not null default now()
);

create index if not exists widget_tokens_user_id_idx on public.widget_tokens (user_id, last_used_at);

alter table public.widget_tokens enable row level security;
revoke all on public.widget_tokens from public, anon, authenticated;
grant select, insert, update, delete on public.widget_tokens to service_role;
