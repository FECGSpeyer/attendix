#!/usr/bin/env bash
# Stufe 2 des Registrierungslink-Schutzes (register_link_schutz_stufe2.sql)
# auf dem VPS einspielen. Erst, wenn die Voraussetzungen im Kopf der
# SQL-Datei erfüllt sind (neue App im Web und in den nativen Apps im Umlauf,
# Ionic-App angepasst oder abgeschaltet).
#
# Vom eigenen Rechner aus, im Repo:
#   scp supabase/sql/register_link_schutz_stufe2.sql supabase/sql/register_link_schutz_stufe2.sh <vps>:/tmp/
#   ssh -t <vps> 'sudo bash /tmp/register_link_schutz_stufe2.sh --policies' # nur lesen
#   ssh -t <vps> 'sudo bash /tmp/register_link_schutz_stufe2.sh --check'    # nur prüfen
#   ssh -t <vps> 'sudo bash /tmp/register_link_schutz_stufe2.sh'           # einspielen
#
# --policies liest nur die Policies auf player und "tenantUsers" (Rollen,
# pending, "userId", USING der anon-Policies) und ändert nichts.
# --check ändert nichts: zeigt die Policies auf player und "tenantUsers"
# und spielt die Datei in einer Transaktion durch, die am Ende
# zurückgerollt wird (zeigt, was umgestellt würde und ob eine Prüfung
# abbricht).
set -euo pipefail

usage() { echo "Aufruf: $0 [--policies|--check|--help]" >&2; }
if [ "$#" -gt 1 ]; then usage; exit 2; fi
mode=${1:-}
case "$mode" in
  ''|--check|--policies) ;;
  --help|-h) sed -n '2,/^set -euo/p' "$0" | sed '$d;s/^# \{0,1\}//'; exit 0;;
  *) usage; exit 2;;
esac
here=$(cd "$(dirname "$0")" && pwd)
sql_file="$here/register_link_schutz_stufe2.sql"
cd "${ATTENDIX_SUPABASE_DIR:-/opt/stack/attendix/supabase}"
q() { docker compose exec -T db psql -U postgres -d postgres -X -v ON_ERROR_STOP=1 -q "$@"; }
fail() { echo "ABBRUCH: $*" >&2; exit 1; }
policies() {
  q -c "select tablename, policyname, permissive, roles, cmd, qual, with_check from pg_policies where schemaname = 'public' and tablename in ('player', 'tenantUsers') order by 1, 2;"
}

if [ "$mode" = --policies ]; then
  echo "== Policies auf player und tenantUsers (nur lesen)"
  policies
  echo "== DONE"
  exit 0
fi

echo "== Vorprüfung"
[ -f "$sql_file" ] || fail "$sql_file fehlt (zusammen mit diesem Skript nach /tmp kopieren)"
[ "$(q -tA -c "select to_regprocedure('private.registration_link_tenant(bigint)') is not null and to_regprocedure('public.tenant_register_id(bigint)') is not null;")" = t ] \
  || fail "Stufe 1 (register_link_schutz.sql) fehlt"

echo "== Policies auf player und tenantUsers (vorher)"
policies

echo "== Probelauf (wird zurückgerollt)"
# The dry run swaps the one final "commit;" for "rollback;": refuse when
# that line is not there exactly once (e.g. CRLF line endings).
[ "$(grep -cx 'commit;' "$sql_file")" = 1 ] || fail "$sql_file hat nicht genau eine Zeile 'commit;' (Zeilenenden?)"
sed 's/^commit;$/rollback;/' "$sql_file" | q || fail "Probelauf abgebrochen, nichts geändert (Meldung oben)"

if [ "$mode" = --check ]; then
  echo "Nur geprüft, nichts geändert."
  echo "== DONE"
  exit 0
fi

echo
echo "Checkliste vor dem Einspielen:"
echo "  [ ] Neue App im Web, auf dem Mac, dem iPhone und auf Android im Umlauf"
echo "  [ ] Ionic-App schickt den Kopf x-register-id mit oder ist abgeschaltet"
echo "  [ ] Probelauf (--check) oben ohne Abbruch durchgelaufen"
echo "Ältere App-Builds und die Ionic-App fragen sich danach nicht mehr per Link an."
read -r -p "Alles erledigt? (ja/nein) " answer
[ "$answer" = ja ] || fail "nicht bestätigt, nichts geändert"

echo "== Einspielen"
q < "$sql_file"

echo "== Policies auf player und tenantUsers (nachher)"
policies

echo "== DONE"
