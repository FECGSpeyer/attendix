# shellcheck shell=bash
# Shared helpers for the release workflow (.github/workflows/deploy-cloudflare.yml).
# Sourced by tool/release/plan_release.sh, tool/release/ci_gate.sh and the
# version job of the workflow.
# Tests: tool/release/test_release_scripts.py

RELEASE_BOT_EMAIL='41898283+github-actions[bot]@users.noreply.github.com'

# git diff as the scripts read it: no rename detection (a rename shows as
# delete + add, so a moved file is seen under both names), fixed a/ b/
# prefixes, no external diff tools or text conversion.
release_diff() {
  git -c core.quotePath=false diff --no-renames --no-ext-diff --no-textconv \
    --src-prefix=a/ --dst-prefix=b/ "$@"
}

# True when the -U0 diff $1 of the single file $2 changes at least one line
# and every changed line matches the ERE in $3. File headers are skipped
# exactly ("--- a/<file>", "+++ b/<file>", "diff --git", "index"), only
# before the first hunk; anything else there (new, deleted or mode-changed
# file) and any other line after it make it false. No pipe: under
# pipefail an early exit of a reader cannot turn a mismatch into a match.
only_changed_lines() {
  [ -n "$1" ] || return 1
  FILE=$2 LINE_RE=$3 awk '
    !hunk && ($0 == "--- a/" ENVIRON["FILE"] || $0 == "+++ b/" ENVIRON["FILE"] \
      || /^diff --git / || /^index [0-9a-f]+\.\.[0-9a-f]+( [0-7]+)?$/) { next }
    /^@@ / { hunk = 1; next }
    hunk && $0 ~ ENVIRON["LINE_RE"] { changed++; next }
    { bad = 1; exit }
    END { exit (bad || !changed) }' <<< "$1"
}

# True when commit $1 is a version commit of the release workflow: made by
# the bot, subject "Version x.y.z", one parent, and it only changes the
# version files of tool/release/release_version.py (the version line in
# pubspec.yaml and the appVersion line, both required, version_history.json)
# and deletes changelog fragments.
is_version_commit() {
  local commit=$1 file files diff subject
  subject=$(git log -1 --format=%s "$commit") || return 1
  [[ "$subject" =~ ^Version\ [0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
  [ "$(git log -1 --format=%ae "$commit")" = "$RELEASE_BOT_EMAIL" ] || return 1
  git rev-parse -q --verify "$commit^" > /dev/null || return 1
  ! git rev-parse -q --verify "$commit^2" > /dev/null || return 1
  # Any git error: no version commit (the CI check then wants its own CI).
  files=$(release_diff --name-only "$commit^" "$commit") || return 1
  [ -n "$files" ] || return 1
  while IFS= read -r file; do
    case "$file" in
      pubspec.yaml|lib/core/constants/app_constants.dart|assets/version_history.json) ;;
      changelog/unreleased/*.json) ;;
      *) return 1 ;;
    esac
  done <<< "$files"
  # Changelog fragments may only be deleted, never added or changed.
  files=$(release_diff --name-only --diff-filter=d "$commit^" "$commit" \
    -- changelog/unreleased) || return 1
  [ -z "$files" ] || return 1
  # pubspec.yaml: only the version line; app_constants.dart: only the
  # appVersion line, both exactly as release_version.py writes them.
  diff=$(release_diff -U0 "$commit^" "$commit" -- pubspec.yaml) || return 1
  only_changed_lines "$diff" pubspec.yaml \
    '^[+-]version: [0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$' || return 1
  diff=$(release_diff -U0 "$commit^" "$commit" -- lib/core/constants/app_constants.dart) || return 1
  only_changed_lines "$diff" lib/core/constants/app_constants.dart \
    "^[+-]  static const String appVersion = '[0-9]+\.[0-9]+\.[0-9]+';\$" || return 1
}

# True when commit $1 only changes docs (CI's paths-ignore: **/*.md, docs/**),
# so CI never runs for it. False for the first commit and on git errors.
# Compared with the first parent (a merge commit shows the whole merge).
is_docs_only_commit() {
  local files
  git rev-parse -q --verify "$1^" > /dev/null || return 1
  files=$(release_diff --name-only "$1^" "$1") || return 1
  [ -z "$(grep -vE '(^docs/|\.md$|^$)' <<< "$files" || true)" ]
}

# True when the message of commit $1 skips push workflows on GitHub
# ([skip ci], [ci skip], [no ci], [skip actions], [actions skip] or the
# trailer "skip-checks: true"), so it gets no CI run.
skips_ci() {
  local message
  message=$(git log -1 --format=%B "$1") || return 1
  grep -qiE '\[(skip ci|ci skip|no ci|skip actions|actions skip)\]|^skip-checks: *true' <<< "$message"
}

# master moved from $1 to $2 while a release ran. The newest commit in
# between (first parent: the merges on master) that is not docs-only
# decides:
#   - "newer": a version commit (another release already ran) or a pushed
#     merge with CI: once its CI is green, it starts a release itself (when
#     it is red, the fragments go out with the next green merge),
#   - "skipped": a merge with [skip ci]: it gets no CI, nothing releases,
#   - "docs": only docs-only commits came in (they get no CI either).
# Status 1 when $1 is no longer part of master or git fails.
moved_on() {
  local old=$1 new=$2 commits commit
  git merge-base --is-ancestor "$old" "$new" || return 1
  commits=$(git rev-list --first-parent "$old..$new") || return 1
  for commit in $commits; do   # newest first
    if is_version_commit "$commit"; then
      echo newer
      return 0
    fi
    is_docs_only_commit "$commit" && continue
    if skips_ci "$commit"; then
      echo skipped
    else
      echo newer
    fi
    return 0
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
#     new master) or a [skip ci] merge (no CI, so nothing would release it),
#     or when master did not move or cannot be read.
master_moved() {
  local gated=$1 head state=''
  if ! git fetch -q --filter=blob:none origin master || ! head=$(git rev-parse FETCH_HEAD); then
    echo "::error title=Release gestoppt::master ließ sich nicht abrufen."
    exit 1
  fi
  if [ "$head" = "$gated" ]; then
    echo "::error title=Release gestoppt::Der Versions-Commit ließ sich nicht auf master (${gated:0:8}) pushen."
    exit 1
  fi
  if [ "${EVENT:-}" != workflow_run ]; then
    echo "::error title=Release gestoppt::master hat sich seit dem Start geändert (${gated:0:8} → ${head:0:8}). Nach grüner CI erneut starten."
    exit 1
  fi
  state=$(moved_on "$gated" "$head") || state=''
  case "$state" in
    newer)
      local note="Kein Release: master ist von ${gated:0:8} auf ${head:0:8} weitergezogen; der neuere Stand wird nach seiner grünen CI veröffentlicht (ist sie rot, mit dem nächsten grünen Merge)."
      echo "$note"
      summary "$note"
      output deploy false
      exit 0 ;;
    skipped)
      echo "::error title=Release gestoppt::master ist von ${gated:0:8} auf ${head:0:8} weitergezogen, der neueste Merge trägt [skip ci] (keine CI, also kein Release). CI von Hand starten (\`gh workflow run CI -R ${GITHUB_REPOSITORY:-FECGSpeyer/attendix} --ref master\`) und nach grüner CI einen Release von Hand starten, oder auf den nächsten grünen Merge warten." ;;
    *)
      echo "::error title=Release gestoppt::master ist von ${gated:0:8} auf ${head:0:8} weitergezogen (nur Doku oder nicht mehr Teil von master). Im Lauf \"Re-run all jobs\" wählen: er plant mit dem neuen Stand." ;;
  esac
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
