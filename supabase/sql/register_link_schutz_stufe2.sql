-- STUFE 2 von supabase/sql/register_link_schutz.sql: Anmeldung per Link
-- mit dem Link.
--
-- Die Registrierungs-Policies auf player und "tenantUsers" (Eintragen mit
-- und ohne Anmeldung, dazu Lesen und Ändern der eigenen frischen
-- Registrierung ohne Anmeldung) verlangen den Link der Gruppe im Kopf
-- "x-register-id" (private.registration_link_tenant).
--
-- Einspielen, wenn
--   1. register_link_schutz.sql eingespielt ist und
--   2. die App-Version veröffentlicht ist, die den Kopf mitschickt. Ältere
--      App-Builds können sich danach nicht mehr per Link anmelden (die Web-App
--      lädt sich beim nächsten Öffnen neu; Registrierungslinks öffnen im Web).
-- Die Datei läuft als eine Transaktion, ist mehrfach ausführbar und bricht
-- ohne Änderung ab, wenn Stufe 1 fehlt oder danach noch eine Policy auf
-- player oder "tenantUsers" die alte Prüfung enthält.
--
-- Stufe 3 (register_link_schutz_stufe3.sql) folgt später.
--
-- Rückbau (stellt die vorherigen Policies wieder her):
--   begin;
--   do $$
--   declare r record; stmt text; old_anon constant text := 'private.registration_tenant("tenantId")';
--     old_auth constant text := '("tenantId" = ANY (( SELECT private.registration_tenants() AS registration_tenants)::bigint[]))';
--     new_fn constant text := 'private.registration_link_tenant("tenantId")';
--   begin
--     for r in
--       select p.tablename, p.policyname, p.roles, p.qual, p.with_check
--       from pg_policies p
--       where p.schemaname = 'public' and p.tablename in ('player', 'tenantUsers')
--         and (coalesce(p.qual, '') || coalesce(p.with_check, '')) like '%' || new_fn || '%'
--     loop
--       stmt := format('alter policy %I on public.%I', r.policyname, r.tablename);
--       if r.qual like '%' || new_fn || '%' then
--         stmt := stmt || format(' using (%s)', replace(r.qual, new_fn, old_anon));
--       end if;
--       if r.with_check like '%' || new_fn || '%' then
--         stmt := stmt || format(' with check (%s)', replace(r.with_check, new_fn,
--           case when 'anon' = any (r.roles) then old_anon else old_auth end));
--       end if;
--       raise notice '%', stmt;
--       execute stmt;
--     end loop;
--   end $$;
--   commit;

begin;

do $$
begin
  if to_regprocedure('private.registration_link_tenant(bigint)') is null then
    raise exception 'register_link_schutz.sql (Stufe 1) fehlt: Stufe 2 nicht einspielen';
  end if;
end $$;

do $$
declare
  r record;
  new_qual text;
  new_check text;
  stmt text;
  new_fn constant text := 'private.registration_link_tenant("tenantId")';
  anon_pattern constant text := 'private\.registration_tenant\("tenantId"\)';
  auth_pattern constant text :=
    '\("tenantId" = ANY \(\( SELECT private\.registration_tenants\(\) AS registration_tenants\)::bigint\[\]\)\)';
  any_pattern constant text := '(' || anon_pattern || '|' || auth_pattern || ')';
begin
  for r in
    select p.tablename, p.policyname, p.qual, p.with_check
    from pg_policies p
    where p.schemaname = 'public'
      and p.tablename in ('player', 'tenantUsers')
      and (coalesce(p.qual, '') || ' ' || coalesce(p.with_check, '')) ~ any_pattern
  loop
    new_qual := regexp_replace(r.qual, any_pattern, new_fn, 'g');
    new_check := regexp_replace(r.with_check, any_pattern, new_fn, 'g');
    stmt := format('alter policy %I on public.%I', r.policyname, r.tablename);
    if new_qual is distinct from r.qual then stmt := stmt || format(' using (%s)', new_qual); end if;
    if new_check is distinct from r.with_check then stmt := stmt || format(' with check (%s)', new_check); end if;
    raise notice 'Stufe 2: %', stmt;
    execute stmt;
  end loop;
end $$;

-- Check: nothing on player / "tenantUsers" still uses the old helpers, and
-- every registration insert (with and without sign-in) asks for the link.
do $$
declare
  found text;
  missing text;
begin
  select string_agg(format('%s.%s', p.tablename, p.policyname), ', ' order by p.tablename, p.policyname)
  into found
  from pg_policies p
  where p.schemaname = 'public'
    and p.tablename in ('player', 'tenantUsers')
    and (coalesce(p.qual, '') || ' ' || coalesce(p.with_check, '')) ~ 'private\.registration_tenants?\(';
  if found is not null then
    raise exception 'Stufe 2 abgebrochen, diese Policies prüfen noch nicht den Link: %', found;
  end if;

  select string_agg(x.tbl || ' (' || x.who || ')', ', ')
  into missing
  from (values ('player', 'anon'), ('player', 'authenticated'),
               ('tenantUsers', 'anon'), ('tenantUsers', 'authenticated')) as x (tbl, who)
  where not exists (
    select 1
    from pg_policies p
    where p.schemaname = 'public'
      and p.tablename = x.tbl
      and p.cmd in ('INSERT', 'ALL')
      and x.who = any (p.roles)
      and p.with_check like '%private.registration_link_tenant("tenantId")%'
  );
  if missing is not null then
    raise exception 'Stufe 2 abgebrochen, keine Registrierungs-Policy mit Link-Prüfung für: %', missing;
  end if;
end $$;

commit;
