"""Tests for the release scripts of the deploy workflow.

tool/release/plan_release.sh (releases after a merge and by hand),
tool/release/ci_gate.sh (CI check) and the helpers in
tool/release/release_lib.sh run against a temporary git repository and a
fake `gh` that answers from JSON files through the real `jq`. Needs bash,
git and jq.

Run: python3 -m unittest tool/release/test_release_scripts.py
"""
import datetime
import json
import os
import pathlib
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
PLAN = ROOT / 'tool/release/plan_release.sh'
GATE = ROOT / 'tool/release/ci_gate.sh'
LIB = ROOT / 'tool/release/release_lib.sh'
WORKFLOW = ROOT / '.github/workflows/deploy-cloudflare.yml'
CI_WORKFLOW = ROOT / '.github/workflows/ci.yml'
DASHBOARD_WORKFLOW = ROOT / '.github/workflows/test-dashboard.yml'
BOT_NAME = 'github-actions[bot]'
BOT_EMAIL = '41898283+github-actions[bot]@users.noreply.github.com'

FAKE_GH = r'''#!/usr/bin/env bash
# Fake gh: "gh api <url> --jq <expr>" answers from $FAKE_GH_DIR.
[ -e "$FAKE_GH_DIR/fail" ] && exit 1
url=$2 expr=$4
case "$url" in
  */actions/runs/*/jobs*)
    id=${url#*/actions/runs/}; id=${id%%/*}
    file="$FAKE_GH_DIR/jobs_$id.json"
    [ -f "$file" ] || exit 1 ;;
  */ci.yml/runs*)
    sha=${url#*head_sha=}; sha=${sha%%&*}
    file="$FAKE_GH_DIR/ci_$sha.json"
    [ -f "$file" ] || file="$FAKE_GH_DIR/empty.json" ;;
  *) exit 1 ;;
esac
jq -r "$expr" "$file"
'''


def at(day, hour=9, minute=0):
    """Epoch seconds of a day in December 2026 (commit dates only)."""
    return int(datetime.datetime(2026, 12, day, hour, minute, tzinfo=datetime.timezone.utc).timestamp())


TOOLS = bool(shutil.which('jq'))
if os.environ.get('CI') and not TOOLS:
    raise RuntimeError('CI needs jq for the release script tests')


@unittest.skipUnless(TOOLS, 'needs jq')
class ReleaseScriptTest(unittest.TestCase):
    def setUp(self):
        self.tmp = pathlib.Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp)
        self.bin = self.tmp / 'bin'
        self.bin.mkdir()
        (self.bin / 'gh').write_text(FAKE_GH)
        (self.bin / 'gh').chmod(0o755)
        self.gh = self.tmp / 'gh'
        self.gh.mkdir()
        (self.gh / 'empty.json').write_text('{"workflow_runs": []}')
        self.origin = self.tmp / 'origin.git'
        self.git('init', '-q', '--bare', '-b', 'master', str(self.origin), cwd=self.tmp)
        self.repo = self.tmp / 'repo'
        self.git('init', '-q', '-b', 'master', str(self.repo), cwd=self.tmp)
        self.git('remote', 'add', 'origin', str(self.origin))
        self.write('pubspec.yaml', 'name: app\nversion: 0.1.0+1\ndependencies:\n  a: 1\n')
        self.write('lib/core/constants/app_constants.dart',
                   "class AppConstants {\n  static const String appVersion = '0.1.0';\n}\n")
        self.write('assets/version_history.json', '{"versions": []}\n')
        self.write('changelog/unreleased/README.md', 'fragments\n')
        self.base = self.commit('base', when=at(1))

    # -- helpers -----------------------------------------------------------
    def git(self, *args, cwd=None, env=None):
        return subprocess.run(['git', *args], cwd=cwd or self.repo, check=True,
                              capture_output=True, text=True,
                              env={**os.environ, **(env or {})}).stdout.strip()

    def write(self, path, text):
        file = self.repo / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(text)

    def commit(self, message, when, bot=False):
        name, email = (BOT_NAME, BOT_EMAIL) if bot else ('Dev', 'dev@example.org')
        stamp = f'@{when} +0000'
        env = {'GIT_AUTHOR_NAME': name, 'GIT_AUTHOR_EMAIL': email,
               'GIT_COMMITTER_NAME': name, 'GIT_COMMITTER_EMAIL': email,
               'GIT_AUTHOR_DATE': stamp, 'GIT_COMMITTER_DATE': stamp}
        self.git('add', '-A')
        self.git('commit', '-q', '--allow-empty', '-m', message, env=env)
        self.git('push', '-q', '-f', 'origin', 'HEAD:master')
        return self.git('rev-parse', 'HEAD')

    def add_fragment(self, when, name='feature'):
        self.write(f'changelog/unreleased/{name}.json',
                   '{"bump": "minor", "changes": ["x"]}\n')
        return self.commit(f'feat: {name}', when)

    def version_commit(self, when, version='0.2.0', extra=None):
        for f in (self.repo / 'changelog/unreleased').glob('*.json'):
            f.unlink()
        pubspec = (self.repo / 'pubspec.yaml').read_text()
        self.write('pubspec.yaml', pubspec.replace('version: 0.1.0+1', f'version: {version}+2')
                   + (extra or ''))
        self.write('lib/core/constants/app_constants.dart',
                   f"class AppConstants {{\n  static const String appVersion = '{version}';\n}}\n")
        self.write('assets/version_history.json', f'{{"versions": ["{version}"]}}\n')
        return self.commit(f'Version {version}', when, bot=True)

    def ci(self, sha, status='completed', conclusion='success', event='push'):
        """One CI run whose check jobs all have this status/conclusion."""
        self.ci_runs(sha, {'event': event, 'status': status,
                           'jobs': {'Analyze': (status, conclusion), 'Test': (status, conclusion)}})

    def ci_runs(self, sha, *runs):
        """CI runs for a commit, newest first: {'event', 'status', 'jobs':
        {name: (status, conclusion)}}."""
        listed = []
        base = getattr(self, 'next_run_id', 1000)
        self.next_run_id = base + len(runs)
        for i, run in enumerate(runs):
            run_id = base + len(runs) - i   # newest first = highest id
            listed.append({'id': run_id, 'status': run.get('status', 'completed'),
                           'event': run.get('event', 'push'),
                           'html_url': f'https://ci/{sha[:8]}/{run_id}',
                           'head_repository': {'full_name': run.get('repo', 'o/r')}})
            jobs = [{'name': name, 'status': st, 'conclusion': con}
                    for name, (st, con) in run['jobs'].items()]
            (self.gh / f'jobs_{run_id}.json').write_text(json.dumps(
                {'total_count': run.get('total_count', len(jobs)), 'jobs': jobs}))
        # The API lists runs in no guaranteed order; the script sorts by id.
        listed.reverse()
        (self.gh / f'ci_{sha}.json').write_text(json.dumps({'workflow_runs': listed}))

    def run_script(self, script, **env):
        out = self.tmp / 'out'
        out.write_text('')
        base = {'PATH': f'{self.bin}:{os.environ["PATH"]}', 'HOME': str(self.tmp),
                'GITHUB_REPOSITORY': 'o/r', 'GITHUB_OUTPUT': str(out),
                'GITHUB_STEP_SUMMARY': str(self.tmp / 'summary'), 'RUN_ID': '1',
                'FAKE_GH_DIR': str(self.gh)}
        result = subprocess.run(['bash', str(script)], cwd=self.repo, capture_output=True,
                                text=True, env={**base, **{k: str(v) for k, v in env.items()}})
        outputs = dict(line.split('=', 1) for line in out.read_text().splitlines())
        return result.returncode, outputs, result.stdout + result.stderr

    def merged(self, trigger=None, **env):
        """Plan after CI finished for a push to master (workflow_run)."""
        base = {'EVENT': 'workflow_run', 'TRIGGER_SHA': self.git('rev-parse', 'HEAD') if trigger is None else trigger,
                'TRIGGER_EVENT': 'push', 'TRIGGER_BRANCH': 'master',
                'TRIGGER_CONCLUSION': 'success', 'TRIGGER_REPO': 'o/r'}
        return self.run_script(PLAN, **{**base, **env})

    def by_hand(self, sha, **env):
        return self.run_script(PLAN, EVENT='workflow_dispatch', DISPATCH_SHA=sha, **env)

    def lib(self, code, **env):
        """Runs bash code with release_lib.sh sourced in the test repository."""
        out = self.tmp / 'out'
        out.write_text('')
        # Like the scripts and the workflow steps: pipefail on.
        result = subprocess.run(['bash', '-c', f'set -uo pipefail; source "{LIB}"; {code}'], cwd=self.repo,
                                capture_output=True, text=True,
                                env={**os.environ, 'GITHUB_OUTPUT': str(out),
                                     'GITHUB_STEP_SUMMARY': str(self.tmp / 'summary'),
                                     **{k: str(v) for k, v in env.items()}})
        outputs = dict(line.split('=', 1) for line in out.read_text().splitlines())
        return result.returncode, outputs, result.stdout + result.stderr

    def assertRelease(self, result, expected, text=None):
        code, outputs, log = result
        self.assertEqual(code, 0, log)
        self.assertEqual(outputs.get('release'), 'true' if expected else 'false', log)
        if text:
            self.assertIn(text, log)

    # -- after a merge (workflow_run) ----------------------------------------
    def test_merge_with_fragment_releases_that_commit(self):
        sha = self.add_fragment(at(15))
        code, outputs, log = self.merged()
        self.assertEqual((code, outputs), (0, {'release': 'true', 'sha': sha}), log)
        self.assertIn('1 Fragment(e)', log)

    def test_merge_without_fragment_does_not_release(self):
        self.write('lib/a.dart', 'x\n')
        self.commit('refactor: no app change', at(15))
        self.assertRelease(self.merged(), False, 'keine unveröffentlichten Changelog-Fragmente')

    def test_fragments_collected_before_are_released(self):
        # A [skip ci] merge has no CI run (no release); the next green merge
        # takes its fragment along.
        self.add_fragment(at(15, 10), 'skipped')
        sha = self.add_fragment(at(15, 11), 'next')
        code, outputs, log = self.merged()
        self.assertEqual((code, outputs.get('sha')), (0, sha), log)
        self.assertIn('2 Fragment(e)', log)

    def test_version_commit_never_releases_again(self):
        # Loop guard: the release pushes its version commit and starts CI for
        # it by hand. That CI never releases (workflow_dispatch), and even a
        # push run for the version commit finds no fragment left.
        self.add_fragment(at(15, 10))
        version = self.version_commit(at(15, 10, 20))
        self.assertRelease(self.merged(trigger=version, TRIGGER_EVENT='workflow_dispatch'), False,
                           'kein grüner Push')
        self.assertRelease(self.merged(trigger=version), False,
                           'keine unveröffentlichten Changelog-Fragmente')

    def test_only_green_pushes_to_master_of_this_repo_release(self):
        self.add_fragment(at(15))
        for env in ({'TRIGGER_EVENT': 'workflow_dispatch'}, {'TRIGGER_EVENT': 'pull_request'},
                    {'TRIGGER_CONCLUSION': 'failure'}, {'TRIGGER_CONCLUSION': 'cancelled'},
                    {'TRIGGER_CONCLUSION': ''}, {'TRIGGER_BRANCH': 'develop'},
                    {'TRIGGER_REPO': 'someone/fork'}, {'TRIGGER_REPO': ''}):
            with self.subTest(env=env):
                self.assertRelease(self.merged(**env), False, 'kein grüner Push')
        self.assertRelease(self.merged(), True)

    def test_paused(self):
        self.add_fragment(at(15))
        for value in ('off', 'OFF', 'Off'):
            self.assertRelease(self.merged(AUTO_RELEASES=value), False, 'AUTO_RELEASES=off')
        self.assertRelease(self.merged(AUTO_RELEASES='on'), True)
        self.assertRelease(self.merged(AUTO_RELEASES=''), True)

    def test_master_moved_on_takes_the_newest_state(self):
        # Two merges shortly after each other: the run of the older one plans
        # with master as it is now; the CI check then decides (see
        # test_gate_after_merge_*), never an older state.
        older = self.add_fragment(at(15, 10), 'a')
        newer = self.add_fragment(at(15, 10, 5), 'b')
        code, outputs, log = self.merged(trigger=older)
        self.assertEqual((code, outputs.get('sha')), (0, newer), log)
        self.assertIn('weitergezogen', log)

    def test_one_release_per_state(self):
        # The older run released both merges; the run of the newer merge
        # (waiting behind it) finds nothing left.
        older = self.add_fragment(at(15, 10), 'a')
        newer = self.add_fragment(at(15, 10, 5), 'b')
        self.assertRelease(self.merged(trigger=older), True)
        self.version_commit(at(15, 10, 20))
        self.assertRelease(self.merged(trigger=newer), False, 'keine unveröffentlichten')

    def test_trigger_no_longer_on_master(self):
        self.add_fragment(at(15))
        gone = self.git('commit-tree', '-m', 'gone', 'HEAD^{tree}',
                        env={'GIT_AUTHOR_NAME': 'Dev', 'GIT_AUTHOR_EMAIL': 'dev@example.org',
                             'GIT_COMMITTER_NAME': 'Dev', 'GIT_COMMITTER_EMAIL': 'dev@example.org'})
        self.assertRelease(self.merged(trigger=gone), False, 'nicht (mehr) Teil von master')
        self.assertRelease(self.merged(trigger='not-a-sha'), False, 'nicht (mehr) Teil von master')
        self.assertRelease(self.merged(trigger=''), False, 'nicht (mehr) Teil von master')

    def test_fragment_name_with_umlaut(self):
        self.write('changelog/unreleased/größe-über.json', '{"changes": ["x"]}\n')
        self.commit('feat: umlaut', at(15))
        self.assertRelease(self.merged(), True, '1 Fragment(e)')

    # -- releases by hand --------------------------------------------------
    def test_by_hand_takes_the_dispatched_commit(self):
        sha = self.add_fragment(at(15))
        code, outputs, log = self.by_hand(sha)
        self.assertEqual((code, outputs), (0, {'release': 'true', 'sha': sha}), log)

    def test_by_hand_without_fragment_redeploys(self):
        # By hand the version job keeps the version and deploys.
        code, outputs, log = self.by_hand(self.base)
        self.assertEqual((code, outputs), (0, {'release': 'true', 'sha': self.base}), log)

    def _release_before(self, extra_commit=False):
        """A release by hand waited behind a release after a merge, which
        pushed its version commit meanwhile."""
        dispatched = self.add_fragment(at(15, 11))
        clone = self.tmp / 'clone'
        self.git('clone', '-q', str(self.origin), str(clone), cwd=self.tmp)
        new = self.version_commit(at(15, 12, 10))
        if extra_commit:
            new = self.commit('feat: unapproved', at(15, 12, 20))
        self.repo, clone = clone, self.repo
        return dispatched, new

    def test_by_hand_after_release_has_nothing_left(self):
        dispatched, _ = self._release_before()
        self.assertRelease(self.by_hand(dispatched), False, 'schon alles veröffentlicht')

    def test_skip_version_after_release_takes_new_master(self):
        dispatched, new = self._release_before()
        code, outputs, log = self.by_hand(dispatched, SKIP_VERSION='true')
        self.assertEqual((code, outputs), (0, {'release': 'true', 'sha': new}), log)

    def test_by_hand_stops_when_other_commits_came_in(self):
        dispatched, _ = self._release_before(extra_commit=True)
        code, _, log = self.by_hand(dispatched)
        self.assertEqual(code, 1, log)
        self.assertIn('neue Commits', log)

    def test_dry_run_by_hand_does_not_look_at_master(self):
        dispatched, _ = self._release_before(extra_commit=True)
        code, outputs, log = self.by_hand(dispatched, DRY_RUN='true')
        self.assertEqual((code, outputs), (0, {'release': 'true', 'sha': dispatched}), log)

    # -- version job: master moved on (release_lib.sh, master_moved) ---------
    def _moved(self, *commits):
        """Checked commit with a fragment; then master gets the given commits
        ('code', 'docs' or 'version') in a second clone."""
        gated = self.add_fragment(at(15, 10))
        clone = self.tmp / 'clone'
        self.git('clone', '-q', str(self.origin), str(clone), cwd=self.tmp)
        self.repo, checked = clone, self.repo
        for i, kind in enumerate(commits):
            if kind in ('code', 'skip'):
                self.write(f'lib/c{i}.dart', 'x\n')
            elif kind == 'docs':
                self.write(f'docs/d{i}.md', 'x\n')
            if kind == 'version':
                self.version_commit(at(15, 11, i))
            else:
                self.commit(f'{kind} {i}' + (' [skip ci]' if kind == 'skip' else ''), at(15, 11, i))
        self.repo = checked
        return gated

    def test_moved_on_newer_merge_ends_without_release(self):
        for commits in (('code',), ('docs', 'code'), ('version',), ('skip', 'code'), ('code', 'docs')):
            with self.subTest(commits=commits):
                self.setUp()
                gated = self._moved(*commits)
                code, outputs, log = self.lib(f'master_moved {gated}', EVENT='workflow_run')
                self.assertEqual((code, outputs), (0, {'deploy': 'false'}), log)
                self.assertIn('weitergezogen', log)
                # By hand it stops.
                self.assertEqual(self.lib(f'master_moved {gated}', EVENT='workflow_dispatch')[0], 1)

    def test_moved_on_skip_ci_merge_stops(self):
        # The newest merge carries [skip ci]: no CI, so nothing would start a
        # release; the run must not end green as if a newer one took over.
        for commits in (('skip',), ('code', 'skip'), ('skip', 'docs')):
            with self.subTest(commits=commits):
                self.setUp()
                gated = self._moved(*commits)
                code, outputs, log = self.lib(f'master_moved {gated}', EVENT='workflow_run')
                self.assertEqual((code, outputs.get('deploy')), (1, None), log)
                self.assertIn('[skip ci]', log)
                self.assertIn('gh workflow run CI', log)

    def test_moved_on_follows_first_parent(self):
        # A merge commit on master decides with its whole merge, not with
        # the commits of the merged branch (here: docs-only on the branch
        # tip, code below it).
        gated = self.add_fragment(at(15, 10))
        clone = self.tmp / 'clone'
        self.git('clone', '-q', str(self.origin), str(clone), cwd=self.tmp)
        self.repo, checked = clone, self.repo
        self.git('checkout', '-q', '-b', 'feature')
        self.write('lib/f.dart', 'x\n')
        self.commit('feat: code', at(15, 11))
        self.write('docs/f.md', 'x\n')
        self.commit('docs: f', at(15, 11, 1))
        self.git('checkout', '-q', 'master')
        env = {'GIT_AUTHOR_NAME': 'Dev', 'GIT_AUTHOR_EMAIL': 'dev@example.org',
               'GIT_COMMITTER_NAME': 'Dev', 'GIT_COMMITTER_EMAIL': 'dev@example.org'}
        self.git('merge', '-q', '--no-ff', '-m', 'Merge feature [skip ci]', 'feature', env=env)
        self.git('push', '-q', 'origin', 'HEAD:master')
        self.repo = checked
        code, _, log = self.lib(f'master_moved {gated}', EVENT='workflow_run')
        self.assertEqual(code, 1, log)
        self.assertIn('[skip ci]', log)

    # -- version commit check (release_lib.sh, is_version_commit) ----------
    def tampered_version(self, path, append):
        """Bot version commit that appends text to one of the version files."""
        self.add_fragment(at(1, 10))
        self.version_commit(at(1, 11))
        file = self.repo / path
        file.write_text(file.read_text() + append)
        self.git('add', '-A')
        env = {'GIT_AUTHOR_NAME': BOT_NAME, 'GIT_AUTHOR_EMAIL': BOT_EMAIL,
               'GIT_COMMITTER_NAME': BOT_NAME, 'GIT_COMMITTER_EMAIL': BOT_EMAIL}
        self.git('commit', '-q', '--amend', '--no-edit', env=env)
        return self.git('rev-parse', 'HEAD')

    def assertVersionCommit(self, sha, expected):
        code, _, log = self.lib(f'is_version_commit {sha}')
        self.assertEqual(code, 0 if expected else 1, log)

    def test_version_commit_accepted_under_pipefail(self):
        self.add_fragment(at(1, 10))
        self.assertVersionCommit(self.version_commit(at(1, 11)), True)

    def test_version_commit_with_large_diff_is_rejected(self):
        # Large diffs must not slip through (pipefail + an early-exiting
        # reader once turned SIGPIPE into "only version lines").
        big = ''.join(f'  dep{i}: {i}\n' for i in range(40000))
        self.assertVersionCommit(self.tampered_version('pubspec.yaml', big), False)

    def test_version_commit_with_header_like_lines_is_rejected(self):
        # Added "++ x" shows as "+++ x", removed "-- x" as "--- x": they are
        # changes, not file headers.
        for append in ('++ evil();\n', '+++ b/pubspec.yaml\n', '-- x\n'):
            with self.subTest(append=append):
                self.setUp()
                self.assertVersionCommit(
                    self.tampered_version('lib/core/constants/app_constants.dart', append), False)
        self.setUp()
        self.add_fragment(at(1, 10))
        self.write('lib/core/constants/app_constants.dart',
                   "class AppConstants {\n  static const String appVersion = '0.1.0';\n-- y\n}\n")
        self.commit('chore: line', at(1, 10, 30))
        self.write('lib/core/constants/app_constants.dart',
                   "class AppConstants {\n  static const String appVersion = '0.1.0';\n}\n")
        self.git('add', '-A')
        self.assertVersionCommit(self.version_commit(at(1, 11)), False)

    def test_version_commit_needs_both_version_lines(self):
        self.add_fragment(at(1, 10))
        for f in (self.repo / 'changelog/unreleased').glob('*.json'):
            f.unlink()
        self.write('assets/version_history.json', '{"versions": ["0.2.0"]}\n')
        self.assertVersionCommit(self.commit('Version 0.2.0', at(1, 11), bot=True), False)

    def test_rename_into_docs_is_no_docs_only_commit(self):
        self.write('lib/x.dart', 'void main() {}\n' * 20)
        self.commit('feat: x', at(1, 10))
        (self.repo / 'docs').mkdir()
        self.git('mv', 'lib/x.dart', 'docs/x.md')
        sha = self.commit('docs: move', at(1, 11))
        self.assertEqual(self.lib(f'is_docs_only_commit {sha}')[0], 1)
        self.write('docs/y.md', 'x\n')
        self.assertEqual(self.lib(f'is_docs_only_commit {self.commit("docs", at(1, 12))}')[0], 0)

    def test_moved_on_docs_only_stops(self):
        # Docs-only commits get no CI, so nothing would release them: red,
        # "Re-run all jobs" plans with the new master.
        gated = self._moved('docs', 'docs')
        code, outputs, log = self.lib(f'master_moved {gated}', EVENT='workflow_run')
        self.assertEqual((code, outputs.get('deploy')), (1, None), log)
        self.assertIn('Re-run all jobs', log)

    def test_moved_on_push_rejected_without_move_stops(self):
        gated = self.add_fragment(at(15, 10))
        code, outputs, log = self.lib(f'master_moved {gated}', EVENT='workflow_run')
        self.assertEqual((code, outputs.get('deploy')), (1, None), log)
        self.assertIn('nicht auf master', log)

    def test_moved_on_force_push_stops(self):
        gated = self.add_fragment(at(15, 10))
        self.git('reset', '-q', '--hard', self.base)
        self.write('lib/other.dart', 'x\n')
        self.commit('other history', at(15, 11))
        code, _, log = self.lib(f'master_moved {gated}', EVENT='workflow_run')
        self.assertEqual(code, 1, log)

    # -- workflow ----------------------------------------------------------
    def test_workflow_releases_only_after_green_push_ci(self):
        text = WORKFLOW.read_text()
        self.assertNotIn('schedule:', text)
        self.assertNotIn('SCHEDULED_RELEASES', text)
        self.assertIn('workflow_run:\n    workflows: [CI]\n    types: [completed]\n    branches: [master]',
                      text)
        plan = text[text.index('  plan:'):text.index('  ci-gate:')]
        for guard in ("github.event.workflow_run.conclusion == 'success'",
                      "github.event.workflow_run.event == 'push'",
                      "github.event.workflow_run.head_branch == 'master'",
                      'github.event.workflow_run.head_repository.full_name == github.repository',
                      'AUTO_RELEASES: ${{ vars.AUTO_RELEASES }}'):
            self.assertIn(guard, plan)
        # workflow_run events that cannot release must never take the place
        # of a waiting release in the concurrency group.
        group = text[text.index('concurrency:'):text.index('jobs:')]
        self.assertIn("github.event.workflow_run.event == 'push'", group)
        self.assertIn("&& 'release' || github.run_id", group)
        # The version commit is pushed without force.
        self.assertIn('git push origin HEAD:master', text)
        self.assertNotIn('--force', text)

    def test_workflow_manual_releases_have_their_own_queue(self):
        # A release by hand (also skip_version) must never replace a waiting
        # release after a merge in its concurrency group.
        text = WORKFLOW.read_text()
        group = text[text.index('concurrency:'):text.index('jobs:')]
        self.assertEqual(group.count("'release'"), 1)
        self.assertIn("(inputs.dry_run && 'master-dry-run' || 'manual')", group)

    def test_workflow_ci_for_version_commit_only_while_it_is_master(self):
        text = WORKFLOW.read_text()
        step = text[text.index('- name: Start CI for the version commit'):text.index('  build-and-deploy:')]
        self.assertIn('VERSION_SHA: ${{ steps.release.outputs.sha }}', step)
        self.assertIn('if [ "$head" != "$VERSION_SHA" ]', step)

    def test_workflow_plan_needs_no_actions_permission(self):
        text = WORKFLOW.read_text()
        plan = text[text.index('  plan:'):text.index('  ci-gate:')]
        self.assertNotIn('actions:', plan)

    def test_dashboard_never_changes_ci_result(self):
        # Publishing the test dashboard lives in a workflow of its own: it
        # cannot make CI (which the release waits for) cancelled or red.
        ci = CI_WORKFLOW.read_text()
        self.assertNotIn('pages: write', ci)
        self.assertNotIn('Publish Test Dashboard', ci)
        dashboard = DASHBOARD_WORKFLOW.read_text()
        self.assertIn('workflow_run:\n    workflows: [CI]\n    types: [completed]\n    branches: [master]',
                      dashboard)
        self.assertIn("github.event.workflow_run.event == 'push'", dashboard)
        self.assertIn('run-id: ${{ github.event.workflow_run.id }}', dashboard)

    # -- CI check ----------------------------------------------------------
    def gate(self, sha, event='workflow_dispatch'):
        return self.run_script(GATE, SHA=sha, EVENT=event)

    def assertNoReleaseAfterMerge(self, sha, text):
        code, outputs, log = self.gate(sha, event='workflow_run')
        self.assertEqual((code, outputs.get('ok')), (0, 'false'), log)
        self.assertIn(text, log)

    def test_gate_after_merge_newer_ci_running_ends_green(self):
        # The run of an older merge plans with the newer master; while the
        # newer CI runs, it ends without release (the newer run takes over).
        older = self.add_fragment(at(15, 10), 'a')
        self.ci(older)
        newer = self.add_fragment(at(15, 10, 5), 'b')
        self.ci(newer, status='in_progress', conclusion=None)
        self.assertNoReleaseAfterMerge(newer, 'läuft noch')
        # Once the newer CI is green, the older run (if it is still waiting)
        # may release the newer state.
        self.ci(newer)
        self.assertEqual(self.gate(newer, event='workflow_run')[1].get('ok'), 'true')

    def test_gate_after_merge_red_or_missing_ci_ends_green(self):
        older = self.add_fragment(at(15, 10), 'a')
        self.ci(older)
        newer = self.add_fragment(at(15, 10, 5), 'b')
        self.ci(newer, conclusion='failure')
        self.assertNoReleaseAfterMerge(newer, 'nicht grün')
        self.write('lib/a.dart', 'x\n')
        skipped = self.commit('feat: x [skip ci]', at(15, 11))
        self.assertNoReleaseAfterMerge(skipped, 'keinen CI-Lauf')

    def test_gate_after_merge_hand_started_ci_is_no_handover(self):
        # Newest run is a CI started by hand and still running: it never
        # starts a release when it ends, so the push runs decide.
        sha = self.add_fragment(at(15, 10))
        running = {'event': 'workflow_dispatch', 'status': 'in_progress',
                   'jobs': {'Analyze': ('in_progress', None)}}
        green = {'event': 'push', 'jobs': {'Analyze': ('completed', 'success'),
                                           'Test': ('completed', 'success')}}
        red = {'event': 'push', 'jobs': {'Analyze': ('completed', 'failure')}}
        push_running = {'event': 'push', 'status': 'in_progress',
                        'jobs': {'Analyze': ('in_progress', None)}}
        # Push CI green: release.
        self.ci_runs(sha, running, green)
        code, outputs, log = self.gate(sha, event='workflow_run')
        self.assertEqual((code, outputs.get('ok')), (0, 'true'), log)
        self.assertIn('von Hand gestartete CI', log)
        # Push CI still running: that one hands over.
        self.ci_runs(sha, running, push_running)
        self.assertNoReleaseAfterMerge(sha, 'läuft noch')
        # Push CI red: no release (with warning).
        self.ci_runs(sha, running, red)
        self.assertNoReleaseAfterMerge(sha, 'nicht grün')
        # No push CI at all: nothing would hand over, stop red.
        self.ci_runs(sha, running)
        code, outputs, log = self.gate(sha, event='workflow_run')
        self.assertEqual((code, outputs.get('ok')), (1, 'false'), log)
        self.assertIn('nur eine von Hand gestartete CI', log)
        # By hand the newest run still decides: running stops.
        self.ci_runs(sha, running, green)
        self.assertEqual(self.gate(sha)[0], 1)

    def test_gate_after_merge_warns_when_fragments_stay(self):
        sha = self.add_fragment(at(15, 10))
        self.ci(sha, conclusion='failure')
        log = self.gate(sha, event='workflow_run')[2]
        self.assertIn('::warning title=Kein Release::', log)
        self.assertIn('nächsten grünen Merge', log)
        # A running push CI hands over: no warning.
        self.ci(sha, status='in_progress', conclusion=None)
        self.assertNotIn('::warning', self.gate(sha, event='workflow_run')[2])

    def test_gate_after_merge_docs_only_on_top_releases(self):
        sha = self.add_fragment(at(15, 10))
        self.ci(sha)
        self.write('docs/a.md', 'x\n')
        docs = self.commit('docs', at(15, 11))
        self.assertEqual(self.gate(docs, event='workflow_run')[1].get('ok'), 'true')

    def test_gate_after_merge_api_error_stops(self):
        sha = self.add_fragment(at(15, 10))
        self.ci(sha)
        (self.gh / 'fail').touch()
        code, outputs, log = self.gate(sha, event='workflow_run')
        self.assertEqual((code, outputs.get('ok')), (1, 'false'), log)
        self.assertIn('nicht abrufbar', log)

    def test_gate_green(self):
        sha = self.add_fragment(at(1, 10))
        self.ci(sha)
        code, outputs, log = self.gate(sha)
        self.assertEqual((code, outputs.get('ok')), (0, 'true'), log)

    def test_gate_red_shows_url(self):
        sha = self.add_fragment(at(1, 10))
        self.ci(sha, conclusion='failure')
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn(f'https://ci/{sha[:8]}', log)

    def test_gate_running(self):
        sha = self.add_fragment(at(1, 10))
        self.ci(sha, status='in_progress', conclusion=None)
        self.assertEqual(self.gate(sha)[0], 1)
        code, outputs, log = self.gate(sha, event='workflow_run')
        self.assertEqual((code, outputs.get('ok')), (0, 'false'), log)

    def test_gate_version_commit_counts_with_parent(self):
        parent = self.add_fragment(at(1, 10))
        self.ci(parent)
        version = self.version_commit(at(1, 11))
        code, outputs, log = self.gate(version)
        self.assertEqual((code, outputs.get('ok')), (0, 'true'), log)
        self.ci(version, status='in_progress', conclusion=None, event='workflow_dispatch')
        self.assertEqual(self.gate(version)[1].get('ok'), 'true')
        self.ci(version, conclusion='failure', event='workflow_dispatch')
        self.assertEqual(self.gate(version)[0], 1)

    def test_gate_fake_version_commit_needs_its_own_ci(self):
        parent = self.add_fragment(at(1, 10))
        self.ci(parent)
        # Bot commit that also changes a dependency is no version commit.
        version = self.version_commit(at(1, 11), extra='  b: 2\n')
        code, _, log = self.gate(version)
        self.assertEqual(code, 1, log)
        self.assertIn('keinen CI-Lauf', log)

    def test_gate_version_commit_must_match_exactly(self):
        # A bot-looking "Version" commit that adds code to the appVersion
        # line, or adds/changes a fragment, needs its own CI.
        parent = self.add_fragment(at(1, 10))
        self.ci(parent)
        for tamper in ('code', 'fragment'):
            with self.subTest(tamper=tamper):
                self.git('reset', '-q', '--hard', parent)
                self.version_commit(at(1, 11))
                if tamper == 'code':
                    self.write('lib/core/constants/app_constants.dart',
                               "class AppConstants {\n  static const String appVersion = '0.2.0'; evil();\n}\n")
                else:
                    self.write('changelog/unreleased/new.json', '{"changes": ["x"]}\n')
                self.git('add', '-A')
                env = {'GIT_AUTHOR_NAME': BOT_NAME, 'GIT_AUTHOR_EMAIL': BOT_EMAIL,
                       'GIT_COMMITTER_NAME': BOT_NAME, 'GIT_COMMITTER_EMAIL': BOT_EMAIL}
                self.git('commit', '-q', '--amend', '--no-edit', env=env)
                code, _, log = self.gate(self.git('rev-parse', 'HEAD'))
                self.assertEqual(code, 1, log)
                self.assertIn('keinen CI-Lauf', log)

    def test_workflow_paused_releases_do_not_replace_waiting_ones(self):
        group = WORKFLOW.read_text()
        group = group[group.index('concurrency:'):group.index('jobs:')]
        self.assertIn("vars.AUTO_RELEASES != 'off'", group)

    def test_gate_docs_only_and_skip_ci(self):
        code_commit = self.add_fragment(at(1, 10))
        self.ci(code_commit)
        self.write('docs/a.md', 'x\n')
        docs = self.commit('docs', at(1, 11))
        self.assertEqual(self.gate(docs)[1].get('ok'), 'true')
        self.write('lib/a.dart', 'x\n')
        skipped = self.commit('feat: x [skip ci]', at(1, 12))
        self.assertEqual(self.gate(skipped)[0], 1)

    def test_gate_pull_request_runs_do_not_count(self):
        sha = self.add_fragment(at(1, 10))
        self.ci(sha, event='pull_request')
        self.assertEqual(self.gate(sha)[0], 1)

    def test_gate_red_check_job_stays_red(self):
        sha = self.add_fragment(at(1, 10))
        self.ci_runs(sha, {'jobs': {'Analyze': ('completed', 'success'),
                                    'Build web (ohne Veröffentlichung)': ('completed', 'failure')}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('Build web (ohne Veröffentlichung): failure', log)

    def test_gate_skipped_and_cancelled_jobs(self):
        sha = self.add_fragment(at(1, 10))
        self.ci_runs(sha, {'jobs': {'Analyze': ('completed', 'success'),
                                    'Build web (ohne Veröffentlichung)': ('completed', 'skipped')}})
        self.assertEqual(self.gate(sha)[1].get('ok'), 'true')
        self.ci_runs(sha, {'jobs': {'Analyze': ('completed', 'cancelled')}})
        self.assertEqual(self.gate(sha)[0], 1)

    def test_gate_newest_run_decides(self):
        sha = self.add_fragment(at(1, 10))
        green = {'Analyze': ('completed', 'success'), 'Test': ('completed', 'success')}
        red = {'Analyze': ('completed', 'success'), 'Test': ('completed', 'failure')}
        running = {'Analyze': ('in_progress', None), 'Test': ('queued', None)}
        # Re-run green after a red one: green.
        self.ci_runs(sha, {'jobs': green}, {'jobs': red})
        self.assertEqual(self.gate(sha)[1].get('ok'), 'true')
        # Newest red, an older one green: red.
        self.ci_runs(sha, {'jobs': red}, {'jobs': green})
        self.assertEqual(self.gate(sha)[0], 1)
        # Newest still running: running, whatever older runs say.
        for older in (green, red):
            self.ci_runs(sha, {'status': 'in_progress', 'jobs': running}, {'jobs': older})
            self.assertEqual(self.gate(sha)[0], 1)
            self.assertEqual(self.gate(sha, event='workflow_run')[:2], (0, {'ok': 'false'}))
        # Finished run without any successful job: red.
        self.ci_runs(sha, {'jobs': {'Build web (ohne Veröffentlichung)': ('completed', 'skipped')}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('kein Prüf-Job erfolgreich', log)

    def test_gate_run_still_running_with_green_check_jobs(self):
        # Check jobs done, but the run is not finished (jobs that need others
        # may not be listed yet): not green.
        sha = self.add_fragment(at(1, 10))
        self.ci_runs(sha, {'status': 'in_progress',
                           'jobs': {'Analyze': ('completed', 'success'),
                                    'Test': ('in_progress', None)}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('läuft noch', log)

    def test_gate_all_check_jobs_skipped_is_not_green(self):
        sha = self.add_fragment(at(1, 10))
        self.ci_runs(sha, {'jobs': {'Analyze': ('completed', 'skipped'),
                                    'Test': ('completed', 'skipped')}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('kein Prüf-Job erfolgreich', log)

    def test_gate_incomplete_job_list(self):
        sha = self.add_fragment(at(1, 10))
        self.ci_runs(sha, {'total_count': 120, 'jobs': {'Analyze': ('completed', 'success')}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('nicht abrufbar', log)

    def test_gate_fork_runs_do_not_count(self):
        sha = self.add_fragment(at(1, 10))
        self.ci_runs(sha, {'repo': 'someone/fork', 'jobs': {'Analyze': ('completed', 'success')}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('keinen CI-Lauf', log)

    def test_gate_jobs_api_error(self):
        sha = self.add_fragment(at(1, 10))
        self.ci(sha)
        for f in self.gh.glob('jobs_*.json'):
            f.unlink()
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('nicht abrufbar', log)

    def test_gate_api_error(self):
        sha = self.add_fragment(at(1, 10))
        self.ci(sha)
        (self.gh / 'fail').touch()
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('nicht abrufbar', log)


if __name__ == '__main__':
    unittest.main()
