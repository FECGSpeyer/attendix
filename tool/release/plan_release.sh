#!/usr/bin/env bash
# Plan step of the release workflow (.github/workflows/deploy-cloudflare.yml,
# job "Release planen"). Decides whether this run releases, and which master
# commit. Writes release=true|false and sha=<commit> to $GITHUB_OUTPUT.
# Ends with status 0 when there is simply nothing to release; status 1 only
# when a release by hand cannot go ahead.
#
# After a merge (EVENT=workflow_run: the CI workflow finished), a run
# releases when
#   - the CI run that started it finished green for a push to master of this
#     repository (TRIGGER_CONCLUSION, TRIGGER_EVENT, TRIGGER_BRANCH,
#     TRIGGER_REPO). CI runs started by hand (also the one the release starts
#     for its own version commit) never release, and [skip ci] pushes have no
#     CI run at all,
#   - releases after merges are not paused (repository variable
#     AUTO_RELEASES=off),
#   - the commit of that CI run (TRIGGER_SHA) is still part of master,
#   - master as it is now has at least one changelog fragment. After a
#     release there is none left, so the CI of its version commit (or a later
#     run for the same state) never releases twice.
# The commit is master as it is now (HEAD of the checkout), not TRIGGER_SHA:
# when master moved on meanwhile, the newest state is the one to publish,
# never an older one. Whether CI is green for it is checked next
# (tool/release/ci_gate.sh): while the CI of a newer merge still runs, this
# run ends without release and the run after that CI takes over.
# The same goes for "Re-run" of an older green CI run of a push: it starts
# a run like a merge and publishes master as it is now (only with fragments
# and green CI for it), never the older commit of that CI run.
#
# Releases by hand (EVENT=workflow_dispatch): the commit they were started on
# (DISPATCH_SHA). Unless dry_run, when a release moved master on meanwhile
# (only version commits in between), the run takes the new master commit,
# and ends without release when it has nothing left to publish.
#
# Environment: EVENT, GITHUB_REPOSITORY, AUTO_RELEASES, TRIGGER_* (above);
# DISPATCH_SHA, DRY_RUN, SKIP_VERSION (by hand).
set -uo pipefail

# shellcheck source=tool/release/release_lib.sh
source "$(dirname "$0")/release_lib.sh"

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

if [ "${EVENT:-}" = workflow_run ]; then
  if [ "${TRIGGER_CONCLUSION:-}" != success ] || [ "${TRIGGER_EVENT:-}" != push ] \
      || [ "${TRIGGER_BRANCH:-}" != master ] || [ "${TRIGGER_REPO:-}" != "${GITHUB_REPOSITORY:-}" ]; then
    no_release "der CI-Lauf ist kein grüner Push auf master dieses Repos (${TRIGGER_EVENT:-?}, ${TRIGGER_BRANCH:-?}, ${TRIGGER_CONCLUSION:-?})."
  fi
  pause=$(printf '%s' "${AUTO_RELEASES:-}" | tr '[:upper:]' '[:lower:]')
  if [ "$pause" = off ]; then
    no_release "Releases nach dem Merge sind pausiert (Repository-Variable AUTO_RELEASES=off)."
  fi
  trigger=${TRIGGER_SHA:-}
  sha=$(git rev-parse HEAD) || no_release "master ist nicht lesbar."
  if ! [[ "$trigger" =~ ^[0-9a-f]{40}$ ]] || ! git merge-base --is-ancestor "$trigger" "$sha" 2> /dev/null; then
    no_release "der geprüfte Commit ${trigger:0:8} ist nicht (mehr) Teil von master."
  fi
  fragments=$(fragments_at "$sha") || no_release "master ist nicht lesbar."
  if [ "$fragments" -eq 0 ]; then
    no_release "keine unveröffentlichten Changelog-Fragmente auf master (${sha:0:8})."
  fi
  if [ "$sha" = "$trigger" ]; then
    note="Release nach dem Merge: $fragments Fragment(e), Commit ${sha:0:8}"
  else
    note="Release nach dem Merge: $fragments Fragment(e), master ist von ${trigger:0:8} auf ${sha:0:8} weitergezogen; veröffentlicht wird der neue Stand, wenn seine CI grün ist"
  fi
  echo "$note"
  summary "$note"
  output release true
  output sha "$sha"
  exit 0
fi

# Release by hand.
sha=${DISPATCH_SHA:?}
if [ "${DRY_RUN:-}" != true ]; then
  # Releases by hand wait for each other (concurrency group
  # deploy-manual), not for releases after a merge (deploy-release), so
  # they never replace a waiting one. A release that ran before or at the
  # same time may have moved master on by its version commit; if one pushes
  # later, the version job sees it (master_moved) and stops.
  git fetch -q origin master || stop "master ließ sich nicht abrufen."
  head=$(git rev-parse FETCH_HEAD) || stop "master ließ sich nicht lesen."
  if [ "$head" != "$sha" ]; then
    git merge-base --is-ancestor "$sha" "$head" \
      || stop "${sha:0:8} ist nicht mehr Teil von master. Den Release für den neuen Stand erneut starten."
    new_commits=$(git rev-list "$sha..$head") || stop "master ließ sich nicht lesen."
    for commit in $new_commits; do
      if ! is_version_commit "$commit"; then
        stop "Seit dem Start kamen neue Commits auf master (${commit:0:8}). Den Release für den neuen Stand erneut starten."
      fi
    done
    echo "Ein Release davor hat master auf ${head:0:8} gebracht; dieser Release nimmt diesen Stand."
    summary "Ein Release davor hat master auf ${head:0:8} gebracht; dieser Release nimmt diesen Stand."
    sha=$head
    left=$(fragments_at "$sha") || stop "master ließ sich nicht lesen."
    if [ "${SKIP_VERSION:-}" != true ] && [ "$left" -eq 0 ]; then
      no_release "der Release davor hat schon alles veröffentlicht (keine Fragmente mehr)."
    fi
  fi
fi
output release true
output sha "$sha"
