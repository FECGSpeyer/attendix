-- Rücknahme von task_assignees.sql. Nur ausführen, nachdem eine App-Version
-- ohne assignee_ids ausgerollt ist. responsible_person_id (erste Person)
-- bleibt erhalten, weitere zugeordnete Personen gehen verloren.

drop policy if exists "tasks_update_assignees" on public.tasks;
drop policy if exists "tasks_select_assignees" on public.tasks;
drop trigger if exists tasks_guard_member_assignees on public.tasks;
drop function if exists public.tasks_guard_member_assignees();
drop trigger if exists tasks_sync_assignees on public.tasks;
drop function if exists public.tasks_sync_assignees();
drop function if exists public.task_assignees(public.tasks);
drop index if exists public.tasks_assignee_ids_idx;
alter table public.tasks drop column if exists assignee_ids;

notify pgrst, 'reload schema';
