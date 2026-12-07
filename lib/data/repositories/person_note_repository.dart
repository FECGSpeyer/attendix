import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/person_note/person_note.dart';
import 'base_repository.dart';

/// Provider for PersonNoteRepository (use [personNoteRepositoryWithTenantProvider]).
final personNoteRepositoryProvider = Provider<PersonNoteRepository>((ref) {
  return PersonNoteRepository(ref);
});

/// Notes of a person as a history (table `person_notes`, snake_case
/// `tenant_id`). Every query filters by the current tenant; changes go by
/// id AND tenant_id. Who may read and change what is also checked by the
/// database (only Admins and Verantwortliche, own entries).
class PersonNoteRepository extends BaseRepository with TenantAwareRepository {
  PersonNoteRepository(super.ref);

  /// All entries of [personId], oldest first.
  Future<List<PersonNote>> getAll(int personId) async {
    try {
      final response = await supabase
          .from('person_notes')
          .select('*')
          .eq('person_id', personId)
          .eq('tenant_id', currentTenantId)
          .order('created_at', ascending: true)
          .order('id', ascending: true);
      return (response as List).map((e) => PersonNote.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e, stack) {
      handleError(e, stack, 'getAll');
      rethrow;
    }
  }

  /// Adds an entry. Author, name and time are set by the database.
  Future<PersonNote> create(int personId, String text, {PersonNoteKind kind = PersonNoteKind.note}) async {
    ensureNotDemo('createPersonNote'); // DEMO_GUARD
    try {
      final response = await supabase
          .from('person_notes')
          .insert({
            'tenant_id': currentTenantId,
            'person_id': personId,
            'text': text.trim(),
            'kind': kind.value,
          })
          .select()
          .single();
      return PersonNote.fromJson(response);
    } catch (e, stack) {
      handleError(e, stack, 'create');
      rethrow;
    }
  }

  /// Changes the text of an own entry (id AND tenant_id).
  Future<PersonNote> update(int id, String text) async {
    ensureNotDemo('updatePersonNote'); // DEMO_GUARD
    try {
      final response = await supabase
          .from('person_notes')
          .update({'text': text.trim()})
          .eq('id', id)
          .eq('tenant_id', currentTenantId)
          .select()
          .single();
      return PersonNote.fromJson(response);
    } catch (e, stack) {
      handleError(e, stack, 'update');
      rethrow;
    }
  }

  /// Deletes an entry (id AND tenant_id).
  Future<void> delete(int id) async {
    ensureNotDemo('deletePersonNote'); // DEMO_GUARD
    try {
      await supabase.from('person_notes').delete().eq('id', id).eq('tenant_id', currentTenantId);
    } catch (e, stack) {
      handleError(e, stack, 'delete');
      rethrow;
    }
  }
}
