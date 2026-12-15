-- STUFE 1: Registrierungslink (tenants.register_id) nur für Admins und
-- Verantwortliche lesbar, Eintragen per Link nur mit dem gültigen Link.
--
-- Additiv, eine Transaktion, mehrfach ausführbar: legt nur zwei Funktionen an, ändert
-- keine Policy und kein Recht. Vor dem Merge der App-Version einspielen,
-- die den Link über public.tenant_register_id liest und bei der
-- Registrierung den Kopf "x-register-id" mitschickt. Ohne diese Datei fällt
-- die App auf die bisherige direkte Abfrage zurück.
--
-- Stufe 2 (register_link_schutz_stufe2.sql) lässt die Registrierungs-
-- Policies den Kopf "x-register-id" prüfen, Stufe 3
-- (register_link_schutz_stufe3.sql) gibt tenants.register_id nur noch über
-- public.tenant_register_id heraus.
--
-- Einspielen auf dem VPS: register_link_schutz_stufe1.sh (prüft vorher, ob
-- es alle Spalten aus lib/data/models/tenant/tenant_columns.dart gibt).
--
-- Rückbau:
--   drop function if exists public.tenant_register_id(bigint);
--   drop function if exists private.registration_link_tenant(bigint);
--   notify pgrst, 'reload schema';
--   (erst nach dem Rückbau von Stufe 3 und 2, deren Policies die Funktionen
--    benutzen)

begin;

-- The registration link id of a group, only for its admins (1) and
-- Verantwortliche (5), the roles that see and share the link in the app
-- (Verwaltung › Registrierung, Mitglieder einladen). Null for everybody
-- else and while registration is off. An account whose person in that
-- group has left (archived) or is still pending gets nothing either; an
-- admin account without any person in the group still gets the link.
create or replace function public.tenant_register_id(p_tenant_id bigint)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select t.register_id::text
  from public.tenants t
  where t.id = p_tenant_id
    and exists (
      select 1
      from public."tenantUsers" tu
      where tu."tenantId" = t.id
        and tu."userId" = (select auth.uid())::text
        and tu.role in (1, 5)
    )
    and (
      not exists (
        select 1
        from public.player p
        where p."tenantId" = t.id
          and p."appId" = (select auth.uid())
      )
      or exists (
        select 1
        from public.player p
        where p."tenantId" = t.id
          and p."appId" = (select auth.uid())
          and p."left" is null
          and p.pending is not true
      )
    );
$$;

revoke all on function public.tenant_register_id(bigint) from public, anon, authenticated;
grant execute on function public.tenant_register_id(bigint) to authenticated;

-- Whether the current API request proves the registration link of the
-- group: PostgREST hands the request headers to the database
-- (request.headers); the app sends the link id as "x-register-id" with the
-- requests of a registration. Used by the registration policies of Stufe 2
-- (they run as the visitor, who may not read tenants.register_id).
create or replace function private.registration_link_tenant(p_tenant_id bigint)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.tenants t
    where t.id = p_tenant_id
      and t.register_id is not null
      and lower(t.register_id::text) = nullif(lower(btrim(
        nullif(current_setting('request.headers', true), '')::json ->> 'x-register-id')), '')
  );
$$;

revoke all on function private.registration_link_tenant(bigint) from public, anon, authenticated;
grant execute on function private.registration_link_tenant(bigint) to anon, authenticated;

commit;

-- PostgREST kennt die neue Funktion sofort.
notify pgrst, 'reload schema';
