# shellcheck shell=bash
# Shared helpers for the release workflow (.github/workflows/deploy-cloudflare.yml).
# Sourced by tool/release/plan_release.sh, tool/release/ci_gate.sh and the
# version job of the workflow.
# Tests: tool/release/test_release_scripts.py

RELEASE_BOT_EMAIL='41898283+github-actions[bot]@users.noreply.github.com'

# True when commit $1 is a version commit of the release workflow: made by
# the bot, subject "Version x.y.z", and it only changes the version files of
# tool/release/release_version.py (the version line in pubspec.yaml, the
# appVersion line, version_history.json) and deletes changelog fragments.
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
  # Changelog fragments may only be deleted, never added or changed.
  files=$(git -c core.quotePath=false diff --name-only --diff-filter=d "$commit^" "$commit" \
    -- changelog/unreleased) || return 1
  [ -z "$files" ] || return 1
  # pubspec.yaml: only the version line; app_constants.dart: only the
  # appVersion line, both exactly as release_version.py writes them.
  diff=$(git diff -U0 "$commit^" "$commit" -- pubspec.yaml) || return 1
  if printf '%s\n' "$diff" | grep -E '^[+-]' | grep -vE '^(\+\+\+|---) ' \
      | grep -vqE '^[+-]version: [0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$'; then
    return 1
  fi
  diff=$(git diff -U0 "$commit^" "$commit" -- lib/core/constants/app_constants.dart) || return 1
  if printf '%s\n' "$diff" | grep -E '^[+-]' | grep -vE '^(\+\+\+|---) ' \
      | grep -vqE "^[+-]  static const String appVersion = '[0-9]+\.[0-9]+\.[0-9]+';$"; then
    return 1
  fi
  return 0
}

# True when commit $1 only changes docs (CI's paths-ignore: **/*.md, docs/**),
# so CI never runs for it. False for the first commit and on git errors.
is_docs_only_commit() {
  local files
  git rev-parse -q --verify "$1^" > /dev/null || return 1
  files=$(git -c core.quotePath=false diff --name-only "$1^" "$1") || return 1
  [ -z "$(printf '%s\n' "$files" | grep -vE '(^docs/|\.md$|^$)' || true)" ]
}

# master moved from $1 to $2 while a release ran. Prints "newer" when a
# newer state takes over: a commit in between changes code (its own CI
# starts a release after the merge) or is a version commit (another release
# already ran). Prints "docs" when only docs-only commits came in (they get
# no CI, so nothing starts a release for them). Status 1 when $1 is no
# longer part of master or git fails.
moved_on() {
  local old=$1 new=$2 commits commit
  git merge-base --is-ancestor "$old" "$new" || return 1
  commits=$(git rev-list "$old..$new") || return 1
  for commit in $commits; do
    if is_version_commit "$commit" || ! is_docs_only_commit "$commit"; then
      echo newer
      return 0
    fi
  done
  echo docs
}

# Version job: master is no longer the checked commit $1 (seen before the
# version commit or when its push was rejected). Ends the step:
#   - after a merge (EVENT=workflow_run) green without release (deploy=false)
#     when a newer state takes over (moved_on: newer); it never publishes an
#     older state,
#   - red otherwise: by hand (start again for the new state), after a merge
#     when only docs-only commits came in ("Re-run all jobs" plans with the
#     new master), or when master did not move or cannot be read.
master_moved() {
  local gated=$1 head state
  if ! git fetch -q --filter=blob:none origin master || ! head=$(git rev-parse FETCH_HEAD); then
    echo "::error title=Release gestoppt::master ließ sich nicht abrufen."
    exit 1
  fi
  if [ "$head" = "$gated" ]; then
    echo "::error title=Release gestoppt::Der Versions-Commit ließ sich nicht auf master (${gated:0:8}) pushen."
    exit 1
  fi
  if [ "${EVENT:-}" = workflow_run ] && state=$(moved_on "$gated" "$head") && [ "$state" = newer ]; then
    echo "Kein Release: master ist von ${gated:0:8} auf ${head:0:8} weitergezogen; der neuere Stand wird nach seiner CI veröffentlicht."
    summary "Kein Release: master ist von ${gated:0:8} auf ${head:0:8} weitergezogen; der neuere Stand wird nach seiner CI veröffentlicht."
    output deploy false
    exit 0
  fi
  if [ "${EVENT:-}" = workflow_run ]; then
    echo "::error title=Release gestoppt::master ist von ${gated:0:8} auf ${head:0:8} weitergezogen (nur Doku oder nicht mehr Teil von master). Im Lauf \"Re-run all jobs\" wählen: er plant mit dem neuen Stand."
  else
    echo "::error title=Release gestoppt::master hat sich seit dem Start geändert (${gated:0:8} → ${head:0:8}). Nach grüner CI erneut starten."
  fi
  exit 1
}

# Number of changelog fragments in commit $1 (quotePath off: names with
# umlauts stay unquoted and end in .json).
fragments_at() {
  local files
  files=$(git -c core.quotePath=false ls-tree --name-only "$1" changelog/unreleased/) || return 1
  printf '%s\n' "$files" | grep -c '\.json$' || true   # grep -c: 0 hits = status 1
}

# Writes key=value to the step outputs.
output() {
  printf '%s=%s\n' "$1" "$2" >> "${GITHUB_OUTPUT:-/dev/null}"
}

# Appends lines (one per argument) to the step summary.
summary() {
  printf '%s\n' "$@" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
}
