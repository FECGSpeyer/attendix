import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/supabase_config.dart' show currentAuthUserIdProvider;
import '../../../data/repositories/practice_repository.dart';
import '../../instruments/data/instrument_catalog.dart';
import 'practice_settings.dart';

/// Part numbers that do not change the instrument ("1. Violine",
/// "Trompete II", "Klarinette 2").
final _partNumber = RegExp(r'^(?:\d+|i|ii|iii|iv)$');

String _withoutPartNumbers(String normalized) =>
    normalized.split(' ').where((w) => w.isNotEmpty && !_partNumber.hasMatch(w)).join(' ');

Map<String, CatalogInstrument>? _catalogIndex;

Map<String, CatalogInstrument> _index() => _catalogIndex ??= {
      for (final instrument in instrumentCatalog)
        for (final name in [instrument.nameDe, instrument.nameEn, ...instrument.aliases])
          if (normalizeCatalogName(name).isNotEmpty) normalizeCatalogName(name): instrument,
    };

/// The catalog instrument a group stands for, from its name or its
/// synonyms (comma separated), ignoring part numbers. Null for voices
/// ("Sopran"), leaders and names the catalog does not know.
CatalogInstrument? catalogInstrumentForGroup(String? name, {String? synonyms}) {
  final index = _index();
  for (final candidate in [name, ...(synonyms ?? '').split(',')]) {
    if (candidate == null) continue;
    final normalized = _withoutPartNumbers(normalizeCatalogName(candidate));
    if (normalized.isEmpty) continue;
    final instrument = index[normalized];
    if (instrument != null && instrument.family != InstrumentFamily.voices) return instrument;
  }
  return null;
}

/// Whether the person plays an instrument in one of their groups: their
/// group names an instrument of the catalog, or they are a member of an
/// orchestra (where groups may have own names like "Register 1").
bool playsAnInstrument(Iterable<OwnPracticeGroup> groups) => groups.any((g) {
      if (g.isLeaderGroup) return g.tenantType == 'orchestra';
      if (g.tenantType == 'orchestra') return true;
      return catalogInstrumentForGroup(g.groupName, synonyms: g.groupSynonyms) != null;
    });

/// Whether "Üben" is shown for [mode] when the person [plays] an instrument.
bool practiceToolsVisible(PracticeToolsMode mode, {required bool plays}) => switch (mode) {
      PracticeToolsMode.show => true,
      PracticeToolsMode.hide => false,
      PracticeToolsMode.auto => plays,
    };

/// The user's own groups in all their tenants (reloads on account change).
final ownPracticeGroupsProvider = FutureProvider<List<OwnPracticeGroup>>((ref) async {
  final userId = ref.watch(currentAuthUserIdProvider);
  if (userId == null) return const [];
  return ref.watch(practiceRepositoryProvider).getOwnGroups();
});

/// Whether the person plays an instrument in any of their groups.
final playsAnInstrumentProvider = Provider<bool>((ref) {
  final groups = ref.watch(ownPracticeGroupsProvider).valueOrNull ?? const [];
  return playsAnInstrument(groups);
});

/// Whether Ich and the sidebar show "Üben".
final practiceToolsVisibleProvider = Provider<bool>((ref) {
  final mode = ref.watch(practiceSettingsProvider.select((s) => s.mode));
  if (mode != PracticeToolsMode.auto) return practiceToolsVisible(mode, plays: false);
  return practiceToolsVisible(mode, plays: ref.watch(playsAnInstrumentProvider));
});
