-- STUFE 2 von supabase/sql/public_song_sharing.sql: anon liest tenants,
-- songs und instruments nicht mehr direkt (kein `select *` mehr ohne
-- Anmeldung).
--
-- Erst einspielen, wenn
--   1. public_song_sharing.sql eingespielt ist,
--   2. die App-Version mit den Funktionen veröffentlicht ist (öffentliche
--      Werke-Seiten und Registrierung rufen public_song_share_* bzw.
--      public_register_tenant auf) und
--   3. die Link-Vorschauen mit den Funktionen laufen
--      (deploy/vps/web/link-preview/server.mjs neu gestartet,
--      functions/register/[id].js auf Cloudflare veröffentlicht) und
--   4. die Prüfungen unten durchlaufen: Die Datei läuft als eine
--      Transaktion und bricht ohne Änderung ab, wenn eine Policy für anon
--      (oder public) auf den Tabellen der Registrierung und der
--      öffentlichen Pläne noch direkt in tenants oder songs liest (sonst
--      schlüge die Abfrage danach mit "permission denied" fehl).
--      Registrierungs-Policies im alten Ionic-Muster
--        "tenantId" IN (SELECT id FROM tenants WHERE register_id IS NOT NULL)
--      stellt die Datei vorher auf die security-definer-Funktion
--      private.registration_tenant("tenantId") um (gleiche Bedeutung).
--      Vorher ansehen mit
--        select tablename, policyname, roles, cmd, qual, with_check
--        from pg_policies
--        where schemaname = 'public'
--          and ('anon' = any (roles) or 'public' = any (roles))
--          and (coalesce(qual, '') || coalesce(with_check, '')) ~* '(tenants|songs)';
--
-- Was danach ohne Anmeldung noch geht:
--   * tenants: nur id, "shortName", "longName" (Org-Pläne und /planung
--     zeigen den Gruppennamen über tenant:tenant_id(longName)).
--     Filtern nach register_id oder song_sharing_id ist anon nicht mehr
--     möglich; das übernehmen die Funktionen.
--   * instruments: nur id, "tenantId", name, maingroup, category,
--     sort_order (Gruppenauswahl der Registrierung).
--   * songs: gar nicht mehr direkt (nur über public_song_share_songs).
--
-- Was bricht: die Ionic-App liest öffentliche Werke-Seiten und die
-- Registrierung ohne Anmeldung direkt (tenant.service.ts /
-- instance.service.ts: tenants .eq('song_sharing_id' | 'register_id')).
-- Das betrifft nur noch nicht angemeldete Ionic-Nutzer alter Builds. Die
-- öffentlichen Links öffnen heute die Flutter-Web-App (attendix.de); in den
-- Stores ersetzt die Flutter-App die Ionic-App (gleiche App-ID). Angemeldete
-- Nutzer (Rolle authenticated) sind von dieser Datei nicht betroffen.
--
-- Angemeldete Besucher einer fremden Gruppe: Ob die bestehenden Policies
-- (Rolle authenticated) Zeilen fremder Gruppen über song_sharing_id
-- freigeben, steht nicht in diesem Repo. Prüfen mit
--   select tablename, policyname, roles, cmd, qual
--   from pg_policies
--   where schemaname = 'public'
--     and tablename in ('tenants', 'songs', 'instruments', 'song_categories', 'group_categories')
--   order by tablename, policyname;
-- Policies, die nur für die öffentlichen Werke-Seiten da waren (z. B. mit
-- `song_sharing_id is not null` in qual), braucht die App nicht mehr; sie
-- können nach Prüfung entfernt werden.
--
-- Rückbau:
--   grant select on public.tenants, public.songs, public.instruments to anon;
--   (weitere Rechte nur, wenn sie vorher bestanden; vorher prüfen mit
--    select * from information_schema.role_table_grants where grantee = 'anon'
--      and table_name in ('tenants', 'songs', 'instruments');)

begin;

-- Registrierungs-Policies im Ionic-Muster auf private.registration_tenant
-- umstellen (liest tenants.register_id als Eigentümer der Funktion).
do $$
declare
  r record;
  pattern constant text :=
    '\("?(tenantId|tenant_id)"? IN \(\s*SELECT tenants\.id\s+FROM tenants\s+WHERE \(tenants\.register_id IS NOT NULL\)\)\)';
  new_qual text;
  new_check text;
  stmt text;
begin
  if to_regprocedure('private.registration_tenant(bigint)') is null then
    raise exception 'private.registration_tenant(bigint) fehlt: Stufe 2 nicht einspielen';
  end if;
  for r in
    select p.tablename, p.policyname, p.qual, p.with_check
    from pg_policies p
    where p.schemaname = 'public'
      and ('anon' = any (p.roles) or 'public' = any (p.roles))
      and (coalesce(p.qual, '') || coalesce(p.with_check, '')) ~ pattern
  loop
    new_qual := regexp_replace(r.qual, pattern, 'private.registration_tenant("\1")', 'g');
    new_check := regexp_replace(r.with_check, pattern, 'private.registration_tenant("\1")', 'g');
    stmt := format('alter policy %I on public.%I', r.policyname, r.tablename);
    if new_qual is distinct from r.qual then stmt := stmt || format(' using (%s)', new_qual); end if;
    if new_check is distinct from r.with_check then stmt := stmt || format(' with check (%s)', new_check); end if;
    raise notice 'Stufe 2: %', stmt;
    execute stmt;
  end loop;
end $$;

-- Prüfung: Keine Policy für anon/public auf den Tabellen, die ohne
-- Anmeldung weiter direkt gelesen oder beschrieben werden, liest noch in
-- tenants oder songs (Policies auf tenants selbst dürfen ihre eigenen
-- Spalten prüfen: Postgres prüft dort keine Spaltenrechte).
do $$
declare
  found text;
begin
  select string_agg(format('%s.%s', p.tablename, p.policyname), ', ' order by p.tablename, p.policyname)
  into found
  from pg_policies p
  where p.schemaname = 'public'
    and ('anon' = any (p.roles) or 'public' = any (p.roles))
    and p.tablename in ('player', 'tenantUsers', 'person_attendances', 'attendance', 'instruments',
                        'shared_plans', 'churches', 'tenants')
    and (coalesce(p.qual, '') || ' ' || coalesce(p.with_check, ''))
        ~* '(from|join)\s+\(*\s*(public\.)?"?(tenants|songs)\M';
  if found is not null then
    raise exception 'Stufe 2 abgebrochen, diese Policies lesen noch direkt in tenants/songs: %', found;
  end if;
end $$;

revoke all on public.tenants from anon;
grant select (id, "shortName", "longName") on public.tenants to anon;

revoke all on public.songs from anon;

revoke all on public.instruments from anon;
grant select (id, "tenantId", name, maingroup, category, sort_order) on public.instruments to anon;

commit;
