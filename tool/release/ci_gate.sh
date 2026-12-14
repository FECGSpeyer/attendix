#!/usr/bin/env bash
# CI check of the release workflow (.github/workflows/deploy-cloudflare.yml,
# job "CI auf master grün?"). A release only goes out when CI passed for the
# master commit SHA the plan step fixed. Writes ok=true to $GITHUB_OUTPUT
# when it may go ahead.
#
# - Only CI runs of this repository on master started by push or by hand
#   count, never pull request runs; looked up per commit. Only their check
#   jobs count (jobs API), not jobs that only publish (Publish Test
#   Dashboard). Green needs a finished run, all check jobs finished, at
#   least one of them successful and none red. With several runs for a
#   commit the newest one decides; while it still runs, the commit counts as
#   running (an older red or green run does not overrule it).
# - Commits CI skips on purpose (docs only: **/*.md, docs/**) count as
#   tested when the commit before them is.
# - A version commit of the release workflow (tool/release/release_lib.sh,
#   is_version_commit) whose own CI has not finished or not started counts
#   as tested when the commit before it is; if its CI finished red, that
#   counts.
# - Any other commit without a CI run (e.g. [skip ci]) stops the release.
# - After a merge (EVENT=workflow_run) SHA may be newer than the commit whose
#   CI started the run. CI still running, red or missing for SHA: the run
#   ends green without release (ok=false); the CI of the newer merge starts
#   its own run, a red CI is already reported by CI itself. Only API errors
#   stop it (nothing else would try again; "Re-run all jobs" does).
# - Releases by hand stop in all these cases.
#
# Environment: SHA, EVENT, GITHUB_REPOSITORY, GH_TOKEN.
set -uo pipefail

# shellcheck source=tool/release/release_lib.sh
source "$(dirname "$0")/release_lib.sh"

start_ci="CI auf master von Hand starten: \`gh workflow run CI -R $GITHUB_REPOSITORY --ref master\`; ein Release von Hand danach erneut starten."

# After a merge: no release, green (see above). By hand: stop.
stop() {
  if [ "${EVENT:-}" = workflow_run ]; then
    echo "Kein Release: $1"
    summary "Kein Release: $1" "" "$2"
    exit 0
  fi
  echo "::error title=Release gestoppt::$1"
  summary "### Release gestoppt" "" "$1" "" "$2"
  exit 1
}

# API errors stop every run (fail closed).
api_error() {
  echo "::error title=Release gestoppt::$1"
  summary "### Release gestoppt" "" "$1" "" "Später erneut starten (nach einem Merge: im Lauf \"Re-run all jobs\")."
  exit 1
}

# Jobs of the CI workflow that only publish something (no check). Their
# result never counts; every other job (Analyze, Test …, Build web) does,
# also ones added later.
PUBLISH_JOBS='["Publish Test Dashboard"]'

# CI result for commit $1 on master, from CI runs of this repository started
# by push or by hand, judged by their check jobs only (jobs API, latest
# attempt). The newest run decides: "running" while it or one of its check
# jobs is not finished, "green" when all check jobs finished, at least one
# succeeded and none is red, else "red" with the red jobs. Prints
# "state<TAB>detail<TAB>url", or nothing without a run; status 1 when the API
# does not answer properly (fail closed).
ci_state() {
  local runs id url status verdict
  runs=$(gh api "repos/$GITHUB_REPOSITORY/actions/workflows/ci.yml/runs?head_sha=$1&branch=master&per_page=50" \
    --jq '[.workflow_runs[]
      | select((.event == "push" or .event == "workflow_dispatch")
        and .head_repository.full_name == env.GITHUB_REPOSITORY)]
      | sort_by(-.id) | .[] | [.id, .html_url, .status] | @tsv') || return 1
  [ -n "$runs" ] || return 0
  IFS=$'\t' read -r id url status <<< "$runs"   # newest run first
  [[ "$id" =~ ^[0-9]+$ ]] || return 1
  if [ "$status" != completed ]; then
    printf 'running\t-\t%s\n' "$url"
    return 0
  fi
  # shellcheck disable=SC2016  # $j and $n are jq variables
  verdict=$(PUBLISH_JOBS="$PUBLISH_JOBS" gh api "repos/$GITHUB_REPOSITORY/actions/runs/$id/jobs?per_page=100" \
    --jq 'if .total_count != (.jobs | length) then "incomplete" else
      [.jobs[] | select(.name as $n | env.PUBLISH_JOBS | fromjson | index($n) | not)] as $j
      | [$j[] | select(.conclusion != "success" and .conclusion != "skipped" and .conclusion != "neutral")] as $bad
      | if any($j[]; .status != "completed") then "running"
        elif ($bad | length) > 0 then "red\t" + ([$bad[] | "\(.name): \(.conclusion)"] | join(", "))
        elif any($j[]; .conclusion == "success") then "green"
        else "red\tkein Prüf-Job erfolgreich gelaufen" end end') || return 1
  case "$verdict" in
    green) printf 'green\t-\t%s\n' "$url" ;;
    red$'\t'*) printf '%s\t%s\n' "$verdict" "$url" ;;
    running) printf 'running\t-\t%s\n' "$url" ;;
    *) return 1 ;;   # incomplete job list or unexpected answer: fail closed
  esac
}

output ok false
for commit in $(git rev-list --first-parent -n 100 "$SHA"); do
  short=${commit:0:8}
  if ! run=$(ci_state "$commit"); then
    api_error "Der CI-Stand für master-Commit $short ist nicht abrufbar (GitHub-API)"
  fi
  state='' detail='' url=''
  [ -n "$run" ] && IFS=$'\t' read -r state detail url <<< "$run"
  if is_version_commit "$commit" && [ "$state" != green ] && [ "$state" != red ]; then
    echo "$short ist ein Versions-Commit ohne fertige eigene CI; es zählt der Commit davor."
    continue
  fi
  if [ -n "$run" ]; then
    if [ "$state" = running ]; then
      stop "CI für master-Commit $short läuft noch: $url" \
        "Nach einem Merge übernimmt der Lauf, den das Ende dieser CI startet; ein Release von Hand danach erneut starten."
    fi
    if [ "$state" != green ]; then
      stop "CI für master-Commit $short ist nicht grün ($detail): $url" \
        "War es ein vorübergehender Fehler: im Lauf \"Re-run failed jobs\" (oder \`gh run rerun --failed <id> -R $GITHUB_REPOSITORY\`), sonst erst den Fehler beheben. Danach veröffentlicht der nächste grüne CI-Lauf auf master (auch der wiederholte) von selbst; ein Release von Hand danach erneut starten."
    fi
    if [ "$commit" = "$SHA" ]; then
      echo "CI für $short ist grün (Prüf-Jobs): $url"
    else
      echo "CI für $short ist grün (Prüf-Jobs, $url), die neueren Commits ändern nur Doku oder die Version."
    fi
    output ok true
    exit 0
  fi
  # No CI run: fine only for docs-only commits (CI's paths-ignore).
  if ! git rev-parse -q --verify "$commit^" > /dev/null; then
    stop "Kein CI-Lauf für master-Commit $short gefunden." "$start_ci"
  fi
  if ! is_docs_only_commit "$commit"; then
    subject=$(git log -1 --format=%s "$commit")
    stop "Für master-Commit $short ($subject) gibt es keinen CI-Lauf, er ändert aber Code (z. B. [skip ci])." "$start_ci"
  fi
done
stop "In den letzten 100 master-Commits wurde kein CI-Lauf gefunden." "$start_ci"
