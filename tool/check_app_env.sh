#!/usr/bin/env bash
# Stops a build whose .env.app still points at the old Supabase cloud project.
# Production runs self-hosted behind https://api.attendix.de since November
# 2026; an app built with a *.supabase.co address can still read from the old
# project but every save fails ("Fehler beim Speichern"), and an OTA patch
# cannot fix it because .env.app is an asset. Set ALLOW_SUPABASE_CO=1 only for
# a deliberate test against a supabase.co project.
set -euo pipefail
file="${1:-.env.app}"
if [[ ! -f "$file" ]]; then
  echo "check_app_env: missing $file" >&2
  exit 1
fi
url=$(grep -E '^SUPABASE_URL=' "$file" | tail -n 1 | cut -d= -f2- | tr -d "\"' \r")
if [[ -z "$url" ]]; then
  echo "check_app_env: $file has no SUPABASE_URL" >&2
  exit 1
fi
if [[ "$url" == *.supabase.co* && "${ALLOW_SUPABASE_CO:-0}" != "1" ]]; then
  echo "check_app_env: ERROR: SUPABASE_URL in $file is $url (old Supabase cloud project)." >&2
  echo "check_app_env: Use https://api.attendix.de in the .env this build reads (or set ALLOW_SUPABASE_CO=1 for a deliberate test)." >&2
  exit 1
fi
echo "check_app_env: SUPABASE_URL=$url"
