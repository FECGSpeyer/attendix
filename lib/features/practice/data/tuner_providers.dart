import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/tenant_providers.dart' show currentTenantIdProvider;
import 'practice_settings.dart';
import 'practice_visibility.dart';
import 'tuner_instruments.dart';

/// The own instrument for the Stimmgerät: the group in the current tenant
/// first, then the other groups; null when the person plays none the tuner
/// knows.
final ownTunerInstrumentProvider = Provider<TunerInstrument?>((ref) {
  final groups = ref.watch(ownPracticeGroupsProvider).valueOrNull ?? const [];
  final tenantId = ref.watch(currentTenantIdProvider);
  final ordered = [...groups.where((g) => g.tenantId == tenantId), ...groups.where((g) => g.tenantId != tenantId)];
  for (final g in ordered) {
    final catalog = catalogInstrumentForGroup(g.groupName, synonyms: g.groupSynonyms);
    final instrument = tunerInstrumentForCatalog(catalog?.id);
    if (instrument != null) return instrument;
  }
  return null;
});

/// The instrument the Stimmgerät uses: the chosen one, else the own one,
/// else chromatic.
final tunerInstrumentProvider = Provider<TunerInstrument>((ref) {
  final chosen = ref.watch(practiceSettingsProvider.select((s) => s.tunerInstrument));
  if (chosen != null) return tunerInstrumentById(chosen);
  return ref.watch(ownTunerInstrumentProvider) ?? tunerInstrumentById(tunerDefaultInstrumentId);
});
