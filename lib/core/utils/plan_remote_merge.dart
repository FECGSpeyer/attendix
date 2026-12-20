import 'dart:convert';

import '../../data/models/plan/plan.dart';

/// ORG plans are also edited in the Gemeinde App, row by row (fecg-bridge
/// `plan_edit`). The Attendix editor stores the whole plan, so before it
/// writes, the rows are merged with the stored plan:
///
/// - [base]: the plan as the editor loaded it (or last stored it),
/// - [mine]: the editor's rows,
/// - [remote]: the plan as it is stored now.
///
/// Per row (matched by uid, rows without uid like fecg-bridge by id, then
/// `id#2` …) and per value: what the editor did not change since [base] is
/// taken from [remote]. So a "Beamer nötig" switch, a Beamer-Datei or the
/// uid that a Beitrag points at survives an edit made in Attendix with an
/// older copy. Rows added remotely are kept at their place, rows deleted
/// remotely and not touched here stay deleted.
class PlanRemoteMerge {
  PlanRemoteMerge._();

  /// Key of each row: its uid, otherwise the fecg-bridge fallback.
  static List<String> rowKeys(List<PlanField> fields) {
    final seen = <String, int>{};
    return [
      for (final f in fields)
        if ((f.uid ?? '').isNotEmpty)
          f.uid!
        else
          () {
            final n = (seen[f.id] ?? 0) + 1;
            seen[f.id] = n;
            return n > 1 ? '${f.id}#$n' : f.id;
          }(),
    ];
  }

  static List<PlanField> merge({
    required List<PlanField> base,
    required List<PlanField> mine,
    required List<PlanField> remote,
  }) {
    final baseKeys = rowKeys(base);
    final mineKeys = rowKeys(mine);
    final remoteKeys = rowKeys(remote);
    final baseBy = {for (var i = 0; i < base.length; i++) baseKeys[i]: base[i]};
    final remoteBy = {for (var i = 0; i < remote.length; i++) remoteKeys[i]: remote[i]};
    final mineSet = mineKeys.toSet();

    final result = <PlanField>[];
    final resultKeys = <String>[];
    for (var i = 0; i < mine.length; i++) {
      final key = mineKeys[i];
      final m = mine[i];
      final b = baseBy[key];
      final r = remoteBy[key];
      if (b == null) {
        // Added in this editor.
        result.add(m);
      } else if (r == null) {
        // Deleted remotely: stays deleted unless it was changed here.
        if (_json(m) == _json(b)) continue;
        result.add(m);
      } else {
        result.add(_mergeRow(b, m, r));
      }
      resultKeys.add(key);
    }

    // Rows added remotely: after the nearest earlier remote row that is kept.
    for (var i = 0; i < remote.length; i++) {
      final key = remoteKeys[i];
      if (baseBy.containsKey(key) || mineSet.contains(key)) continue;
      var at = 0;
      for (var j = i - 1; j >= 0; j--) {
        final p = resultKeys.indexOf(remoteKeys[j]);
        if (p >= 0) {
          at = p + 1;
          break;
        }
      }
      result.insert(at, remote[i]);
      resultKeys.insert(at, key);
    }
    return result;
  }

  static PlanField _mergeRow(PlanField base, PlanField mine, PlanField remote) {
    final b = base.toJson();
    final m = mine.toJson();
    final r = remote.toJson();
    final out = <String, dynamic>{};
    for (final key in {...b.keys, ...m.keys, ...r.keys}) {
      final unchanged = jsonEncode(m[key]) == jsonEncode(b[key]);
      final value = unchanged ? r[key] : m[key];
      if (value != null) out[key] = value;
    }
    // The stored uid wins when this copy had none (rows saved before the
    // link get theirs from fecg-bridge).
    if ((mine.uid ?? '').isEmpty && (remote.uid ?? '').isNotEmpty) out['uid'] = remote.uid;
    // `isNote` is not stored; keep the editor's flag.
    return PlanField.fromJson(out).copyWith(isNote: mine.isNote);
  }

  static String _json(PlanField f) => jsonEncode(f.toJson());

  /// True when [a] and [b] hold the same rows (JSON).
  static bool same(List<PlanField> a, List<PlanField> b) =>
      jsonEncode([for (final f in a) f.toJson()]) == jsonEncode([for (final f in b) f.toJson()]);
}
