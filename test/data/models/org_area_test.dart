import 'package:attendix/data/models/org_area/org_area.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrgAreaEvent', () {
    test('fromJson parses plan, times and falls back to the type name', () {
      final e =
          OrgAreaEvent.fromJson({
            'id': 7,
            'tenant_id': 3,
            'date': '2026-12-20T10:00:00',
            'title': '',
            'type_name': 'Gottesdienst',
            'start_time': '10:00:00',
            'end_time': '11:30:00',
            'duration_days': 1,
            'plan': {
              'time': '10:00',
              'fields': [
                {'id': '1', 'name': 'Begrüßung', 'time': '5'},
                {'id': '2', 'name': 'Lied', 'time': '4'},
              ],
            },
          })!;
      expect(e.title, 'Gottesdienst');
      expect(e.timeRange, '10:00–11:30');
      expect(e.hasPlan, isTrue);
      expect(e.planPoints, 2);
    });

    test('fromJson skips rows without id, tenant or date', () {
      expect(OrgAreaEvent.fromJson({'tenant_id': 1, 'date': '2026-01-01'}), isNull);
      expect(OrgAreaEvent.fromJson({'id': 1, 'date': '2026-01-01'}), isNull);
      expect(OrgAreaEvent.fromJson({'id': 1, 'tenant_id': 1, 'date': 'x'}), isNull);
    });

    test('broken plan JSON does not drop the Termin', () {
      final e =
          OrgAreaEvent.fromJson({
            'id': 1,
            'tenant_id': 1,
            'date': '2026-01-01T19:00:00',
            'title': 'Probe',
            'plan': {'fields': 'kaputt'},
          })!;
      expect(e.hasPlan, isFalse);
      expect(e.title, 'Probe');
    });

    test('multi-day Termine cover each of their days', () {
      final e = OrgAreaEvent(id: 1, tenantId: 1, date: DateTime(2026, 7, 10, 18), title: 'Freizeit', durationDays: 3);
      expect(e.lastDay, DateTime(2026, 7, 12));
      expect(e.coversDay(DateTime(2026, 7, 9)), isFalse);
      expect(e.coversDay(DateTime(2026, 7, 10, 23)), isTrue);
      expect(e.coversDay(DateTime(2026, 7, 12)), isTrue);
      expect(e.coversDay(DateTime(2026, 7, 13)), isFalse);
    });

    test('all-day Termine have no time range', () {
      final e = OrgAreaEvent(id: 1, tenantId: 1, date: DateTime(2026), title: 'X', allDay: true, startTime: '10:00');
      expect(e.timeRange, '');
    });

    test('listFromJson sorts by date', () {
      final list = OrgAreaEvent.listFromJson([
        {'id': 2, 'tenant_id': 1, 'date': '2026-03-02T10:00:00', 'title': 'B'},
        {'id': 1, 'tenant_id': 1, 'date': '2026-03-01T10:00:00', 'title': 'A'},
        'kein Termin',
      ]);
      expect(list.map((e) => e.title), ['A', 'B']);
    });
  });

  group('OrgAreaGroup', () {
    test('abbreviation uses a short name or the initials', () {
      expect(const OrgAreaGroup(id: 1, shortName: 'jc', longName: 'Jugendchor').abbreviation, 'JC');
      expect(const OrgAreaGroup(id: 1, shortName: '', longName: 'Gemischter Chor').abbreviation, 'GC');
      expect(const OrgAreaGroup(id: 1, shortName: '', longName: 'Orchester').abbreviation, 'OR');
    });

    test('listFromJson gives stable colour positions', () {
      final groups = OrgAreaGroup.listFromJson([
        {'id': 5, 'short_name': 'A', 'long_name': 'Alpha', 'member_count': 12},
        {'short_name': 'ohne id'},
        {'id': 9, 'short_name': 'B', 'long_name': 'Beta', 'shares': false},
      ]);
      expect(groups.map((g) => g.id), [5, 9]);
      expect(groups.map((g) => g.colorIndex), [0, 1]);
      expect(groups.last.shares, isFalse);
      expect(groups.first.memberCount, 12);
    });
  });

  group('OrgAreaPerson.merge', () {
    test('dedupes by linked person, then by account, keeps others apart', () {
      final persons = OrgAreaPerson.merge(
        OrgAreaMember.listFromJson([
          {'id': 1, 'tenant_id': 1, 'first_name': 'Anna', 'last_name': 'Zeller', 'global_person_id': 'g1'},
          {'id': 2, 'tenant_id': 2, 'first_name': 'Anna', 'last_name': 'Zeller', 'global_person_id': 'g1'},
          {'id': 3, 'tenant_id': 1, 'first_name': 'Ben', 'last_name': 'Adler', 'app_id': 'u1'},
          {'id': 4, 'tenant_id': 3, 'first_name': 'Ben', 'last_name': 'Adler', 'app_id': 'u1'},
          {'id': 5, 'tenant_id': 1, 'first_name': 'Carl', 'last_name': 'Mertens'},
          {'id': 6, 'tenant_id': 2, 'first_name': 'Carl', 'last_name': 'Mertens'},
        ]),
      );
      expect(persons.map((p) => p.name), ['Ben Adler', 'Carl Mertens', 'Carl Mertens', 'Anna Zeller']);
      expect(persons.first.tenantIds, {1, 3});
      expect(persons.last.tenantIds, {1, 2});
    });
  });

  group('OrgAreaMemberDetail', () {
    test('parses counts and computes the rate', () {
      final list = OrgAreaMemberDetail.listFromJson([
        {
          'id': 1,
          'tenant_id': 10,
          'instrument': 'Sopran',
          'role': 2,
          'total': 8,
          'attended': 6,
          'excused': 1,
          'absent': 1,
          'last_attended': '2026-12-04T08:39:54+00:00',
          'paused': true,
        },
        {'id': 2, 'tenant_id': 11, 'total': 0},
        {'tenant_id': 12},
      ]);
      expect(list, hasLength(2));
      expect(list.first.rate, 75);
      expect(list.first.paused, isTrue);
      expect(list.first.lastAttended, isNotNull);
      expect(list.last.rate, isNull);
    });
  });
}
