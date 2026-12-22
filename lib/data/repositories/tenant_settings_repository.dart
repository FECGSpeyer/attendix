import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/tenant/tenant.dart';
import 'base_repository.dart';
import 'public_song_repository.dart' show isMissingPublicFunction;

/// Provider (ohne Tenant – nutze tenantSettingsRepositoryWithTenantProvider)
final tenantSettingsRepositoryProvider = Provider<TenantSettingsRepository>((ref) {
  return TenantSettingsRepository(ref);
});

/// REDESIGN: saves single columns of the current instance (`tenants` row),
/// e.g. one switch of Verwaltung › Allgemein. The old settings page writes
/// all columns at once; the Beta page saves each change right away.
class TenantSettingsRepository extends BaseRepository with TenantAwareRepository {
  TenantSettingsRepository(super.ref);

  /// Updates [values] (column → value) of the current instance only.
  Future<void> updateSettings(Map<String, dynamic> values) async {
    ensureNotDemo('updateSettings'); // DEMO_GUARD
    if (values.isEmpty) return;
    try {
      await supabase.from('tenants').update(values).eq('id', currentTenantId);
    } catch (e, stack) {
      handleError(e, stack, 'updateSettings');
      rethrow;
    }
  }

  /// The registration link id (`tenants.register_id`) of the current
  /// instance; null while registration is off and for every role except
  /// admins and Verantwortliche. Accounts may not read the column itself
  /// (`supabase/sql/register_link_schutz_stufe3.sql`); the database hands
  /// the link only to those roles (`public.tenant_register_id`,
  /// `register_link_schutz.sql`). Without that function (Stufe 1 not run
  /// yet) the column directly.
  Future<String?> getRegisterId() async {
    try {
      Object? id;
      try {
        id = await supabase.rpc('tenant_register_id', params: {'p_tenant_id': currentTenantId});
      } catch (e) {
        if (!isMissingPublicFunction(e)) rethrow;
        final row =
            await supabase.from('tenants').select('register_id').eq('id', currentTenantId).maybeSingle();
        id = row?['register_id'];
      }
      return id is String && id.trim().isNotEmpty ? id.trim() : null;
    } catch (e, stack) {
      handleError(e, stack, 'getRegisterId');
      rethrow;
    }
  }

  /// Ionic re-evaluates the Problemfall rules after saving them, only for
  /// the current group (the server checks the caller leads it).
  Future<void> evaluateCriticalRules() async {
    try {
      await supabase.functions.invoke('evaluate-critical-rules', body: {'tenantId': currentTenantId});
    } catch (_) {
      // Best effort like the old page: the nightly run catches up.
    }
  }
}

/// `tenants.critical_rules` entry like the old settings page writes it
/// (Ionic format; legacy rules without period get "days").
Map<String, dynamic> criticalRuleToJson(CriticalRule r) {
  final period = r.periodType ?? CriticalRulePeriodType.days;
  return {
    'id': r.id,
    if (r.name != null) 'name': r.name,
    'attendance_type_ids': r.attendanceTypeIds,
    'statuses': r.statuses,
    'threshold_type': r.thresholdType.name,
    'threshold_value': r.thresholdValue,
    'period_type': period == CriticalRulePeriodType.allTime ? 'all' : period.name,
    if (r.periodDays != null) 'period_days': r.periodDays,
    // "seit dem letzten …" (period_type 'all' + types, Ionic 4.19.54).
    if (r.sinceTypeIds?.isNotEmpty ?? false) 'since_type_ids': r.sinceTypeIds,
    'operator': r.operator == CriticalRuleOperator.and ? 'AND' : 'OR',
  };
}
