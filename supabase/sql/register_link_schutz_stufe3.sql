-- STUFE 3 von supabase/sql/register_link_schutz.sql: Spalte
-- tenants.register_id nur noch über public.tenant_register_id.
--
-- Angemeldete Konten (und Besucher ohne Anmeldung) lesen register_id nicht
-- mehr direkt. Admins und Verantwortliche bekommen den Link ihrer Gruppe
-- über public.tenant_register_id; die Registrierungsseite liest die Gruppe
-- über public.public_register_tenant / public_register_groups
-- (public_song_sharing.sql).
--
-- Erst einspielen, wenn
--   1. register_link_schutz.sql und public_song_sharing.sql eingespielt
--      sind (die Datei prüft das und bricht sonst ohne Änderung ab),
--   2. die App-Version mit diesem Umbau auch in den Mac-, iPhone- und
--      Android-Apps im Umlauf ist: Ältere Builds lesen tenants mit
--      `select *` und könnten danach die Gruppe nicht mehr laden.
-- Läuft als eine Transaktion und ist mehrfach ausführbar.
--
-- Neue Spalten in tenants sind für angemeldete Konten danach erst lesbar
-- nach
--   grant select ("neue_spalte") on public.tenants to authenticated;
-- (erneutes Ausführen dieser Datei gibt alle Spalten außer register_id frei).
--
-- Rückbau:
--   grant select on public.tenants to authenticated;
--   -- nur, wenn anon vorher alle Spalten lesen durfte (also
--   -- public_song_sharing_stufe2.sql noch nicht eingespielt ist):
--   grant select on public.tenants to anon;

begin;

do $$
begin
  if to_regprocedure('public.tenant_register_id(bigint)') is null then
    raise exception 'register_link_schutz.sql (Stufe 1) fehlt: Stufe 3 nicht einspielen';
  end if;
  if to_regprocedure('public.public_register_tenant(text)') is null
     or to_regprocedure('public.public_register_groups(text)') is null then
    raise exception 'public_song_sharing.sql fehlt: ohne public_register_tenant fände die Registrierungsseite die Gruppe nicht mehr';
  end if;
end $$;

-- Policies run as the caller: one that reads register_id of tenants from
-- another table would fail with "permission denied" afterwards.
do $$
declare
  found text;
begin
  select string_agg(format('%s.%s', p.tablename, p.policyname), ', ' order by p.tablename, p.policyname)
  into found
  from pg_policies p
  where p.tablename <> 'tenants'
    and (coalesce(p.qual, '') || ' ' || coalesce(p.with_check, '')) ~ 'register_id';
  if found is not null then
    raise exception 'Stufe 3 abgebrochen, diese Policies lesen register_id: %', found;
  end if;
end $$;

-- tenants: every column except register_id stays readable as before. A
-- table-level revoke also drops earlier column grants, so running this
-- again lists the current columns anew. Insert, update and delete stay as
-- they are (leads still switch the link on and off).
do $$
declare
  cols text;
begin
  select string_agg(quote_ident(a.attname), ', ' order by a.attnum)
  into cols
  from pg_attribute a
  where a.attrelid = 'public.tenants'::regclass
    and a.attnum > 0
    and not a.attisdropped
    and a.attname <> 'register_id';

  execute 'revoke select on public.tenants from authenticated';
  execute format('grant select (%s) on public.tenants to authenticated', cols);

  -- Visitors: public_song_sharing_stufe2.sql leaves them id, "shortName"
  -- and "longName". Before that file they still read the whole row; then
  -- only register_id goes.
  if has_table_privilege('anon', 'public.tenants', 'SELECT') then
    execute 'revoke select on public.tenants from anon';
    execute format('grant select (%s) on public.tenants to anon', cols);
  end if;
end $$;

do $$
begin
  if has_column_privilege('authenticated', 'public.tenants', 'register_id', 'SELECT')
     or has_column_privilege('anon', 'public.tenants', 'register_id', 'SELECT') then
    raise exception 'Stufe 3 abgebrochen: register_id ist noch lesbar';
  end if;
  if not has_column_privilege('authenticated', 'public.tenants', 'longName', 'SELECT') then
    raise exception 'Stufe 3 abgebrochen: die übrigen Spalten wären nicht mehr lesbar';
  end if;
end $$;

commit;

notify pgrst, 'reload schema';
