-- Aufgaben mehreren Personen zuordnen (Teamorganisation).
--
-- Neue Spalte tasks.assignee_ids (Liste der zugeordneten Personen, Reihenfolge
-- wie in der App gewählt). responsible_person_id bleibt bestehen und wird per
-- Trigger immer auf die erste Person gesetzt: alte App-Versionen, die Ionic-App
-- und die Edge Functions, die nur responsible_person_id kennen, laufen weiter.
-- Schreibt ein alter Client nur responsible_person_id, wird assignee_ids
-- passend nachgezogen.
--
-- Bestehende Richtlinien und Trigger werden nicht verändert, nur ergänzt:
-- zusätzliche (permissive) Richtlinien geben allen zugeordneten Personen
-- Lese- und Statusrecht, ein eigener Trigger verbietet Mitgliedern, die
-- Zuordnung zu ändern.
--
-- Einspielen: einmal komplett ausführen (idempotent), VOR dem Release der
-- App-Version, die assignee_ids nutzt. Rücknahme: task_assignees_rollback.sql.

-- 1. Spalte + Übernahme der bisherigen Zuordnung
alter table public.tasks
  add column if not exists assignee_ids bigint[] not null default '{}';

update public.tasks
   set assignee_ids = array[responsible_person_id]
 where responsible_person_id is not null
   and coalesce(array_length(assignee_ids, 1), 0) = 0;

create index if not exists tasks_assignee_ids_idx on public.tasks using gin (assignee_ids);

-- 2. responsible_person_id und assignee_ids synchron halten
create or replace function public.tasks_sync_assignees()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  -- Doppelte und leere Einträge entfernen, Reihenfolge beibehalten.
  new.assignee_ids := coalesce((
    select array_agg(x.id order by x.first_ord)
      from (
        select u.id, min(u.ord) as first_ord
          from unnest(coalesce(new.assignee_ids, '{}')) with ordinality as u(id, ord)
         where u.id is not null
         group by u.id
      ) x
  ), '{}');

  if tg_op = 'INSERT' then
    if cardinality(new.assignee_ids) = 0 and new.responsible_person_id is not null then
      new.assignee_ids := array[new.responsible_person_id];
    else
      new.responsible_person_id := new.assignee_ids[1];
    end if;
    return new;
  end if;

  if new.assignee_ids is distinct from old.assignee_ids then
    new.responsible_person_id := new.assignee_ids[1];
  elsif new.responsible_person_id is distinct from old.responsible_person_id then
    -- Alter Client hat nur die eine Person geändert: sie ersetzt die
    -- bisherige erste Person, die übrigen bleiben zugeordnet.
    if new.responsible_person_id is null then
      new.assignee_ids := array_remove(new.assignee_ids, old.responsible_person_id);
      new.responsible_person_id := new.assignee_ids[1];
    else
      new.assignee_ids := array[new.responsible_person_id]
        || array_remove(array_remove(new.assignee_ids, old.responsible_person_id), new.responsible_person_id);
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists tasks_sync_assignees on public.tasks;
create trigger tasks_sync_assignees
  before insert or update on public.tasks
  for each row execute function public.tasks_sync_assignees();

-- 3. Mitglieder dürfen die Zuordnung nicht ändern (nur den Status)
create or replace function public.tasks_guard_member_assignees()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if auth.uid() is null or public.is_tenant_leader(old.tenant_id) then
    return new;
  end if;
  if new.assignee_ids is distinct from old.assignee_ids then
    raise exception 'Nur der Status darf geändert werden' using errcode = '42501';
  end if;
  return new;
end;
$$;

-- Name beginnt mit "tasks_guard", läuft also vor tasks_sync_assignees
-- (BEFORE-Trigger laufen alphabetisch) und sieht die Änderung des Clients.
drop trigger if exists tasks_guard_member_assignees on public.tasks;
create trigger tasks_guard_member_assignees
  before update on public.tasks
  for each row execute function public.tasks_guard_member_assignees();

-- 4. Alle zugeordneten Personen sehen die Aufgabe und dürfen den Status ändern
drop policy if exists "tasks_select_assignees" on public.tasks;
create policy "tasks_select_assignees" on public.tasks for select
  using (assignee_ids && array(select public.my_player_ids(tenant_id)));

drop policy if exists "tasks_update_assignees" on public.tasks;
create policy "tasks_update_assignees" on public.tasks for update
  using (assignee_ids && array(select public.my_player_ids(tenant_id)))
  with check (assignee_ids && array(select public.my_player_ids(tenant_id)));

-- 5. Namen der zugeordneten Personen für die App (PostgREST-Beziehung
--    `assignees:task_assignees(id, firstName, lastName)`). Normale Rechte:
--    es gelten die Richtlinien der Tabelle player wie beim bisherigen Join.
create or replace function public.task_assignees(public.tasks)
returns setof public.player
language sql
stable
rows 5
set search_path = public
as $$
  select p.*
    from unnest($1.assignee_ids) with ordinality as u(id, ord)
    join public.player p on p.id = u.id and p."tenantId" = $1.tenant_id
   order by u.ord;
$$;

grant execute on function public.task_assignees(public.tasks) to authenticated, service_role;

notify pgrst, 'reload schema';
