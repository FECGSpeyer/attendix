-- ============================================
-- birthday-sync: "already sent today" table + cron job with a caller secret
-- (supabase/functions/birthday-sync, guard.ts).
--
-- Run ONCE in the SQL editor, BEFORE deploying the new birthday-sync.
-- Look first: select jobid, jobname, schedule, command from cron.job
--             where command ilike '%birthday-sync%';
-- Prerequisite: the vault secret `birthday_cron_secret` exists and has the
-- same value as the Function secret BIRTHDAY_CRON_SECRET (see the PR / the
-- header of supabase/functions/birthday-sync/index.ts). This file contains
-- no secret.
-- ============================================

-- 1. One birthday notification per tenant, recipient and day (Europe/Berlin).
--    Only the Edge Function (service role) writes here; RLS without policies
--    keeps anon/authenticated out.
create table if not exists public.birthday_notifications_sent (
  tenant_id bigint not null,
  user_id text not null,
  day date not null,
  sent_at timestamptz not null default now(),
  primary key (tenant_id, user_id, day)
);

alter table public.birthday_notifications_sent enable row level security;
revoke all on table public.birthday_notifications_sent from anon, authenticated;

-- Old rows are not needed (the check only looks at today); job 3 removes
-- rows older than 30 days.
create index if not exists birthday_notifications_sent_day_idx
  on public.birthday_notifications_sent (day);

-- 2. Re-create the cron job so it sends the secret header. The schedule of
--    the existing job is kept (default 08:00 Berlin in winter = 07:00 UTC).
do $$
declare
  v_schedule text;
  v_job record;
begin
  if not exists (select 1 from vault.decrypted_secrets
                 where name = 'birthday_cron_secret' and length(decrypted_secret) >= 16) then
    raise exception 'vault secret birthday_cron_secret is missing or shorter than 16 characters – create it first';
  end if;
  if (select count(*) from vault.decrypted_secrets where name in ('project_url', 'anon_key')) < 2 then
    raise exception 'vault secrets project_url / anon_key are missing';
  end if;

  select schedule into v_schedule
  from cron.job
  where command ilike '%/functions/v1/birthday-sync%'
  order by jobid
  limit 1;

  if v_schedule is null then
    raise notice 'no existing birthday-sync job found – check cron.job by hand; scheduling 0 7 * * * (08:00 Berlin in winter)';
  end if;

  for v_job in
    select jobid from cron.job where command ilike '%/functions/v1/birthday-sync%'
  loop
    perform cron.unschedule(v_job.jobid);
  end loop;

  perform cron.schedule('birthday-sync-job', coalesce(v_schedule, '0 7 * * *'), $cron$
    select net.http_post(
      url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url') || '/functions/v1/birthday-sync',
      headers := jsonb_build_object(
        'Content-type', 'application/json',
        'Authorization', 'Bearer ' || (select decrypted_secret from vault.decrypted_secrets where name = 'anon_key'),
        'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'birthday_cron_secret')
      ),
      body := '{}'::jsonb,
      timeout_milliseconds := 60000
    );
  $cron$);
end $$;

-- 3. Daily clean-up: rows older than 30 days are deleted (03:15 UTC, away
--    from the send job). Scheduling by name replaces an existing job of
--    that name, so running this file again keeps one job.
select cron.schedule(
  'birthday-notifications-sent-prune',
  '15 3 * * *',
  $prune$ delete from public.birthday_notifications_sent where day < current_date - 30 $prune$
);

-- Check:
--   select jobname, schedule from cron.job
--   where command ilike '%birthday-sync%' or jobname = 'birthday-notifications-sent-prune';
-- Undo the cron jobs:
--   select cron.unschedule('birthday-sync-job');
--   select cron.unschedule('birthday-notifications-sent-prune');
