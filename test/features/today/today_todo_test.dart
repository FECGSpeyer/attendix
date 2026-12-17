import 'package:attendix/core/services/holiday_service.dart';
import 'package:attendix/features/today/data/today_todo.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../factories/test_factories.dart';

void main() {
  final now = DateTime(2026, 12, 16, 12);

  group('rdNeedsReminder (Zu erledigen, open answers)', () {
    bool needs({DateTime? start, String? deadline, int open = 5, bool expects = true}) => rdNeedsReminder(
          start: start ?? DateTime(2026, 12, 27, 10),
          deadline: deadline,
          open: open,
          expectsAnswers: expects,
          now: now,
        );

    test('a deadline within 7 days makes it a task', () {
      expect(needs(deadline: '2026-12-22T18:00:00'), isTrue);
    });

    test('a deadline further away does not', () {
      expect(needs(deadline: '2027-01-02T18:00:00', start: DateTime(2027, 1, 16)), isFalse);
    });

    test('without a deadline the start counts', () {
      expect(needs(start: DateTime(2026, 12, 20, 18)), isTrue);
      expect(needs(start: DateTime(2026, 12, 27, 18)), isFalse);
    });

    test('after the deadline nobody can answer: no task', () {
      expect(needs(deadline: '2026-12-10T18:00:00', start: DateTime(2026, 12, 18)), isFalse);
    });

    test('nothing open, or a type that expects no answers: no task', () {
      expect(needs(deadline: '2026-12-20T18:00:00'), isTrue);
      expect(needs(deadline: '2026-12-20T18:00:00', open: 0), isFalse);
      expect(needs(deadline: '2026-12-20T18:00:00', expects: false), isFalse);
    });

    test('a Termin that already started is no reminder', () {
      expect(needs(start: DateTime(2026, 12, 16, 10)), isFalse);
    });
  });

  group('rdUpcomingEntries (Nächste Termine)', () {
    final vortrag = TestFactories.createAttendance(id: 2, date: '2026-12-27', typeInfo: 'Vortrag');
    final probe = TestFactories.createAttendance(id: 3, date: '2027-01-12', typeInfo: 'Probe');
    final we = TestFactories.createAttendance(id: 4, date: '2027-01-16', typeInfo: 'Probenwochenende');
    final ferien = Holiday(id: 'w', name: 'Weihnachtsferien', startDate: DateTime(2026, 12, 23), endDate: DateTime(2027, 1, 8));

    String describe(RdUpcomingEntry e) => e.attendance?.typeInfo ?? e.holiday?.name ?? 'Monat ${e.month!.month}';

    test('holidays stand in date order, a month line where the month changes', () {
      final entries = rdUpcomingEntries([vortrag, probe, we], holidays: [ferien], after: DateTime(2026, 12, 22), now: now);
      expect(entries.map(describe), ['Weihnachtsferien', 'Vortrag', 'Monat 1', 'Probe', 'Probenwochenende']);
    });

    test('at most [max] Termine', () {
      final entries = rdUpcomingEntries([vortrag, probe, we], after: DateTime(2026, 12, 22), max: 2, now: now);
      expect(entries.map(describe), ['Vortrag', 'Monat 1', 'Probe']);
    });

    test('a running holiday stands first, an ended or later one is left out', () {
      final running = Holiday(id: 'r', name: 'Läuft', startDate: DateTime(2026, 12, 10), endDate: DateTime(2026, 12, 20));
      final over = Holiday(id: 'o', name: 'Vorbei', startDate: DateTime(2026, 11, 1), endDate: DateTime(2026, 11, 5));
      final later = Holiday(id: 'l', name: 'Später', startDate: DateTime(2027, 4, 1), endDate: DateTime(2027, 4, 10));
      final entries = rdUpcomingEntries([vortrag], holidays: [later, over, running], after: DateTime(2026, 12, 22), now: now);
      expect(entries.map(describe), ['Läuft', 'Vortrag']);
    });

    test('holidays that start in a new month stand below its name', () {
      final january = Holiday(id: 'j', name: 'Januar-Ferien', startDate: DateTime(2027, 1, 2), endDate: DateTime(2027, 1, 6));
      final entries = rdUpcomingEntries([probe], holidays: [january], after: DateTime(2026, 12, 22), now: now);
      expect(entries.map(describe), ['Monat 1', 'Januar-Ferien', 'Probe']);
    });

    test('no later Termine: nothing to show', () {
      expect(rdUpcomingEntries(const [], holidays: [ferien], now: now), isEmpty);
    });
  });
}
