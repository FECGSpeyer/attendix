import 'package:attendix/data/models/plan/plan.dart';
import 'package:attendix/features/planning/presentation/widgets/plan_start.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Plan planWith(List<PlanField> fields) => Plan(time: '17:50', fields: fields);
  const item = PlanField(id: 'f1', name: 'Einsingen', time: '15', conductor: 'Anna');
  const top = PlanField(id: 't1', name: 'TOP', time: '10', agendaItemId: 'a1');

  PlanAttendance att(int id, String date, {String typeId = 'probe', Plan? plan}) =>
      PlanAttendance(id: id, date: date, typeId: typeId, plan: plan);

  group('rdCopySources ("Ablauf von anderem Termin übernehmen")', () {
    final today = att(10, '2026-12-07');

    test('lists earlier Termine of the same Terminart with an Ablauf, newest first', () {
      final sources = rdCopySources(today, [
        att(1, '2026-11-23', plan: planWith([item])),
        att(2, '2026-11-30', plan: planWith([item])),
        att(3, '2026-11-16', plan: planWith([item])),
        today,
      ]);
      expect(sources.map((s) => s.att.id), [2, 1, 3]);
    });

    test('skips later Termine, other Terminarten and Termine without copyable items', () {
      final sources = rdCopySources(today, [
        att(1, '2026-12-14', plan: planWith([item])),
        att(2, '2026-11-30', typeId: 'gottesdienst', plan: planWith([item])),
        att(3, '2026-11-23'),
        att(4, '2026-11-16', plan: planWith([top])),
        att(5, '2026-11-09', plan: planWith([item, top])),
      ]);
      expect(sources.map((s) => s.att.id), [5]);
    });

    test('respects the limit', () {
      final many = [for (var i = 1; i <= 30; i++) att(i, '2026-10-${i.toString().padLeft(2, '0')}', plan: planWith([item]))];
      expect(rdCopySources(today, many), hasLength(20));
      expect(rdCopySources(today, many, limit: 1).single.att.id, 30);
    });
  });
}
