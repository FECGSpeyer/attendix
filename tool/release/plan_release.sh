#!/usr/bin/env bash
# Plan step of the release workflow (.github/workflows/deploy-cloudflare.yml,
# job "Release planen"). Decides whether this run releases, and which master
# commit. Writes release=true|false and sha=<commit> to $GITHUB_OUTPUT.
# Always ends with status 0 when there is simply nothing to release; status 1
# only when a release by hand cannot go ahead.
#
# Scheduled runs (EVENT=schedule), every half hour: fixed release slots are
# 12:00 and 17:00 Europe/Berlin. A run releases when
#   - scheduled releases are not paused (repository variable
#     SCHEDULED_RELEASES=off),
#   - a slot is due: the newest slot <= now is at most SLOT_MAX_AGE seconds
#     old (default 5 hours: 12:00 can be caught up until 16:59, 17:00 until
#     21:59; GitHub often starts scheduled runs late),
#   - there was no release since that slot (no version commit of the bot on
#     master committed at or after the slot), so a slot never releases twice,
#   - there is at least one changelog fragment,
#   - no release by hand is waiting or running (it takes the fragments; with
#     skip_version it does not, then a later scheduled run catches the slot
#     up), and the API answers (fail closed),
#   - no scheduled run of this slot already failed for the same commit (a red
#     CI is reported once per slot, not every half hour).
# The commit is master as it is now. Whether CI is green is checked next
# (tool/release/ci_gate.sh).
#
# Releases by hand (EVENT=workflow_dispatch): the commit they were started on
# (DISPATCH_SHA). Unless dry_run, they first wait for a running scheduled
# release; if that one released meanwhile, the run moves on to the new master
# commit when only version commits came in between, and ends without release
# when it has nothing left to publish.
#
# Environment: EVENT, RUN_ID, GITHUB_REPOSITORY, GH_TOKEN, DISPATCH_SHA,
# DRY_RUN, SKIP_VERSION, SCHEDULED_RELEASES; for tests BERLIN_NOW (epoch
# seconds), WAIT_SECONDS, WAIT_TRIES, SLOT_MAX_AGE.
set -uo pipefail

# shellcheck source=tool/release/release_lib.sh
source "$(dirname "$0")/release_lib.sh"

SLOT_MAX_AGE=${SLOT_MAX_AGE:-18000}
WAIT_SECONDS=${WAIT_SECONDS:-30}
WAIT_TRIES=${WAIT_TRIES:-80}   # 80 x 30 s = 40 minutes

no_release() {
  echo "Kein Release: $1"
  summary "Kein Release: $1"
  output release false
  exit 0
}

stop() {
  echo "::error title=Release gestoppt::$1"
  summary "### Release gestoppt" "" "$1"
  exit 1
}

fragments_at() {
  git ls-tree --name-only "$1" changelog/unreleased/ | grep -c '\.json$'
}

berlin() {
  TZ=Europe/Berlin date "$@"
}

if [ "${EVENT:-}" = schedule ]; then
  if [ "${SCHEDULED_RELEASES:-}" = off ]; then
    no_release "feste Releases sind pausiert (Repository-Variable SCHEDULED_RELEASES=off)."
  fi
  now=${BERLIN_NOW:-$(date +%s)}
  today=$(berlin -d "@$now" +%F)
  noon=$(berlin -d "$today 12:00" +%s)
  yesterday=$(berlin -d "@$((noon - 86400))" +%F)
  slot=
  for candidate in "$today 17:00" "$today 12:00" "$yesterday 17:00"; do
    t=$(berlin -d "$candidate" +%s)
    if [ "$t" -le "$now" ]; then
      slot=$t
      break
    fi
  done
  slot_label=$(berlin -d "@$slot" '+%d.%m.%Y %H:%M')
  now_label=$(berlin -d "@$now" '+%H:%M')
  if [ $((now - slot)) -gt "$SLOT_MAX_AGE" ]; then
    no_release "um $now_label Uhr ist kein Slot fällig (der letzte, $slot_label Uhr, ist älter als $((SLOT_MAX_AGE / 3600)) Stunden; Releases gibt es um 12 und 17 Uhr)."
  fi
  sha=$(git rev-parse HEAD)
  # Newest version commit of the bot (-E: --author is a regex, too).
  last=$(git log -1 -E --grep='^Version [0-9]+\.[0-9]+\.[0-9]+$' \
    --author='<41898283\+github-actions\[bot\]@users\.noreply\.github\.com>' \
    --format=%ct HEAD)
  if [ -n "$last" ] && [ "$last" -ge "$slot" ]; then
    no_release "der Slot $slot_label Uhr ist schon veröffentlicht ($(berlin -d "@$last" '+%H:%M') Uhr)."
  fi
  fragments=$(fragments_at HEAD)
  if [ "$fragments" -eq 0 ]; then
    no_release "seit dem letzten Release keine Changelog-Fragmente auf master (Slot $slot_label Uhr)."
  fi
  if ! runs=$(active_runs); then
    no_release "der Stand der anderen Release-Läufe ist nicht abrufbar (GitHub-API); ein späterer Lauf holt den Slot $slot_label Uhr nach."
  fi
  read -r manual manual_skip _ <<< "$runs"
  if [ "$manual" -gt 0 ]; then
    no_release "ein Release von Hand wartet oder läuft und nimmt die Fragmente mit."
  fi
  if [ "$manual_skip" -gt 0 ]; then
    no_release "ein Release von Hand (skip_version) wartet oder läuft; ein späterer Lauf holt den Slot $slot_label Uhr nach."
  fi
  if ! failed=$(failed_scheduled_runs "$sha" "$slot"); then
    no_release "der Stand der anderen Release-Läufe ist nicht abrufbar (GitHub-API); ein späterer Lauf holt den Slot $slot_label Uhr nach."
  fi
  if [ "$failed" -gt 0 ]; then
    no_release "ein geplanter Lauf für Slot $slot_label Uhr ist für diesen Commit schon gescheitert (siehe dort); nach einem neuen Commit auf master wird es erneut versucht."
  fi
  echo "Geplanter Release für Slot $slot_label Uhr: $fragments Fragment(e), Commit ${sha:0:8}"
  summary "Geplanter Release für Slot $slot_label Uhr: $fragments Fragment(e), Commit ${sha:0:8}"
  output release true
  output sha "$sha"
  exit 0
fi

# Release by hand.
sha=${DISPATCH_SHA:?}
if [ "${DRY_RUN:-}" != true ]; then
  waited=false
  for ((try = 1; ; try++)); do
    if runs=$(active_runs); then
      read -r _ _ scheduled <<< "$runs"
      [ "$scheduled" -eq 0 ] && break
      echo "Ein geplanter Release läuft noch, warte …"
      waited=true
    else
      # Fail closed: without an answer from the API, assume it is busy.
      echo "Stand der geplanten Läufe nicht abrufbar (GitHub-API), warte …"
    fi
    if [ "$try" -ge "$WAIT_TRIES" ]; then
      stop "Ein geplanter Release läuft seit über $((WAIT_TRIES * WAIT_SECONDS / 60)) Minuten (oder die GitHub-API antwortet nicht). Danach erneut starten."
    fi
    sleep "$WAIT_SECONDS"
  done
  if [ "$waited" = true ]; then
    git fetch -q --depth=50 origin master || stop "master ließ sich nicht abrufen."
    head=$(git rev-parse FETCH_HEAD)
    if [ "$head" != "$sha" ]; then
      for commit in $(git rev-list "$sha..$head"); do
        if ! is_version_commit "$commit"; then
          stop "Während des Wartens kamen neue Commits auf master (${commit:0:8}). Den Release für den neuen Stand erneut starten."
        fi
      done
      echo "Der geplante Release hat master auf ${head:0:8} gebracht; dieser Release nimmt diesen Stand."
      summary "Der geplante Release hat master auf ${head:0:8} gebracht; dieser Release nimmt diesen Stand."
      sha=$head
      if [ "${SKIP_VERSION:-}" != true ] && [ "$(fragments_at "$sha")" -eq 0 ]; then
        no_release "der geplante Release hat schon alles veröffentlicht (keine Fragmente mehr)."
      fi
    fi
  fi
fi
output release true
output sha "$sha"
