import 'package:attendix/data/models/team_org/team_org.dart';
import 'package:attendix/features/team_organization/team_org_utils.dart';
import 'package:flutter_test/flutter_test.dart';

/// Several persons per task (`assignee_ids`), with the old single column
/// `responsible_person_id` as fallback.
void main() {
  group('TeamTask assignees', () {
    test('parses assignee_ids and joined assignees', () {
      final t = TeamTask.fromJson({
        'id': 't1',
        'responsible_person_id': 3,
        'assignee_ids': [3, '7'],
        'assignees': [
          {'id': 3, 'firstName': 'Anna', 'lastName': 'Muster'},
          {'id': 7, 'firstName': 'Ben', 'lastName': 'Beispiel'},
        ],
      });
      expect(t.assignedPersonIds, [3, 7]);
      expect(t.assigneeNames, 'Anna Muster, Ben Beispiel');
      expect(t.isAssignedTo(7), isTrue);
      expect(t.isAssignedTo(9), isFalse);
      expect(t.isAssignedTo(null), isFalse);
    });

    test('falls back to responsible_person_id when assignee_ids is missing', () {
      final t = TeamTask.fromJson({
        'id': 't2',
        'responsible_person_id': 5,
        'responsible_person': {'id': 5, 'firstName': 'Clara', 'lastName': 'C'},
      });
      expect(t.assigneeIds, isEmpty);
      expect(t.assignedPersonIds, [5]);
      expect(t.assigneeNames, 'Clara C');
      expect(t.hasAssignees, isTrue);
    });

    test('nobody assigned', () {
      final t = TeamTask.fromJson({'id': 't3', 'assignee_ids': null});
      expect(t.assignedPersonIds, isEmpty);
      expect(t.assigneeNames, '');
      expect(t.hasAssignees, isFalse);
    });

    test('copyWith and equality include the assignees', () {
      const a = TeamTask(id: 'x', assigneeIds: [1, 2]);
      expect(a, const TeamTask(id: 'x', assigneeIds: [1, 2]));
      expect(a == const TeamTask(id: 'x', assigneeIds: [2, 1]), isFalse);
      expect(a.copyWith(assigneeIds: [4]).assigneeIds, [4]);
      expect(a.toJson()['assignee_ids'], [1, 2]);
    });
  });

  group('assignment notice', () {
    test('only persons newly assigned are notified', () {
      expect(newlyAssignedPersonIds(const [], const [1, 2]), [1, 2]);
      expect(newlyAssignedPersonIds(const [1], const [1, 2]), [2]);
      expect(newlyAssignedPersonIds(const [1, 2], const [2]), isEmpty);
      expect(needsAssignmentNotice(const [1, 2], const [2, 1]), isFalse);
      expect(needsAssignmentNotice(const [1], const [3]), isTrue);
    });
  });

  group('filters', () {
    final tasks = [
      const TeamTask(id: 'a', assigneeIds: [1, 2], assignees: [
        PersonRef(id: 1, firstName: 'Anna', lastName: 'Muster'),
        PersonRef(id: 2, firstName: 'Ben', lastName: 'Beispiel'),
      ]),
      const TeamTask(id: 'b', responsiblePersonId: 2, responsiblePerson: PersonRef(id: 2, firstName: 'Ben', lastName: 'Beispiel')),
      const TeamTask(id: 'c', assigneeIds: [1], status: 'completed'),
    ];

    test('filterTasks finds a task for every assigned person', () {
      expect(filterTasks(tasks, 'mine', 1).map((t) => t.id), ['a', 'c']);
      expect(filterTasks(tasks, 2, null).map((t) => t.id), ['a', 'b']);
    });

    test('taskPersonChips counts a shared task for each person', () {
      final chips = taskPersonChips(tasks);
      expect(chips.map((c) => c.label), ['Anna', 'Ben']);
      expect(chips.firstWhere((c) => c.personId == 1).openCount, 1);
      expect(chips.firstWhere((c) => c.personId == 2).openCount, 2);
    });
  });
}
