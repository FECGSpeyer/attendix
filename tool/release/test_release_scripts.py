"""Tests for the release scripts of the deploy workflow.

tool/release/plan_release.sh (fixed release slots, releases by hand) and
tool/release/ci_gate.sh (CI check) run against a temporary git repository, a
fake `gh` that answers from JSON files through the real `jq`, and simulated
Berlin times (BERLIN_NOW). Needs bash, git, jq and GNU date (on macOS:
`brew install coreutils`, then gdate is used).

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
import zoneinfo

ROOT = pathlib.Path(__file__).resolve().parents[2]
PLAN = ROOT / 'tool/release/plan_release.sh'
GATE = ROOT / 'tool/release/ci_gate.sh'
BERLIN = zoneinfo.ZoneInfo('Europe/Berlin')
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
  */deploy-cloudflare.yml/runs*)
    n=$(cat "$FAKE_GH_DIR/calls" 2>/dev/null || echo 0); n=$((n + 1))
    echo "$n" > "$FAKE_GH_DIR/calls"
    file="$FAKE_GH_DIR/deploy_runs.$n.json"
    [ -f "$file" ] || file="$FAKE_GH_DIR/deploy_runs.json"
    [ -f "$file" ] || file="$FAKE_GH_DIR/empty.json" ;;
  *) exit 1 ;;
esac
jq -r "$expr" "$file"
'''


def berlin(*args):
    return int(datetime.datetime(*args, tzinfo=BERLIN).timestamp())


def gnu_date():
    """A date that understands what the scripts use (GNU or uutils)."""
    probes = [(['-d', '2026-03-29 12:00', '+%s'], str(berlin(2026, 3, 29, 12))),
              (['-d', '@1774778400', '+%F %H:%M'], '2026-03-29 12:00')]
    for name in ('date', 'gdate'):
        path = shutil.which(name)
        if path and all(
                subprocess.run([path, *args], capture_output=True, text=True,
                               env={**os.environ, 'TZ': 'Europe/Berlin'}).stdout.strip() == want
                for args, want in probes):
            return path
    return None


TOOLS = bool(gnu_date() and shutil.which('jq'))
if os.environ.get('CI') and not TOOLS:
    raise RuntimeError('CI needs a GNU-compatible date and jq for the release script tests')


@unittest.skipUnless(TOOLS, 'needs GNU date and jq')
class ReleaseScriptTest(unittest.TestCase):
    def setUp(self):
        self.tmp = pathlib.Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp)
        self.bin = self.tmp / 'bin'
        self.bin.mkdir()
        (self.bin / 'date').symlink_to(gnu_date())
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
        self.base = self.commit('base', when=berlin(2026, 1, 1, 9))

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

    def runs(self, *runs, call=None):
        name = f'deploy_runs.{call}.json' if call else 'deploy_runs.json'
        data = {'workflow_runs': [{'id': 100 + i, 'status': 'completed', 'conclusion': 'success',
                                   'display_title': 'Release von Hand', 'event': 'workflow_dispatch',
                                   'head_sha': '', 'created_at': '2000-01-01T00:00:00Z', **r}
                                  for i, r in enumerate(runs)]}
        (self.gh / name).write_text(json.dumps(data))

    def ci(self, sha, status='completed', conclusion='success', event='push'):
        """One CI run whose check jobs all have this status/conclusion."""
        self.ci_runs(sha, {'event': event, 'status': status,
                           'jobs': {'Analyze': (status, conclusion), 'Test': (status, conclusion),
                                    'Publish Test Dashboard': (status, conclusion)}})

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
                'FAKE_GH_DIR': str(self.gh), 'WAIT_SECONDS': '0', 'WAIT_TRIES': '3'}
        result = subprocess.run(['bash', str(script)], cwd=self.repo, capture_output=True,
                                text=True, env={**base, **{k: str(v) for k, v in env.items()}})
        outputs = dict(line.split('=', 1) for line in out.read_text().splitlines())
        return result.returncode, outputs, result.stdout + result.stderr

    def scheduled(self, now, **env):
        return self.run_script(PLAN, EVENT='schedule', BERLIN_NOW=now, **env)

    def assertRelease(self, result, expected, text=None):
        code, outputs, log = result
        self.assertEqual(code, 0, log)
        self.assertEqual(outputs.get('release'), 'true' if expected else 'false', log)
        if text:
            self.assertIn(text, log)

    # -- scheduled runs: slots -----------------------------------------------
    def test_on_time_winter_and_summer(self):
        self.add_fragment(berlin(2026, 1, 1, 10))
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7)), True, 'Slot 15.12.2026 12:00')
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 17, 7)), True, 'Slot 15.12.2026 17:00')
        self.assertRelease(self.scheduled(berlin(2026, 7, 15, 12, 7)), True, 'Slot 15.07.2026 12:00')
        self.assertRelease(self.scheduled(berlin(2026, 7, 15, 17, 37)), True, 'Slot 15.07.2026 17:00')

    def test_late_runs_catch_the_slot_up_for_five_hours(self):
        self.add_fragment(berlin(2026, 1, 1, 10))
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 13, 7)), True, '12:00')   # 1 h late
        self.assertRelease(self.scheduled(berlin(2026, 7, 15, 16, 59)), True, '12:00')   # 5 h late
        self.assertRelease(self.scheduled(berlin(2026, 7, 15, 21, 59)), True, '17:00')
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 23, 7)), False, 'kein Slot fällig')  # 6 h
        self.assertRelease(self.scheduled(berlin(2026, 12, 16, 11, 59)), False, 'kein Slot fällig')

    def test_daylight_saving_days(self):
        self.add_fragment(berlin(2026, 1, 1, 10))
        self.assertRelease(self.scheduled(berlin(2026, 3, 29, 12, 7)), True, 'Slot 29.03.2026 12:00')
        self.assertRelease(self.scheduled(berlin(2026, 10, 25, 12, 7)), True, 'Slot 25.10.2026 12:00')
        self.assertRelease(self.scheduled(berlin(2026, 10, 25, 17, 7)), True, 'Slot 25.10.2026 17:00')
        self.assertRelease(self.scheduled(berlin(2026, 3, 30, 0, 30)), False, 'kein Slot fällig')

    def test_one_release_per_slot(self):
        self.add_fragment(berlin(2026, 12, 15, 10))
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7)), True)
        # The first run released at 12:20; a second run in the same slot does not.
        self.version_commit(berlin(2026, 12, 15, 12, 20))
        self.add_fragment(berlin(2026, 12, 15, 12, 30), 'later')
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 37)), False, 'schon veröffentlicht')
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 16, 37)), False, 'schon veröffentlicht')
        # The next slot takes the new fragment.
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 17, 7)), True)

    def test_release_before_the_slot_does_not_count(self):
        self.version_commit(berlin(2026, 12, 15, 11, 50))
        self.add_fragment(berlin(2026, 12, 15, 11, 55))
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7)), True)

    def test_human_commit_named_version_does_not_count(self):
        self.add_fragment(berlin(2026, 12, 15, 10))
        self.commit('Version 9.9.9', berlin(2026, 12, 15, 12, 1))
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7)), True)

    def test_merge_shortly_before_the_slot_is_caught_up(self):
        # Fragment merged at 11:58; at 12:07 its CI is still running (the CI
        # check ends green without release, see the gate tests); at 12:37
        # the plan still releases the slot.
        self.add_fragment(berlin(2026, 12, 15, 11, 58))
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 37)), True)

    def test_no_fragment_no_release(self):
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7)), False,
                           'kein unveröffentlichtes Changelog-Fragment')

    def test_merge_after_an_empty_slot_waits_for_the_next_slot(self):
        # 12:00 nothing waiting; a PR with a fragment is merged at 13:00.
        self.add_fragment(berlin(2026, 12, 15, 13))
        for minute in (7, 37):
            self.assertRelease(self.scheduled(berlin(2026, 12, 15, 13, minute)), False,
                               'kein unveröffentlichtes Changelog-Fragment')
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 16, 37)), False)
        # The 17:00 slot takes it, also when caught up late.
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 17, 7)), True)
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 19, 40)), True)

    def test_fragment_released_before_the_slot_does_not_count(self):
        # Fragment merged 10:00, released by hand 11:30; at 12:00 nothing waits.
        self.add_fragment(berlin(2026, 12, 15, 10))
        self.version_commit(berlin(2026, 12, 15, 11, 30))
        self.add_fragment(berlin(2026, 12, 15, 12, 30), 'later')
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 37)), False,
                           'kein unveröffentlichtes Changelog-Fragment')

    def test_fragment_name_with_umlaut(self):
        self.write('changelog/unreleased/größe-über.json', '{"changes": ["x"]}\n')
        self.commit('feat: umlaut', berlin(2026, 1, 1, 10))
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7)), True, '1 Fragment(e)')

    def test_slot_boundary_second(self):
        self.add_fragment(berlin(2026, 1, 1, 10))
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12)), True)            # 12:00:00
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 16, 59, 59)), True)
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 11, 59, 59)), False)

    def test_paused(self):
        self.add_fragment(berlin(2026, 1, 1, 10))
        for value in ('off', 'OFF', 'Off'):
            self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7), SCHEDULED_RELEASES=value),
                               False, 'pausiert')
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7), SCHEDULED_RELEASES='on'), True)

    # -- scheduled runs: other runs ----------------------------------------
    def test_release_by_hand_running(self):
        self.add_fragment(berlin(2026, 1, 1, 10))
        self.runs({'status': 'in_progress'})
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7)), False, 'nimmt die Fragmente mit')

    def test_skip_version_running(self):
        self.add_fragment(berlin(2026, 1, 1, 10))
        self.runs({'status': 'queued', 'display_title': 'Release von Hand (skip_version)'})
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7)), False, '(skip_version)')

    def test_dry_run_does_not_block(self):
        self.add_fragment(berlin(2026, 1, 1, 10))
        self.runs({'status': 'in_progress', 'display_title': 'Release von Hand (dry_run)'},
                  {'status': 'in_progress', 'event': 'pull_request', 'display_title': 'Vorschau'})
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7)), True)

    def test_api_error_blocks_scheduled_release(self):
        self.add_fragment(berlin(2026, 1, 1, 10))
        (self.gh / 'fail').touch()
        self.assertRelease(self.scheduled(berlin(2026, 12, 15, 12, 7)), False, 'nicht abrufbar')

    def test_red_ci_reported_once_per_slot_and_commit(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        slot = berlin(2026, 12, 15, 12)
        self.ci(sha, conclusion='failure')
        # First scheduled run of the slot: red.
        self.assertEqual(self.gate(sha, event='schedule', slot=slot)[0], 1)
        # It failed; later runs of the slot stay green without release.
        self.runs({'event': 'schedule', 'conclusion': 'failure', 'head_sha': sha,
                   'created_at': '2026-12-15T11:07:00Z'})
        code, outputs, log = self.gate(sha, event='schedule', slot=slot)
        self.assertEqual((code, outputs.get('ok')), (0, 'false'), log)
        self.assertIn('schon gemeldet', log)
        # Next slot: reported again.
        self.assertEqual(self.gate(sha, event='schedule', slot=berlin(2026, 12, 15, 17))[0], 1)
        # CI started again by hand: a newer running run is not overruled by
        # the old red one, and once green the slot is released.
        self.ci_runs(sha, {'status': 'in_progress', 'event': 'workflow_dispatch',
                           'jobs': {'Analyze': ('in_progress', None)}},
                     {'jobs': {'Analyze': ('completed', 'failure')}})
        self.assertEqual(self.gate(sha, event='schedule', slot=slot)[:2], (0, {'ok': 'false'}))
        self.ci_runs(sha, {'event': 'workflow_dispatch', 'jobs': {'Analyze': ('completed', 'success')}},
                     {'jobs': {'Analyze': ('completed', 'failure')}})
        self.assertEqual(self.gate(sha, event='schedule', slot=slot)[1].get('ok'), 'true')

    def test_scheduled_gate_api_error_ends_green(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci(sha)
        (self.gh / 'fail').touch()
        code, outputs, log = self.gate(sha, event='schedule', slot=berlin(2026, 12, 15, 12))
        self.assertEqual((code, outputs.get('ok')), (0, 'false'), log)

    # -- releases by hand --------------------------------------------------
    def test_by_hand_takes_the_dispatched_commit(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        code, outputs, log = self.run_script(PLAN, EVENT='workflow_dispatch', DISPATCH_SHA=sha)
        self.assertEqual((code, outputs), (0, {'release': 'true', 'sha': sha}), log)

    def test_by_hand_waits_for_scheduled_then_fails_closed(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.runs({'status': 'in_progress', 'event': 'schedule'})
        code, _, log = self.run_script(PLAN, EVENT='workflow_dispatch', DISPATCH_SHA=sha)
        self.assertEqual(code, 1, log)
        (self.gh / 'deploy_runs.json').unlink()
        (self.gh / 'fail').touch()
        code, _, log = self.run_script(PLAN, EVENT='workflow_dispatch', DISPATCH_SHA=sha)
        self.assertEqual(code, 1, log)
        self.assertIn('nicht abrufbar', log)

    def test_dry_run_by_hand_does_not_wait(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.runs({'status': 'in_progress', 'event': 'schedule'})
        code, outputs, log = self.run_script(PLAN, EVENT='workflow_dispatch', DISPATCH_SHA=sha,
                                             DRY_RUN='true')
        self.assertEqual((code, outputs.get('release')), (0, 'true'), log)

    def _scheduled_release_while_waiting(self, extra_commit=False):
        dispatched = self.add_fragment(berlin(2026, 12, 15, 11))
        self.runs({'status': 'in_progress', 'event': 'schedule'}, call=1)
        self.runs()
        # The repository the plan runs in only has the dispatched commit;
        # the scheduled release pushes its version commit to origin meanwhile.
        clone = self.tmp / 'clone'
        self.git('clone', '-q', str(self.origin), str(clone), cwd=self.tmp)
        new = self.version_commit(berlin(2026, 12, 15, 12, 10))
        if extra_commit:
            new = self.commit('feat: unapproved', berlin(2026, 12, 15, 12, 20))
        self.repo, clone = clone, self.repo
        return dispatched, new

    def test_by_hand_after_scheduled_release_has_nothing_left(self):
        dispatched, _ = self._scheduled_release_while_waiting()
        self.assertRelease(self.run_script(PLAN, EVENT='workflow_dispatch', DISPATCH_SHA=dispatched),
                           False, 'schon alles veröffentlicht')

    def test_skip_version_after_scheduled_release_takes_new_master(self):
        dispatched, new = self._scheduled_release_while_waiting()
        code, outputs, log = self.run_script(PLAN, EVENT='workflow_dispatch', DISPATCH_SHA=dispatched,
                                             SKIP_VERSION='true')
        self.assertEqual((code, outputs), (0, {'release': 'true', 'sha': new}), log)

    def test_by_hand_stops_when_other_commits_came_in(self):
        dispatched, _ = self._scheduled_release_while_waiting(extra_commit=True)
        code, _, log = self.run_script(PLAN, EVENT='workflow_dispatch', DISPATCH_SHA=dispatched)
        self.assertEqual(code, 1, log)
        self.assertIn('neue Commits', log)

    # -- CI check ----------------------------------------------------------
    def gate(self, sha, event='workflow_dispatch', slot=None):
        return self.run_script(GATE, SHA=sha, EVENT=event,
                               SLOT=slot if slot else berlin(2026, 12, 15, 12))

    def test_gate_green(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci(sha)
        code, outputs, log = self.gate(sha)
        self.assertEqual((code, outputs.get('ok')), (0, 'true'), log)

    def test_gate_red_shows_url(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci(sha, conclusion='failure')
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn(f'https://ci/{sha[:8]}', log)

    def test_gate_running(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci(sha, status='in_progress', conclusion=None)
        self.assertEqual(self.gate(sha)[0], 1)
        code, outputs, log = self.gate(sha, event='schedule')
        self.assertEqual((code, outputs.get('ok')), (0, 'false'), log)

    def test_gate_version_commit_counts_with_parent(self):
        parent = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci(parent)
        version = self.version_commit(berlin(2026, 1, 1, 11))
        code, outputs, log = self.gate(version)
        self.assertEqual((code, outputs.get('ok')), (0, 'true'), log)
        self.ci(version, status='in_progress', conclusion=None, event='workflow_dispatch')
        self.assertEqual(self.gate(version)[1].get('ok'), 'true')
        self.ci(version, conclusion='failure', event='workflow_dispatch')
        self.assertEqual(self.gate(version)[0], 1)

    def test_gate_fake_version_commit_needs_its_own_ci(self):
        parent = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci(parent)
        # Bot commit that also changes a dependency is no version commit.
        version = self.version_commit(berlin(2026, 1, 1, 11), extra='  b: 2\n')
        code, _, log = self.gate(version)
        self.assertEqual(code, 1, log)
        self.assertIn('keinen CI-Lauf', log)

    def test_gate_docs_only_and_skip_ci(self):
        code_commit = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci(code_commit)
        self.write('docs/a.md', 'x\n')
        docs = self.commit('docs', berlin(2026, 1, 1, 11))
        self.assertEqual(self.gate(docs)[1].get('ok'), 'true')
        self.write('lib/a.dart', 'x\n')
        skipped = self.commit('feat: x [skip ci]', berlin(2026, 1, 1, 12))
        self.assertEqual(self.gate(skipped)[0], 1)

    def test_gate_pull_request_runs_do_not_count(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci(sha, event='pull_request')
        self.assertEqual(self.gate(sha)[0], 1)

    def test_gate_ignores_red_dashboard_job(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci_runs(sha, {'jobs': {'Analyze': ('completed', 'success'),
                                    'Test (1/4)': ('completed', 'success'),
                                    'Test': ('completed', 'success'),
                                    'Build web (ohne Veröffentlichung)': ('completed', 'success'),
                                    'Publish Test Dashboard': ('completed', 'failure')}})
        code, outputs, log = self.gate(sha)
        self.assertEqual((code, outputs.get('ok')), (0, 'true'), log)

    def test_gate_red_check_job_stays_red(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci_runs(sha, {'jobs': {'Analyze': ('completed', 'success'),
                                    'Build web (ohne Veröffentlichung)': ('completed', 'failure'),
                                    'Publish Test Dashboard': ('completed', 'success')}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('Build web (ohne Veröffentlichung): failure', log)

    def test_gate_skipped_and_cancelled_jobs(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci_runs(sha, {'jobs': {'Analyze': ('completed', 'success'),
                                    'Build web (ohne Veröffentlichung)': ('completed', 'skipped')}})
        self.assertEqual(self.gate(sha)[1].get('ok'), 'true')
        self.ci_runs(sha, {'jobs': {'Analyze': ('completed', 'cancelled')}})
        self.assertEqual(self.gate(sha)[0], 1)

    def test_gate_newest_run_decides(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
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
            self.assertEqual(self.gate(sha, event='schedule')[:2], (0, {'ok': 'false'}))
        # Finished run without any check job (failed before starting): red.
        self.ci_runs(sha, {'jobs': {'Publish Test Dashboard': ('completed', 'skipped')}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('kein Prüf-Job erfolgreich', log)

    def test_gate_run_still_running_with_green_check_jobs(self):
        # Check jobs done, but the run is not finished (jobs that need others
        # may not be listed yet): not green.
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci_runs(sha, {'status': 'in_progress',
                           'jobs': {'Analyze': ('completed', 'success'),
                                    'Publish Test Dashboard': ('in_progress', None)}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('läuft noch', log)

    def test_gate_all_check_jobs_skipped_is_not_green(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci_runs(sha, {'jobs': {'Analyze': ('completed', 'skipped'),
                                    'Test': ('completed', 'skipped')}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('kein Prüf-Job erfolgreich', log)

    def test_gate_incomplete_job_list(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci_runs(sha, {'total_count': 120, 'jobs': {'Analyze': ('completed', 'success')}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('nicht abrufbar', log)

    def test_gate_fork_runs_do_not_count(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci_runs(sha, {'repo': 'someone/fork', 'jobs': {'Analyze': ('completed', 'success')}})
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('keinen CI-Lauf', log)

    def test_gate_jobs_api_error(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci(sha)
        for f in self.gh.glob('jobs_*.json'):
            f.unlink()
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('nicht abrufbar', log)

    def test_gate_api_error(self):
        sha = self.add_fragment(berlin(2026, 1, 1, 10))
        self.ci(sha)
        (self.gh / 'fail').touch()
        code, _, log = self.gate(sha)
        self.assertEqual(code, 1, log)
        self.assertIn('nicht abrufbar', log)


if __name__ == '__main__':
    unittest.main()
