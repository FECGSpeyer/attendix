# shellcheck shell=bash
# Shared helpers for the release workflow (.github/workflows/deploy-cloudflare.yml).
# Sourced by tool/release/plan_release.sh and tool/release/ci_gate.sh.
# Tests: tool/release/test_release_scripts.py

RELEASE_BOT_EMAIL='41898283+github-actions[bot]@users.noreply.github.com'

# True when commit $1 is a version commit of the release workflow: made by
# the bot, subject "Version x.y.z", and it only changes the version files of
# tool/release/release_version.py (the version line in pubspec.yaml,
# appVersion, version_history.json, deleted changelog fragments).
is_version_commit() {
  local commit=$1 file files diff
  git log -1 --format=%s "$commit" | grep -qE '^Version [0-9]+\.[0-9]+\.[0-9]+$' || return 1
  [ "$(git log -1 --format=%ae "$commit")" = "$RELEASE_BOT_EMAIL" ] || return 1
  git rev-parse -q --verify "$commit^" > /dev/null || return 1
  # Any git error: no version commit (the CI check then wants its own CI).
  files=$(git -c core.quotePath=false diff --name-only "$commit^" "$commit") || return 1
  [ -n "$files" ] || return 1
  while IFS= read -r file; do
    case "$file" in
      pubspec.yaml|lib/core/constants/app_constants.dart|assets/version_history.json) ;;
      changelog/unreleased/*.json) ;;
      *) return 1 ;;
    esac
  done <<< "$files"
  # pubspec.yaml: only the version line; app_constants.dart: only appVersion.
  diff=$(git diff -U0 "$commit^" "$commit" -- pubspec.yaml) || return 1
  if printf '%s\n' "$diff" | grep -E '^[+-]' | grep -vE '^(\+\+\+|---) ' \
      | grep -vqE '^[+-]version: '; then
    return 1
  fi
  diff=$(git diff -U0 "$commit^" "$commit" -- lib/core/constants/app_constants.dart) || return 1
  if printf '%s\n' "$diff" | grep -E '^[+-]' | grep -vE '^(\+\+\+|---) ' \
      | grep -vq 'static const String appVersion = '; then
    return 1
  fi
  return 0
}

# Unfinished runs of this workflow on master, apart from this run, in one
# request. Prints "<release> <skip_version> <scheduled>": releases by hand
# (without dry_run/skip_version), releases by hand with skip_version, and
# scheduled runs. dry_run runs are never counted (they publish nothing; the
# run name carries "(dry_run)"). Fails (status 1, no output) when the API
# does not answer properly, so callers can fail closed.
active_runs() {
  local out
  # shellcheck disable=SC2016  # $r is a jq variable
  out=$(gh api "repos/$GITHUB_REPOSITORY/actions/workflows/deploy-cloudflare.yml/runs?branch=master&per_page=100" \
    --jq '[.workflow_runs[]
        | select(.id != (env.RUN_ID | tonumber) and .status != "completed")] as $r
      | [([$r[] | select(.event == "workflow_dispatch"
            and (.display_title | test("\\((dry_run|skip_version)\\)") | not))] | length),
         ([$r[] | select(.event == "workflow_dispatch"
            and (.display_title | contains("(skip_version)"))
            and (.display_title | contains("(dry_run)") | not))] | length),
         ([$r[] | select(.event == "schedule")] | length)]
      | map(tostring) | join(" ")') || return 1
  [[ "$out" =~ ^[0-9]+\ [0-9]+\ [0-9]+$ ]] || return 1
  printf '%s\n' "$out"
}

# Scheduled runs of this workflow that failed for commit $1 since the epoch
# second $2 (to report a red CI once per slot instead of every half hour).
# Fails like active_runs.
failed_scheduled_runs() {
  local since out
  since=$(date -u -d "@$2" +%Y-%m-%dT%H:%M:%SZ)
  out=$(SINCE="$since" HEAD_SHA="$1" gh api \
    "repos/$GITHUB_REPOSITORY/actions/workflows/deploy-cloudflare.yml/runs?branch=master&event=schedule&per_page=100" \
    --jq '[.workflow_runs[]
        | select(.id != (env.RUN_ID | tonumber) and .event == "schedule" and .conclusion == "failure"
          and .head_sha == env.HEAD_SHA and .created_at >= env.SINCE)] | length') || return 1
  [[ "$out" =~ ^[0-9]+$ ]] || return 1
  printf '%s\n' "$out"
}

# Writes key=value to the step outputs.
output() {
  printf '%s=%s\n' "$1" "$2" >> "${GITHUB_OUTPUT:-/dev/null}"
}

# Appends lines (one per argument) to the step summary.
summary() {
  printf '%s\n' "$@" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
}
