#!/usr/bin/env bash
# CI check of the release workflow (.github/workflows/deploy-cloudflare.yml,
# job "CI auf master grün?"). A release only goes out when CI passed for the
# master commit SHA the plan step fixed. Writes ok=true to $GITHUB_OUTPUT
# when it may go ahead.
#
# - Only CI runs of this repository on master started by push or by hand
#   count, never pull request runs; looked up per commit.
# - Commits CI skips on purpose (docs only: **/*.md, docs/**) count as
#   tested when the commit before them is.
# - A version commit of the release workflow (tool/release/release_lib.sh,
#   is_version_commit) whose own CI has not finished or not started counts
#   as tested when the commit before it is; if its CI finished red, that
#   counts.
# - Any other commit without a CI run (e.g. [skip ci]) stops the release.
# - CI still running: a release by hand stops (start again later); a
#   scheduled run ends green without release (ok=false), a later run catches
#   the slot up.
#
# Environment: SHA, EVENT, GITHUB_REPOSITORY, GH_TOKEN.
set -uo pipefail

# shellcheck source=tool/release/release_lib.sh
source "$(dirname "$0")/release_lib.sh"

start_ci="CI auf master von Hand starten: \`gh workflow run CI -R $GITHUB_REPOSITORY --ref master\`, nach grüner CI den Release erneut starten (ein fester Release holt den Slot selbst nach)."

stop() {
  echo "::error title=Release gestoppt::$1"
  summary "### Release gestoppt" "" "$1" "" "$2"
  exit 1
}

# Newest CI run of this repository for commit $1 on master, started by push
# or by hand. Prints "status<TAB>conclusion<TAB>url" or nothing; status 1
# when the API does not answer.
ci_run() {
  gh api "repos/$GITHUB_REPOSITORY/actions/workflows/ci.yml/runs?head_sha=$1&branch=master&per_page=50" \
    --jq '[.workflow_runs[]
      | select((.event == "push" or .event == "workflow_dispatch")
        and .head_repository.full_name == env.GITHUB_REPOSITORY)]
      | first // empty
      | [.status, (.conclusion // "-"), .html_url] | @tsv'
}

output ok false
for commit in $(git rev-list --first-parent -n 100 "$SHA"); do
  short=${commit:0:8}
  if ! run=$(ci_run "$commit"); then
    stop "Der CI-Stand für master-Commit $short ist nicht abrufbar (GitHub-API)." \
      "Später erneut starten (ein fester Release holt den Slot selbst nach)."
  fi
  status='' conclusion='' url=''
  [ -n "$run" ] && IFS=$'\t' read -r status conclusion url <<< "$run"
  if is_version_commit "$commit" && [ "$status" != completed ]; then
    echo "$short ist ein Versions-Commit ohne fertige eigene CI; es zählt der Commit davor."
    continue
  fi
  if [ -n "$run" ]; then
    if [ "$status" != completed ]; then
      if [ "${EVENT:-}" = schedule ]; then
        echo "CI für master-Commit $short läuft noch ($url); ein späterer Lauf holt den Slot nach."
        summary "Kein Release: CI für master-Commit $short läuft noch ($url); ein späterer Lauf holt den Slot nach."
        exit 0
      fi
      stop "CI für master-Commit $short läuft noch: $url" \
        "Nach dem Ende der CI den Release erneut starten."
    fi
    if [ "$conclusion" != success ]; then
      stop "CI für master-Commit $short ist nicht grün ($conclusion): $url" \
        "War es ein vorübergehender Fehler: im Lauf \"Re-run failed jobs\" (oder \`gh run rerun --failed <id> -R $GITHUB_REPOSITORY\`), sonst erst den Fehler beheben. Danach den Release erneut starten (ein fester Release holt den Slot nach, sobald ein neuer Commit auf master grün ist)."
    fi
    if [ "$commit" = "$SHA" ]; then
      echo "CI für $short ist grün: $url"
    else
      echo "CI für $short ist grün ($url), die neueren Commits ändern nur Doku oder die Version."
    fi
    output ok true
    exit 0
  fi
  # No CI run: fine only for docs-only commits (CI's paths-ignore).
  if ! git rev-parse -q --verify "$commit^" > /dev/null; then
    stop "Kein CI-Lauf für master-Commit $short gefunden." "$start_ci"
  fi
  code=$(git -c core.quotePath=false diff --name-only "$commit^" "$commit" \
    | grep -vE '(^docs/|\.md$)' || true)
  if [ -n "$code" ]; then
    subject=$(git log -1 --format=%s "$commit")
    stop "Für master-Commit $short ($subject) gibt es keinen CI-Lauf, er ändert aber Code (z. B. [skip ci])." "$start_ci"
  fi
done
stop "In den letzten 100 master-Commits wurde kein CI-Lauf gefunden." "$start_ci"
