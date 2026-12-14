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
--   4. keine Policy, die anon (oder public) betrifft, in einer Unterabfrage
--      andere Spalten von tenants oder überhaupt songs liest (sonst schlägt
--      die Abfrage mit "permission denied" fehl, z. B. für die Registrierung
--      oder die öffentlichen Pläne). Prüfen mit
--        select tablename, policyname, roles, cmd, qual, with_check
--        from pg_policies
--        where schemaname = 'public'
--          and ('anon' = any (roles) or 'public' = any (roles))
--          and (coalesce(qual, '') || coalesce(with_check, '')) ~* '(tenants|songs)';
--      Jede gefundene Policy vor Stufe 2 auf id/"shortName"/"longName"
--      beschränken oder auf eine security-definer-Funktion umstellen.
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

revoke all on public.tenants from anon;
grant select (id, "shortName", "longName") on public.tenants to anon;

revoke all on public.songs from anon;

revoke all on public.instruments from anon;
grant select (id, "tenantId", name, maingroup, category, sort_order) on public.instruments to anon;
