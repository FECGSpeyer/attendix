import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/supabase_config.dart'
    show AccountScopeKey, currentAuthUserIdProvider;
import '../constants/enums.dart';

import '../../data/repositories/admin_repository.dart';
import 'tenant_providers.dart';
import 'user_registration_providers.dart';

/// User entry within a tenant.
class TenantUser {
  final String id;
  final int tenantId;
  final String userId;
  final int role;
  final int? personId;
  final String? email;

  const TenantUser({
    required this.id,
    required this.tenantId,
    required this.userId,
    required this.role,
    this.personId,
    this.email,
  });

  factory TenantUser.fromJson(Map<String, dynamic> json) {
    return TenantUser(
      id: json['id']?.toString() ?? '',
      tenantId: json['tenantId'] ?? json['tenant_id'] ?? 0,
      userId: json['userId'] ?? json['user_id'] ?? '',
      role: json['role'] ?? 99,
      personId: json['personId'] ?? json['person_id'],
      email: json['email'],
    );
  }

  Role get roleEnum => Role.fromValue(role);
}

/// Provider for tenant users.
final tenantUsersProvider = FutureProvider<List<TenantUser>>((ref) async {
  final repo = ref.watch(userRegistrationRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return [];
  final rows = await repo.getTenantUserRows();
  return rows.map(TenantUser.fromJson).toList();
});

/// SETTINGS2: Admin repository with tenant context.
final adminRepositoryWithTenantProvider = Provider<AdminRepository>((ref) {
  final tenant = ref.watch(currentTenantIdProvider);
  return ref.watch(adminRepositoryForTenantProvider(tenant));
});

/// TENANT_BIND: one immutable [AdminRepository] per tenant (`bindTenantId`),
/// so a tenant switch never changes the tenant of a running flow and
/// cross-tenant work uses its own bound instance. `null` (no tenant)
/// yields an unbound instance with `hasTenantId == false`.
///
/// SOL_FIX15: the instance also follows the signed-in account, so every
/// provider built on it reloads on an account switch (RLS results and
/// role-dependent data never outlive the account that loaded them).
final adminRepositoryForTenantProvider =
    Provider.family<AdminRepository, int?>((ref, tenantId) {
  final userId = ref.watch(currentAuthUserIdProvider);
  return ref.watch(
      _adminRepositoryForAccountProvider((tenantId: tenantId, userId: userId)));
});

final _adminRepositoryForAccountProvider =
    Provider.family<AdminRepository, AccountScopeKey>((ref, key) {
  final repo = AdminRepository(ref);
  if (key.tenantId != null) repo.bindTenantId(key.tenantId!);
  return repo;
});

/// Administrators of the current tenant (Ionic settings `admins`).
final adminsProvider = FutureProvider<List<TenantAdmin>>((ref) async {
  final repo = ref.watch(adminRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return [];
  return repo.getAdmins();
});

/// Mutations for the Administratoren list.
class AdminNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  /// Returns `false` when the admin was added but could not be informed.
  ///
  /// [repo]: repository bound by the caller before its first await (e.g.
  /// before a dialog), so a group switch meanwhile never writes into the new
  /// group; default the current one.
  Future<bool> create(String email, {AdminRepository? repo}) async {
    final AdminRepository bound = repo ?? ref.read(adminRepositoryWithTenantProvider);
    state = const AsyncValue.loading();
    try {
      final informed = await bound.createAdmin(email);
      state = const AsyncValue.data(null);
      ref.invalidate(adminsProvider);
      // Rollen und Rechte › Admin and the role picker read all accounts.
      ref.invalidate(tenantUsersProvider);
      return informed;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  /// [repo]: see [create].
  Future<void> remove(String userId, {AdminRepository? repo}) async {
    final AdminRepository bound = repo ?? ref.read(adminRepositoryWithTenantProvider);
    state = const AsyncValue.loading();
    try {
      await bound.removeAdmin(userId);
      state = const AsyncValue.data(null);
      ref.invalidate(adminsProvider);
      ref.invalidate(tenantUsersProvider);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }
}

final adminNotifierProvider =
    NotifierProvider<AdminNotifier, AsyncValue<void>>(AdminNotifier.new);
