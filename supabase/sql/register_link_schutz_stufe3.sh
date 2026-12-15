#!/usr/bin/env bash
# Stufe 3 des Registrierungslink-Schutzes (register_link_schutz_stufe3.sql)
# auf dem VPS einspielen.
#
# GESPERRT, bis die Ionic-App angepasst oder abgeschaltet ist und die neuen
# Mac-, iPhone- und Android-Apps im Umlauf sind (Kopf der SQL-Datei). Ohne
# --freigegeben bricht das Skript ab, die SQL-Datei ohne Freigabe ebenfalls.
#
# Vom eigenen Rechner aus, im Repo:
#   scp supabase/sql/register_link_schutz_stufe3.sql supabase/sql/register_link_schutz_stufe3.sh <vps>:/tmp/
#   ssh -t <vps> 'sudo bash /tmp/register_link_schutz_stufe3.sh --freigegeben'
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
sql_file="$here/register_link_schutz_stufe3.sql"
fail() { echo "ABBRUCH: $*" >&2; exit 1; }
usage() { echo "Aufruf: $0 --freigegeben | --help" >&2; }
if [ "$#" -gt 1 ]; then usage; exit 2; fi
case "${1:-}" in
  --help|-h) sed -n '2,/^set -euo/p' "$0" | sed '$d;s/^# \{0,1\}//'; exit 0;;
  --freigegeben|'') ;;
  *) usage; exit 2;;
esac
[ "${1:-}" = --freigegeben ] \
  || fail "Stufe 3 ist gesperrt, bis die Ionic-App angepasst oder abgeschaltet ist und die neuen nativen Apps im Umlauf sind. Danach mit --freigegeben aufrufen."
cd "${ATTENDIX_SUPABASE_DIR:-/opt/stack/attendix/supabase}"
q() { docker compose exec -T db psql -U postgres -d postgres -X -v ON_ERROR_STOP=1 -q "$@"; }

echo "== Vorprüfung"
[ -f "$sql_file" ] || fail "$sql_file fehlt (zusammen mit diesem Skript nach /tmp kopieren)"
[ "$(q -tA -c "select to_regprocedure('public.tenant_register_id(bigint)') is not null and to_regprocedure('public.public_register_tenant(text)') is not null and to_regprocedure('public.public_register_groups(text)') is not null;")" = t ] \
  || fail "register_link_schutz.sql oder public_song_sharing.sql fehlt"
echo "Spalten-Rechte von anon auf tenants (nach public_song_sharing_stufe2.sql nur id, shortName, longName):"
q -c "select string_agg(column_name, ', ' order by column_name) as anon_spalten from information_schema.column_privileges where grantee = 'anon' and table_schema = 'public' and table_name = 'tenants' and privilege_type = 'SELECT';"

echo
echo "Vorher: Link-Vorschau mit dem aktuellen server.mjs neu gestartet, functions/register auf Cloudflare veröffentlicht?"
read -r -p "Ionic angepasst oder abgeschaltet, neue native Apps im Umlauf, Link-Vorschau neu gestartet? (ja/nein) " answer
[ "$answer" = ja ] || fail "nicht bestätigt, nichts geändert"

echo "== Einspielen"
{ echo "set attendix.stufe3_freigegeben = 'ja';"; cat "$sql_file"; } | q

echo "== Prüfen (erwartet: f, f, t)"
q -c "select has_column_privilege('authenticated', 'public.tenants', 'register_id', 'SELECT') as auth_register_id, has_column_privilege('anon', 'public.tenants', 'register_id', 'SELECT') as anon_register_id, has_column_privilege('authenticated', 'public.tenants', 'longName', 'SELECT') as auth_longname;"

echo "== DONE"
