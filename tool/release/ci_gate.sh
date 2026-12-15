#!/usr/bin/env bash
# CI check of the release workflow (.github/workflows/deploy-cloudflare.yml,
# job "CI auf master grün?"). A release only goes out when CI passed for the
# master commit SHA the plan step fixed. Writes ok=true to $GITHUB_OUTPUT
# when it may go ahead.
#
# - Only CI runs of this repository on master started by push or by hand
#   count, never pull request runs; looked up per commit and judged by
#   their jobs (jobs API). Green needs a finished run, all jobs finished, at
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
#   CI started the run. CI of a push still running, red or missing for SHA:
#   the run ends green without release (ok=false); a running push CI starts
#   the next run when it ends (handover), a red CI is already reported by CI
#   itself, and the fragments stay for the next green merge (warning in the
#   summary). Only a push CI hands over: when the newest run is one started
#   by hand and still running, the push runs of SHA decide; without one the
#   run stops red (nothing would start a release afterwards). API errors
#   stop it too ("Re-run all jobs" tries again).
# - Releases by hand stop in all these cases.
#
# Environment: SHA, EVENT, GITHUB_REPOSITORY, GH_TOKEN.
set -uo pipefail

# shellcheck source=tool/release/release_lib.sh
source "$(dirname "$0")/release_lib.sh"

start_ci="CI auf master von Hand starten: \`gh workflow run CI -R $GITHUB_REPOSITORY --ref master\`; ein Release von Hand danach erneut starten."

# After a merge: no release, green (see above); with a third argument
# "handover" a newer run takes over, otherwise the fragments stay behind
# (warning). By hand: stop.
stop() {
  if [ "${EVENT:-}" = workflow_run ]; then
    if [ "${3:-}" = handover ]; then
      echo "Kein Release: $1"
    else
      echo "::warning title=Kein Release::$1 Die Changelog-Fragmente bleiben bis zum nächsten grünen Merge liegen."
    fi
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

# CI result for commit $1 on master, from CI runs of this repository started
# by push or by hand ($2=push: push runs only), judged by their jobs (jobs
# API, latest attempt). The newest run decides: "running" while it or one of
# its jobs is not finished, "green" when all jobs finished, at least one
# succeeded and none is red, else "red" with the red jobs. Prints
# "state<TAB>detail<TAB>url<TAB>event", or nothing without a run; status 1
# when the API does not answer properly (fail closed).
ci_state() {
  local runs id url status event verdict
  runs=$(EVENTS="${2:-all}" gh api "repos/$GITHUB_REPOSITORY/actions/workflows/ci.yml/runs?head_sha=$1&branch=master&per_page=50" \
    --jq '[.workflow_runs[]
      | select((.event == "push" or (.event == "workflow_dispatch" and env.EVENTS != "push"))
        and .head_repository.full_name == env.GITHUB_REPOSITORY)]
      | sort_by(-.id) | .[] | [.id, .html_url, .status, .event] | @tsv') || return 1
  [ -n "$runs" ] || return 0
  IFS=$'\t' read -r id url status event <<< "$runs"   # newest run first
  [[ "$id" =~ ^[0-9]+$ ]] || return 1
  if [ "$status" != completed ]; then
    printf 'running\t-\t%s\t%s\n' "$url" "$event"
    return 0
  fi
  # shellcheck disable=SC2016  # $bad is a jq variable
  verdict=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$id/jobs?per_page=100" \
    --jq 'if .total_count != (.jobs | length) then "incomplete" else
      [.jobs[] | select(.conclusion != "success" and .conclusion != "skipped" and .conclusion != "neutral")] as $bad
      | if any(.jobs[]; .status != "completed") then "running"
        elif ($bad | length) > 0 then "red\t" + ([$bad[] | "\(.name): \(.conclusion)"] | join(", "))
        elif any(.jobs[]; .conclusion == "success") then "green"
        else "red\tkein Prüf-Job erfolgreich gelaufen" end end') || return 1
  case "$verdict" in
    green) printf 'green\t-\t%s\t%s\n' "$url" "$event" ;;
    red$'\t'*) printf '%s\t%s\t%s\n' "$verdict" "$url" "$event" ;;
    running) printf 'running\t-\t%s\t%s\n' "$url" "$event" ;;
    *) return 1 ;;   # incomplete job list or unexpected answer: fail closed
  esac
}

output ok false
for commit in $(git rev-list --first-parent -n 100 "$SHA"); do
  short=${commit:0:8}
  if ! run=$(ci_state "$commit"); then
    api_error "Der CI-Stand für master-Commit $short ist nicht abrufbar (GitHub-API)"
  fi
  state='' detail='' url='' event=''
  [ -n "$run" ] && IFS=$'\t' read -r state detail url event <<< "$run"
  if is_version_commit "$commit" && [ "$state" != green ] && [ "$state" != red ]; then
    echo "$short ist ein Versions-Commit ohne fertige eigene CI; es zählt der Commit davor."
    continue
  fi
  if [ -n "$run" ] && [ "$state" = running ] && [ "$event" != push ] && [ "${EVENT:-}" = workflow_run ]; then
    # A CI run started by hand never starts a release when it ends: the
    # push runs of this commit decide.
    hand_url=$url
    if ! run=$(ci_state "$commit" push); then
      api_error "Der CI-Stand für master-Commit $short ist nicht abrufbar (GitHub-API)"
    fi
    if [ -z "$run" ]; then
      echo "::error title=Release gestoppt::Für master-Commit $short läuft nur eine von Hand gestartete CI ($hand_url); sie startet danach keinen Release."
      summary "### Release gestoppt" "" "Für master-Commit $short läuft nur eine von Hand gestartete CI: $hand_url" "" \
        "Nach ihrem grünen Ende im Lauf \"Re-run all jobs\" wählen oder einen Release von Hand starten."
      exit 1
    fi
    IFS=$'\t' read -r state detail url event <<< "$run"
    echo "Für $short läuft eine von Hand gestartete CI ($hand_url); es zählt die CI des Pushs."
  fi
  if [ -n "$run" ]; then
    if [ "$state" = running ]; then
      stop "CI für master-Commit $short läuft noch: $url" \
        "Nach einem Merge übernimmt der Lauf, den das Ende dieser CI startet; ein Release von Hand danach erneut starten." \
        handover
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
