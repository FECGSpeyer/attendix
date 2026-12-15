-- telegram_link_audit: checks the Telegram links (notifications.telegram_chat_id)
-- that exist from before the one-time links (telegram_link_tokens.sql). READ
-- ONLY: every query only selects. Run it manually in the SQL editor BEFORE
-- deploying the new attendix-bot (and again after a few days if you like),
-- look at the results, and only then reset single links by hand (bottom).
--
-- Why: before, a link could be made for any account without the account
-- having asked for it. Such a link stays in place until it is cleared. Its
-- chat gets that account's notifications and acts for the account's persons
-- on Termin cards in Telegram.
--
-- A private chat id from the bot is the person's Telegram user id: a
-- positive number. Several accounts with the same chat are normal for one
-- person with several accounts (e.g. parent + own account), but worth a
-- look, above all when an Admin/leader account is among them.

-- 1. Chats linked to more than one account, with e-mail and leader roles.
select
  n.telegram_chat_id,
  count(*) over (partition by n.telegram_chat_id) as accounts,
  n.id as user_id,
  u.email,
  u.created_at as account_created,
  u.last_sign_in_at,
  (select string_agg(tu."tenantId"::text || ':' || tu.role::text, ', ' order by tu."tenantId")
     from public."tenantUsers" tu where tu."userId" = n.id) as "tenantId:role",
  exists (select 1 from public."tenantUsers" tu where tu."userId" = n.id and tu.role in (1, 4, 5, 8, 9)) as leader
from public.notifications n
left join auth.users u on u.id::text = n.id
where coalesce(n.telegram_chat_id, '') <> ''
  and n.telegram_chat_id in (
    select telegram_chat_id from public.notifications
    where coalesce(telegram_chat_id, '') <> ''
    group by telegram_chat_id having count(*) > 1
  )
order by n.telegram_chat_id, u.email;

-- 2. Values the bot never writes (not a positive number: group chats, text).
select n.id as user_id, u.email, n.telegram_chat_id
from public.notifications n
left join auth.users u on u.id::text = n.id
where coalesce(n.telegram_chat_id, '') <> ''
  and n.telegram_chat_id !~ '^[1-9][0-9]{0,15}$';

-- 3. Recently written rows with a chat. notifications has no change date for
--    the chat; age(xmin) is the number of transactions since the row was last
--    written (any column, e.g. a switch in the settings), so the smallest
--    values are the most recent writes. Leader accounts first; compare with
--    what you know (who connected Telegram lately). Runs on the schema from
--    before telegram_link_tokens.sql (no telegram_linked_at yet); after that
--    script ran, add `n.telegram_linked_at,` to the select list to see the
--    link date of links made by the new bot.
select
  n.id as user_id,
  u.email,
  n.telegram_chat_id,
  age(n.xmin) as transactions_since_last_write,
  exists (select 1 from public."tenantUsers" tu where tu."userId" = n.id and tu.role in (1, 5)) as admin_or_responsible
from public.notifications n
left join auth.users u on u.id::text = n.id
where coalesce(n.telegram_chat_id, '') <> ''
order by admin_or_responsible desc, age(n.xmin) asc
limit 200;

-- Reset a suspicious link (NOT read only; run single statements on purpose):
-- the account then gets no Telegram notifications until it connects again in
-- the app (Ich › „Benachrichtigungen“ › Telegram „Verbinden“). Tell the
-- person, so they reconnect. Nothing else in the row changes.
--
--   update public.notifications
--     set telegram_chat_id = '', telegram_linked_at = null
--     where id = '<user_id>';
--
-- All accounts on one chat at once:
--
--   update public.notifications
--     set telegram_chat_id = '', telegram_linked_at = null
--     where telegram_chat_id = '<telegram_chat_id>';
--
-- (telegram_linked_at exists once telegram_link_tokens.sql ran; before that
-- leave it out of the statement.) The person in a Telegram chat can also do
-- it themselves after the deploy: /trennen to @attendix_bot disconnects the
-- chat from every account.
