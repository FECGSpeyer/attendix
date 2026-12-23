#!/usr/bin/env bash
# Takes the Edge Functions and SQL files over from the old Ionic repo
# FECGSpeyer/attendance (main) into this repo, for the switch day: until then
# the old repo deploys most functions, so changes made there after the first
# takeover (state 0b2ab51, 23.12.2026) must come over before this repo becomes
# the owner (deploy/vps/functions/README.md). Delete this script afterwards.
#
#   bash tool/functions/sync_from_legacy.sh            # copy, then review git diff
#   bash tool/functions/sync_from_legacy.sh --check    # only list differences
#
# Not copied: _shared/send-push.ts, _shared/i18n.ts, _shared/log-notification.ts
# (this repo's versions use npm:@supabase/supabase-js and fetch timeouts). If
# the old repo changed them after 0b2ab51, the script names them: carry the
# change over by hand.
set -euo pipefail

BASE=0b2ab51
KEEP=(_shared/send-push.ts _shared/i18n.ts _shared/log-notification.ts)
root=$(git rev-parse --show-toplevel)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

git clone -q --filter=blob:none --no-checkout https://github.com/FECGSpeyer/attendance.git "$work/legacy"
git -C "$work/legacy" checkout -q origin/main -- supabase
echo "Altes Repo: $(git -C "$work/legacy" rev-parse --short origin/main)"

for f in "${KEEP[@]}"; do
  if [ -n "$(git -C "$work/legacy" log --oneline "$BASE"..origin/main -- "supabase/functions/$f")" ]; then
    echo "::warning:: $f wurde im alten Repo seit $BASE geändert, von Hand übertragen:"
    git -C "$work/legacy" log --oneline "$BASE"..origin/main -- "supabase/functions/$f"
  fi
done

if [ "${1:-}" = "--check" ]; then
  keep_re=$(printf '%s|' "${KEEP[@]}"); keep_re="supabase/functions/(${keep_re%|}) "
  out=$(diff -rq -x main "$work/legacy/supabase/functions" "$root/supabase/functions" \
    | grep -v "^Only in $root/supabase/functions" | grep -vE "$keep_re" || true)
  [ -n "$out" ] && echo "$out" || echo "Functions: keine Unterschiede"
  out=$(diff -rq "$work/legacy/supabase/sql" "$root/supabase/sql" | grep -v "^Only in $root" || true)
  [ -n "$out" ] && echo "$out" || echo "SQL: keine Unterschiede"
  exit 0
fi

# Deletions in the old repo are not mirrored (this repo has more files):
# name them, so they can be removed here by hand.
deleted=$(git -C "$work/legacy" log --diff-filter=D --name-only --format= "$BASE"..origin/main -- supabase | sort -u)
if [ -n "$deleted" ]; then
  echo "::warning:: Im alten Repo seit $BASE gelöscht, hier von Hand prüfen:"
  echo "$deleted"
fi

for dir in "$work/legacy/supabase/functions"/*/; do
  name=$(basename "$dir")
  [ "$name" = main ] && continue
  if [ "$name" = _shared ]; then
    for file in "$dir"*; do
      base=$(basename "$file")
      case " ${KEEP[*]} " in *" _shared/$base "*) continue ;; esac
      cp "$file" "$root/supabase/functions/_shared/$base"
    done
  else
    rm -rf "$root/supabase/functions/$name"
    cp -r "$dir" "$root/supabase/functions/$name"
  fi
done
cp "$work/legacy/supabase/sql/"* "$root/supabase/sql/"
echo "Übernommen. Jetzt prüfen: git status && git diff"
