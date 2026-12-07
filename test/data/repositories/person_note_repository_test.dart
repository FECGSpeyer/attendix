import 'dart:io';

import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/data/models/person_note/person_note.dart';
import 'package:attendix/features/people/presentation/widgets/members/person_notes.dart';
import 'package:flutter_test/flutter_test.dart';

/// Multi-Tenant Security for PersonNoteRepository (source analysis) and the
/// list shown on the "Notizen" page.
void main() {
  final source = File('lib/data/repositories/person_note_repository.dart').readAsStringSync();

  test('Multi-Tenant Security: every person_notes query is bound to the tenant', () {
    final queries = RegExp(r"\.from\('person_notes'\)[^;]+;").allMatches(source).map((m) => m.group(0)!).toList();
    expect(queries.length, 4); // select, insert, update, delete
    for (final q in queries) {
      if (q.contains('.insert(')) {
        expect(q, contains("'tenant_id': currentTenantId"));
      } else {
        expect(q, contains(".eq('tenant_id', currentTenantId)"), reason: q);
      }
      if (q.contains('.update(') || q.contains('.delete(')) expect(q, contains(".eq('id', id)"), reason: q);
    }
  });

  group('rdNoteItems', () {
    const person = Person(id: 1, tenantId: 9, firstName: 'Max', lastName: 'Muster', notes: ' Alte Notiz ');
    PersonNote note(int id, String text, PersonNoteKind kind) =>
        PersonNote(id: id, tenantId: 9, personId: 1, text: text, kind: kind);

    test('the old single note comes first while no entry has its text', () {
      final items = rdNoteItems([note(1, 'Neu', PersonNoteKind.note)], person);
      expect(items.map((i) => i.note.text), ['Alte Notiz', 'Neu']);
      expect(items.first.oldApp, isTrue);
      expect(items.last.stored, isTrue);
    });

    test('a copied "Bisherige Notiz" with the same text is shown once', () {
      final items = rdNoteItems([note(1, 'Alte Notiz', PersonNoteKind.legacy)], person);
      expect(items, hasLength(1));
      expect(items.single.stored, isTrue);
    });

    test('no old note, no extra entry', () {
      expect(rdNoteItems(const [], person.copyWith(notes: '  ')), isEmpty);
    });
  });
}
