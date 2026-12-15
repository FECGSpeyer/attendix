#!/usr/bin/env bash
# Stufe 1 des Registrierungslink-Schutzes (register_link_schutz.sql) auf dem
# VPS einspielen. Vor dem Merge der App-Version.
#
# Vom eigenen Rechner aus, im Repo auf dem Branch:
#   scp supabase/sql/register_link_schutz.sql supabase/sql/register_link_schutz_stufe1.sh <vps>:/tmp/
#   ssh -t <vps> 'sudo bash /tmp/register_link_schutz_stufe1.sh'
#
# Prüft vorher nur lesend, ob es alle Spalten gibt, die die App aus tenants
# liest (sonst lehnt PostgREST die Abfrage der Gruppe als Ganzes ab), und
# bricht sonst ohne Änderung ab. Mehrfach ausführbar.
set -euo pipefail

usage() { echo "Aufruf: $0 [--help]" >&2; }
if [ "$#" -gt 0 ]; then
  if [ "$#" -eq 1 ] && { [ "$1" = --help ] || [ "$1" = -h ]; }; then
    sed -n '2,/^set -euo/p' "$0" | sed '$d;s/^# \{0,1\}//'
    exit 0
  fi
  usage
  exit 2
fi

here=$(cd "$(dirname "$0")" && pwd)
sql_file="$here/register_link_schutz.sql"
cd "${ATTENDIX_SUPABASE_DIR:-/opt/stack/attendix/supabase}"
q() { docker compose exec -T db psql -U postgres -d postgres -X -v ON_ERROR_STOP=1 -q "$@"; }
fail() { echo "ABBRUCH: $*" >&2; exit 1; }

# Wie tenantColumns in lib/data/models/tenant/tenant_columns.dart (ein Test
# hält beide gleich).
TENANT_COLUMNS='id, created_at, shortName, longName, maintainTeachers, showHolidays, type, withExcuses, practiceStart, practiceEnd, seasonStart, parents, betaProgram, showMembersList, region, song_sharing_id, additional_fields, auto_approve_registrations, registration_fields, critical_rules, timezone, song_additional_fields, files_enabled, files_shared, files_max_bytes, show_all_attendances, show_all_attendances_info_text, absence_reasons, late_reasons, duty_view, shift_excused_as_present, ai_assistant_enabled'

echo "== Vorprüfung"
[ -f "$sql_file" ] || fail "$sql_file fehlt (zusammen mit diesem Skript nach /tmp kopieren)"
q -tA -c "select 1" >/dev/null || fail "Datenbank nicht erreichbar"

missing=$(q -tA -c "select coalesce(string_agg(c, ', '), '') from unnest(string_to_array(replace('$TENANT_COLUMNS', ' ', ''), ',')) as c where not exists (select 1 from information_schema.columns i where i.table_schema = 'public' and i.table_name = 'tenants' and i.column_name = c);")
[ -z "$missing" ] || fail "in public.tenants fehlen Spalten, die die App liest: $missing"
echo "Alle $(echo "$TENANT_COLUMNS" | tr ',' '\n' | wc -l | tr -d ' ') Spalten der App gibt es in public.tenants."

[ "$(q -tA -c "select count(*) from information_schema.columns where table_schema = 'public' and table_name = 'tenants' and column_name = 'register_id';")" = 1 ] \
  || fail "public.tenants.register_id fehlt"
[ "$(q -tA -c "select count(*) from pg_namespace where nspname = 'private';")" = 1 ] || fail "Schema private fehlt"

echo "== Einspielen"
q < "$sql_file"

echo "== Prüfen"
q -c "select p.oid::regprocedure as funktion, p.prosecdef as security_definer from pg_proc p where p.oid in ('public.tenant_register_id(bigint)'::regprocedure, 'private.registration_link_tenant(bigint)'::regprocedure);"
[ "$(q -tA -c "select has_function_privilege('authenticated', 'public.tenant_register_id(bigint)', 'EXECUTE') and not has_function_privilege('anon', 'public.tenant_register_id(bigint)', 'EXECUTE') and has_function_privilege('anon', 'private.registration_link_tenant(bigint)', 'EXECUTE');")" = t ] \
  || fail "Rechte der Funktionen stimmen nicht"

echo "== DONE"
