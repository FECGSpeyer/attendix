import 'package:attendix/core/utils/plan_remote_merge.dart';
import 'package:attendix/data/models/plan/plan.dart';
import 'package:flutter_test/flutter_test.dart';

PlanField f(String id, {String? uid, String name = '', String time = '5', bool? needsBeamer, String? info}) =>
    PlanField(id: id, uid: uid, name: name.isEmpty ? id : name, time: time, needsBeamer: needsBeamer, info: info);

void main() {
  test('keeps a Beamer switch set in the Gemeinde App when Attendix edits another row', () {
    final base = [f('a', uid: 'a'), f('b', uid: 'b')];
    final remote = [f('a', uid: 'a', needsBeamer: true), f('b', uid: 'b')];
    final mine = [f('a', uid: 'a'), f('b', uid: 'b', name: 'Predigt')];
    final merged = PlanRemoteMerge.merge(base: base, mine: mine, remote: remote);
    expect(merged[0].needsBeamer, isTrue);
    expect(merged[1].name, 'Predigt');
  });

  test('the editor wins for values it changed itself', () {
    final base = [f('a', uid: 'a', info: 'alt')];
    final remote = [f('a', uid: 'a', info: 'Gemeinde App')];
    final mine = [f('a', uid: 'a', info: 'Attendix')];
    expect(PlanRemoteMerge.merge(base: base, mine: mine, remote: remote).single.info, 'Attendix');
  });

  test('rows of an old copy without uid take the stored uid (Beiträge stay linked)', () {
    final base = [f('fld-1'), f('fld-1'), f('fld-2')];
    final remote = [f('fld-1', uid: 'fld-1'), f('fld-1', uid: 'fld-1#2'), f('fld-2', uid: 'fld-2', needsBeamer: false)];
    final mine = [f('fld-1'), f('fld-1', name: 'neu'), f('fld-2')];
    final merged = PlanRemoteMerge.merge(base: base, mine: mine, remote: remote);
    expect(merged.map((x) => x.uid), ['fld-1', 'fld-1#2', 'fld-2']);
    expect(merged[1].name, 'neu');
    expect(merged[2].needsBeamer, isFalse);
  });

  test('rows added remotely stay at their place, rows deleted remotely stay deleted', () {
    final base = [f('a', uid: 'a'), f('b', uid: 'b'), f('c', uid: 'c')];
    final remote = [f('a', uid: 'a'), f('x', uid: 'x'), f('c', uid: 'c')];
    final mine = [f('a', uid: 'a'), f('b', uid: 'b'), f('c', uid: 'c'), f('d', uid: 'd')];
    final merged = PlanRemoteMerge.merge(base: base, mine: mine, remote: remote);
    expect(merged.map((x) => x.uid), ['a', 'x', 'c', 'd']);
  });

  test('a row deleted remotely but changed here is kept', () {
    final base = [f('a', uid: 'a'), f('b', uid: 'b')];
    final remote = [f('a', uid: 'a')];
    final mine = [f('a', uid: 'a'), f('b', uid: 'b', name: 'geändert')];
    expect(PlanRemoteMerge.merge(base: base, mine: mine, remote: remote).map((x) => x.uid), ['a', 'b']);
  });
}
