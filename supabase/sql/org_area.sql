-- Bereich „Organisation“: Organisationsverantwortliche sehen Termine,
-- Ablaufpläne und Mitglieder aller Gruppen ihrer Organisation (nur lesen).
--
-- - Eigene Rolle: Tabelle org_admins (unabhängig von den Rollen in den
--   Gruppen). Admins einer Gruppe werden NICHT automatisch eingetragen.
-- - Freigaben (Standard: alles sichtbar):
--     tenants.share_with_org        Gruppe zeigt Termine + Mitglieder
--     attendance_types.hide_in_org  Termin-Art ausblenden (z. B. Proben)
--     attendance.show_in_org        einzelner Termin: null = wie Termin-Art,
--                                   true/false = ausdrücklich ein/aus
-- - Gelesen wird nur über die SECURITY-DEFINER-Funktionen unten. Die
--   bestehenden Policies auf attendance/player bleiben unverändert.
--   Die Funktionen liefern keine Zusagen, Notizen oder Kontaktdaten.
--
-- Einspielen: einmal komplett im SQL-Editor ausführen (idempotent).
-- Danach die ersten Organisationsverantwortlichen eintragen (unten).

create table if not exists public.org_admins (
  id bigint generated always as identity primary key,
  org_id bigint not null references public.tenant_groups(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  created_by uuid,
  unique (org_id, user_id)
);
create index if not exists idx_org_admins_user on public.org_admins(user_id);
alter table public.org_admins enable row level security;

alter table public.tenants add column if not exists share_with_org boolean not null default true;
alter table public.attendance_types add column if not exists hide_in_org boolean not null default false;
alter table public.attendance add column if not exists show_in_org boolean;

-- Ist die angemeldete Person Organisationsverantwortliche von p_org_id?
create or replace function public.is_org_admin(p_org_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from org_admins oa
    where oa.org_id = p_org_id and oa.user_id = auth.uid()
  );
$$;

drop policy if exists "org_admins_select" on public.org_admins;
create policy "org_admins_select" on public.org_admins
  for select to authenticated
  using (user_id = auth.uid() or public.is_org_admin(org_id));
-- Kein INSERT/UPDATE/DELETE per Policy: nur über org_admin_add/remove.

-- Organisationen, in denen ich Organisationsverantwortliche bin.
create or replace function public.my_admin_orgs()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', tg.id,
    'name', tg.name,
    'logo_url', tg.logo_url,
    'branding_text', tg.branding_text,
    'group_count', (select count(*) from tenant_group_tenants t where t.tenant_group = tg.id)
  ) order by tg.name), '[]'::jsonb)
  from org_admins oa
  join tenant_groups tg on tg.id = oa.org_id
  where oa.user_id = auth.uid();
$$;

-- Gruppen der Organisation mit Freigabe und Mitgliederzahl.
create or replace function public.get_org_groups(p_org_id bigint)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_org_admin(p_org_id) then
    raise exception 'not allowed';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', t.id,
      'short_name', t."shortName",
      'long_name', t."longName",
      'shares', t.share_with_org,
      'member_count', case when t.share_with_org then (
        select count(*) from player p
        where p."tenantId" = t.id and p."left" is null and coalesce(p.pending, false) = false
      ) else null end
    ) order by t.id)
    from tenant_group_tenants tgt
    join tenants t on t.id = tgt.tenant_id
    where tgt.tenant_group = p_org_id
  ), '[]'::jsonb);
end;
$$;

-- Termine aller freigegebenen Gruppen im Zeitraum [p_from, p_to].
-- Sichtbar ist ein Termin, wenn die Gruppe teilt, er nicht archiviert ist
-- und show_in_org (falls gesetzt) bzw. sonst die Termin-Art ihn zeigt.
-- Als Org-Plan markierte Termine bleiben immer sichtbar.
create or replace function public.get_org_events(
  p_org_id bigint,
  p_from timestamptz,
  p_to timestamptz
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_org_admin(p_org_id) then
    raise exception 'not allowed';
  end if;
  if p_to - p_from > interval '400 days' then
    raise exception 'range too long';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', a.id,
      'tenant_id', a."tenantId",
      'date', a.date,
      'duration_days', a.duration_days,
      'start_time', coalesce(a.start_time, at.start_time),
      'end_time', coalesce(a.end_time, at.end_time),
      'all_day', coalesce(at.all_day, false),
      'type_id', a.type_id,
      'type_name', at.name,
      'title', coalesce(nullif(trim(a."typeInfo"), ''), at.name),
      'place', a.place,
      'plan', a.plan,
      'extra_plans', a.extra_plans
    ) order by a.date::timestamptz)
    from attendance a
    join tenant_group_tenants tgt on tgt.tenant_id = a."tenantId" and tgt.tenant_group = p_org_id
    join tenants t on t.id = a."tenantId"
    left join attendance_types at on at.id::text = a.type_id::text
    where t.share_with_org
      and coalesce(a.archived, false) = false
      and a.date::timestamptz >= p_from
      and a.date::timestamptz <= p_to
      and (
        coalesce(a.is_org_plan, false)
        or coalesce(a.show_in_org, not coalesce(at.hide_in_org, false))
      )
  ), '[]'::jsonb);
end;
$$;

-- Mitglieder aller freigegebenen Gruppen: Name, Gruppe, Instrument/Stimme,
-- Rolle und die Verknüpfung über Gruppen hinweg. Keine Kontaktdaten.
create or replace function public.get_org_members(p_org_id bigint)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_org_admin(p_org_id) then
    raise exception 'not allowed';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', p.id,
      'tenant_id', p."tenantId",
      'first_name', p."firstName",
      'last_name', p."lastName",
      'instrument', i.name,
      'global_person_id', p.global_person_id,
      'app_id', p."appId",
      'role', tu.role
    ) order by p."lastName", p."firstName")
    from player p
    join tenant_group_tenants tgt on tgt.tenant_id = p."tenantId" and tgt.tenant_group = p_org_id
    join tenants t on t.id = p."tenantId"
    left join instruments i on i.id = p.instrument
    left join "tenantUsers" tu on tu."userId"::text = p."appId"::text and tu."tenantId" = p."tenantId"
    where t.share_with_org
      and p."left" is null
      and coalesce(p.pending, false) = false
  ), '[]'::jsonb);
end;
$$;

-- Organisationsverantwortliche auflisten / hinzufügen / entfernen.
create or replace function public.get_org_admins(p_org_id bigint)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth
as $$
begin
  if not public.is_org_admin(p_org_id) then
    raise exception 'not allowed';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'user_id', oa.user_id,
      'email', u.email,
      'name', nullif(trim(coalesce(u.raw_user_meta_data->>'name', '')), '')
    ) order by u.email)
    from org_admins oa
    join auth.users u on u.id = oa.user_id
    where oa.org_id = p_org_id
  ), '[]'::jsonb);
end;
$$;

-- Fügt ein vorhandenes Konto per E-Mail hinzu. Rückgabe: true, wenn ein
-- Konto gefunden wurde.
create or replace function public.org_admin_add(p_org_id bigint, p_email text)
returns boolean
language plpgsql
volatile
security definer
set search_path = public, auth
as $$
declare
  v_user uuid;
begin
  if not public.is_org_admin(p_org_id) then
    raise exception 'not allowed';
  end if;
  select u.id into v_user from auth.users u
  where lower(u.email) = lower(trim(p_email)) limit 1;
  if v_user is null then
    return false;
  end if;
  insert into org_admins (org_id, user_id, created_by)
  values (p_org_id, v_user, auth.uid())
  on conflict (org_id, user_id) do nothing;
  return true;
end;
$$;

-- Entfernt eine Person. Die letzte Organisationsverantwortliche bleibt.
create or replace function public.org_admin_remove(p_org_id bigint, p_user_id uuid)
returns boolean
language plpgsql
volatile
security definer
set search_path = public
as $$
begin
  if not public.is_org_admin(p_org_id) then
    raise exception 'not allowed';
  end if;
  if (select count(*) from org_admins where org_id = p_org_id) <= 1 then
    return false;
  end if;
  delete from org_admins where org_id = p_org_id and user_id = p_user_id;
  return true;
end;
$$;

revoke all on function public.is_org_admin(bigint) from public, anon;
revoke all on function public.my_admin_orgs() from public, anon;
revoke all on function public.get_org_groups(bigint) from public, anon;
revoke all on function public.get_org_events(bigint, timestamptz, timestamptz) from public, anon;
revoke all on function public.get_org_members(bigint) from public, anon;
revoke all on function public.get_org_admins(bigint) from public, anon;
revoke all on function public.org_admin_add(bigint, text) from public, anon;
revoke all on function public.org_admin_remove(bigint, uuid) from public, anon;
grant execute on function public.is_org_admin(bigint) to authenticated;
grant execute on function public.my_admin_orgs() to authenticated;
grant execute on function public.get_org_groups(bigint) to authenticated;
grant execute on function public.get_org_events(bigint, timestamptz, timestamptz) to authenticated;
grant execute on function public.get_org_members(bigint) to authenticated;
grant execute on function public.get_org_admins(bigint) to authenticated;
grant execute on function public.org_admin_add(bigint, text) to authenticated;
grant execute on function public.org_admin_remove(bigint, uuid) to authenticated;

-- Erste Organisationsverantwortliche eintragen (Beispiel, anpassen):
-- insert into public.org_admins (org_id, user_id)
-- select <ORG_ID>, u.id from auth.users u where lower(u.email) = lower('<E-MAIL>')
-- on conflict do nothing;

-- Rückweg:
-- drop function if exists public.org_admin_remove(bigint, uuid);
-- drop function if exists public.org_admin_add(bigint, text);
-- drop function if exists public.get_org_admins(bigint);
-- drop function if exists public.get_org_members(bigint);
-- drop function if exists public.get_org_events(bigint, timestamptz, timestamptz);
-- drop function if exists public.get_org_groups(bigint);
-- drop function if exists public.my_admin_orgs();
-- drop policy if exists "org_admins_select" on public.org_admins;
-- drop function if exists public.is_org_admin(bigint);
-- drop table if exists public.org_admins;
-- alter table public.attendance drop column if exists show_in_org;
-- alter table public.attendance_types drop column if exists hide_in_org;
-- alter table public.tenants drop column if exists share_with_org;
