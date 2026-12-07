import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/supabase_config.dart' show AccountScopeKey, currentAuthUserIdProvider;

import '../../data/models/person_note/person_note.dart';
import '../../data/repositories/person_note_repository.dart';
import 'tenant_providers.dart';

/// PersonNoteRepository with tenant context.
final personNoteRepositoryWithTenantProvider = Provider<PersonNoteRepository>((ref) {
  final tenant = ref.watch(currentTenantIdProvider);
  return ref.watch(personNoteRepositoryForTenantProvider(tenant));
});

/// TENANT_BIND: one immutable [PersonNoteRepository] per tenant and account.
final personNoteRepositoryForTenantProvider = Provider.family<PersonNoteRepository, int?>((ref, tenantId) {
  final userId = ref.watch(currentAuthUserIdProvider);
  return ref.watch(_personNoteRepositoryForAccountProvider((tenantId: tenantId, userId: userId)));
});

final _personNoteRepositoryForAccountProvider = Provider.family<PersonNoteRepository, AccountScopeKey>((ref, key) {
  final repo = PersonNoteRepository(ref);
  if (key.tenantId != null) repo.bindTenantId(key.tenantId!);
  return repo;
});

/// Notes of one person, oldest first. Only Admins and Verantwortliche get
/// rows (the database returns none for other roles).
final personNotesProvider = FutureProvider.autoDispose.family<List<PersonNote>, int>((ref, personId) async {
  final repo = ref.watch(personNoteRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return const [];
  return repo.getAll(personId);
});
