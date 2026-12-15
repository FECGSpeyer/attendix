// Schema contract of the public pages (Werke links and registration links):
// every column they read, in the app, in the SQL functions of
// supabase/sql/public_song_sharing.sql and in the link previews
// (deploy/vps/web/link-preview/server.mjs, functions/register/[id].js),
// must be a column of its table.
//
// An unknown column in a PostgREST select fails the whole request (42703),
// so the direct fallback of the public pages would break without anyone
// noticing until the functions are missing (songs.composer did exactly
// that). In the SQL functions an unknown key in public_pick_keys is simply
// never returned, an unknown `alias.column` fails when the function is
// created.
//
// Column lists: test/fixtures/db_columns.dart.
import 'dart:io';

import 'package:attendix/data/repositories/public_song_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/db_columns.dart';
import '../helpers/source_reader.dart';

List<String> _columns(String list) => list.split(',').map((c) => c.trim()).where((c) => c.isNotEmpty).toList();

/// Columns of [columns] that [table] does not have.
List<String> _unknown(String table, Iterable<String> columns) {
  final known = kDbColumns[table];
  if (known == null) return ['<unknown table $table>'];
  return [
    for (final c in columns)
      if (!known.contains(c)) '$table.$c',
  ];
}

/// `from('<table>')` … `.select('<columns>')` within one statement.
final _fromSelect = RegExp(r"\.from\('(\w+)'\)\s*\.select\('([^']*)'\)");

/// The SQL functions of [sql], name → body.
Map<String, String> _functions(String sql) {
  final out = <String, String>{};
  final starts = RegExp(r'create or replace function public\.(\w+)\(').allMatches(sql).toList();
  for (var i = 0; i < starts.length; i++) {
    final end = i + 1 < starts.length ? starts[i + 1].start : sql.length;
    out[starts[i].group(1)!] = sql.substring(starts[i].start, end);
  }
  return out;
}

/// Table aliases of a function body (`from songs s`, `join player p`).
Map<String, String> _aliases(String body) {
  const keywords = {'on', 'where', 'join', 'left', 'order', 'limit', 'group', 'using'};
  return {
    for (final m in RegExp(r'\b(?:from|join)\s+"?(\w+)"?\s+(\w+)\b').allMatches(body))
      if (!keywords.contains(m.group(2)) && kDbColumns.containsKey(m.group(1))) m.group(2)!: m.group(1)!,
  };
}

void main() {
  group('Multi-Tenant Security: public pages read only existing columns', () {
    test('the column lists of PublicSongRepository exist', () {
      expect(_unknown('tenants', _columns(publicTenantColumns)), isEmpty);
      expect(_unknown('songs', _columns(publicSongColumns)), isEmpty);
      expect(_unknown('instruments', _columns(publicGroupColumns)), isEmpty);
      // songs has no composer column (the Werk shows it from elsewhere).
      expect(_columns(publicSongColumns), isNot(contains('composer')));
    });

    test('every literal select of the public pages and the registration exists', () {
      final findings = <String>[];
      var selects = 0;
      for (final path in [
        'lib/data/repositories/public_song_repository.dart',
        'lib/features/registration/data/providers/registration_providers.dart',
      ]) {
        for (final m in _fromSelect.allMatches(readDartLibrary(path))) {
          // `select('*')` of the signed-in registration (not public).
          if (m.group(2)!.trim() == '*') continue;
          selects++;
          findings.addAll(_unknown(m.group(1)!, _columns(m.group(2)!)).map((c) => '$path: $c'));
        }
      }
      expect(selects, greaterThanOrEqualTo(5), reason: 'scanner found the fallback queries');
      expect(findings, isEmpty);
    });

    test('the SQL functions pick and reference only existing columns', () {
      final sql = File('supabase/sql/public_song_sharing.sql').readAsStringSync();
      final functions = _functions(sql);
      expect(
        functions.keys,
        containsAll(['public_song_share_songs', 'public_song_share_current', 'public_register_groups']),
      );
      final findings = <String>[];
      var picks = 0;
      var references = 0;
      functions.forEach((name, body) {
        final aliases = _aliases(body);
        // public_pick_keys(to_jsonb(<alias>), array['a', 'b', …])
        for (final m in RegExp(r"public_pick_keys\(\s*to_jsonb\((\w+)\),\s*array\[([^\]]*)\]").allMatches(body)) {
          final table = aliases[m.group(1)];
          if (table == null) {
            findings.add('$name: alias ${m.group(1)} without table');
            continue;
          }
          picks++;
          final keys = RegExp(r"'(\w+)'").allMatches(m.group(2)!).map((k) => k.group(1)!);
          findings.addAll(_unknown(table, keys).map((c) => '$name: $c'));
        }
        // <alias>.column and <alias>."column"
        for (final m in RegExp(r'\b(\w+)\.(?:"(\w+)"|(\w+))').allMatches(body)) {
          final table = aliases[m.group(1)];
          if (table == null) continue;
          references++;
          findings.addAll(_unknown(table, [m.group(2) ?? m.group(3)!]).map((c) => '$name: $c'));
        }
      });
      expect(picks, greaterThanOrEqualTo(6), reason: 'scanner found the public_pick_keys lists');
      expect(references, greaterThanOrEqualTo(20), reason: 'scanner found the column references');
      expect(findings, isEmpty);
      expect(sql, isNot(contains("'composer'")));
    });

    test('the link previews select only existing columns', () {
      final findings = <String>[];
      var selects = 0;
      for (final path in ['deploy/vps/web/link-preview/server.mjs', 'functions/register/[id].js']) {
        final source = File(path).readAsStringSync();
        // `tenants?select=a,b` (also split as `…/tenants` + `\n  `?select=…`).
        for (final m in RegExp(r'(\w+)(?:`\s*\+\s*`)?\?select=([\w,]+)').allMatches(source)) {
          selects++;
          findings.addAll(_unknown(m.group(1)!, _columns(m.group(2)!)).map((c) => '$path: $c'));
        }
        expect(source, isNot(contains('composer')), reason: path);
      }
      expect(selects, greaterThanOrEqualTo(4));
      expect(findings, isEmpty);
    });

    test('the scanner flags an unknown column', () {
      // Guards against a regex change that silently checks nothing.
      expect(_unknown('songs', ['name', 'composer']), ['songs.composer']);
      final body =
          _functions(
            "create or replace function public.x() as \$\$ select public.public_pick_keys(to_jsonb(s), array['name']) "
            'from songs s where s."tenantId" = 1 and s.composer is null \$\$;',
          )['x']!;
      expect(_aliases(body), {'s': 'songs'});
      expect(_fromSelect.firstMatch(".from('songs').select('id, name')")?.group(2), 'id, name');
    });
  });
}
