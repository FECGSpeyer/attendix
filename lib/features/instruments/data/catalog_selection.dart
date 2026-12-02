import '../../../data/models/instrument/instrument.dart';
import 'instrument_catalog.dart';
import 'instrument_presets.dart';

export 'instrument_catalog.dart' show normalizeCatalogName;

/// A selection before any local group is created.
class CatalogGroupDraft {
  const CatalogGroupDraft({
    required this.key,
    required this.instrumentId,
    required this.name,
    this.categoryName,
    this.synonyms = const [],
    this.shortNames = const [],
    this.tuning,
    this.clefs,
  });

  final String key;
  final String instrumentId;
  final String name;
  final String? categoryName;
  final List<String> synonyms;

  /// Abbreviations saved with [synonyms]; they never identify the draft.
  final List<String> shortNames;
  final String? tuning;
  final List<String>? clefs;

  /// Everything saved as the group's synonyms.
  List<String> get savedSynonyms =>
      _preciseSynonyms(name, [...synonyms, ...shortNames]);

  /// A deliberately renamed part must not retain aliases for the old part.
  CatalogGroupDraft copyWith({String? name}) {
    if (name == null) return this;
    final trimmedName = name.trim();
    final unchanged =
        normalizeCatalogName(trimmedName) == normalizeCatalogName(this.name);
    return CatalogGroupDraft(
      key: key,
      instrumentId: instrumentId,
      name: trimmedName,
      categoryName: categoryName,
      synonyms: unchanged ? synonyms : const [],
      // "Trompete" renamed to "Trompete 2" gets "Trp. 2", "Tpt. II", …
      shortNames:
          unchanged
              ? shortNames
              : numberedTerms([
                this.name,
                ...synonyms,
                ...shortNames,
              ], partNumberOf(trimmedName, this.name)),
      tuning: tuning,
      clefs: clefs,
    );
  }
}

CatalogGroupDraft draftFromInstrument(
  CatalogInstrument instrument, {
  required String languageCode,
  String? name,
}) {
  final outputName = instrument.label(languageCode);
  final draft = CatalogGroupDraft(
    key: instrument.id,
    instrumentId: instrument.id,
    name: outputName,
    categoryName:
        instrument.family == InstrumentFamily.voices
            ? null
            : instrument.family.label(languageCode),
    synonyms: _preciseSynonyms(outputName, [
      instrument.nameDe,
      instrument.nameEn,
      ...instrument.aliases,
    ]),
    shortNames: instrument.shortNames,
    tuning: instrument.tuning,
    clefs: instrument.clefs,
  );
  return name == null ? draft : draft.copyWith(name: name);
}

CatalogGroupDraft draftFromPresetEntry(
  CatalogPresetEntry entry, {
  required String languageCode,
}) {
  final instrument = instrumentCatalog.singleWhere(
    (instrument) => instrument.id == entry.instrumentId,
  );
  final outputName = entry.label(languageCode);
  final whole = entry.key == entry.instrumentId;
  return CatalogGroupDraft(
    key: entry.key,
    instrumentId: entry.instrumentId,
    name: outputName,
    categoryName:
        instrument.family == InstrumentFamily.voices
            ? null
            : instrument.family.label(languageCode),
    // A preset has its own part-specific aliases, especially Violin I / II;
    // an unnumbered entry also gets the instrument's names.
    synonyms: _preciseSynonyms(outputName, [
      entry.nameDe,
      entry.nameEn,
      ...entry.synonyms,
      if (whole) ...[
        instrument.nameDe,
        instrument.nameEn,
        ...instrument.aliases,
      ],
    ]),
    shortNames:
        whole
            ? instrument.shortNames
            : numberedTerms([
              instrument.nameDe,
              instrument.nameEn,
              ...instrument.aliases,
              ...instrument.shortNames,
            ], int.tryParse(entry.key.split('_').last)),
    tuning: instrument.tuning,
    clefs: instrument.clefs,
  );
}

/// Adds missing drafts without changing existing names, metadata or order.
/// Keys preserve deliberate overrides; only complete names and curated aliases
/// identify equivalents, so numbered parts and related types stay separate.
List<CatalogGroupDraft> mergeCatalogDrafts(
  List<CatalogGroupDraft> current,
  List<CatalogGroupDraft> additions,
) {
  final merged = [...current];
  final keys = current.map((draft) => draft.key).toSet();
  final names = current.expand(_draftNames).toSet();
  for (final draft in additions) {
    final draftNames = _draftNames(draft);
    if (keys.contains(draft.key) || draftNames.any(names.contains)) continue;
    merged.add(draft);
    keys.add(draft.key);
    names.addAll(draftNames);
  }
  return List.unmodifiable(merged);
}

/// Matches complete names and explicit aliases, independently of draft keys.
bool draftMatchesDraft(CatalogGroupDraft draft, CatalogGroupDraft other) {
  final draftNames = _draftNames(draft);
  return _draftNames(other).any(draftNames.contains);
}

/// Matches complete names or explicit aliases; leaders are not instruments.
bool draftMatchesGroup(CatalogGroupDraft draft, Group group) {
  if (group.maingroup == true) return false;
  final draftNames = _draftNames(draft);
  final groupNames = [
    group.name,
    ...(group.synonyms ?? '').split(','),
  ].map(normalizeCatalogName).where((name) => name.isNotEmpty);
  return groupNames.any(draftNames.contains);
}

Set<String> _draftNames(CatalogGroupDraft draft) =>
    [
      draft.name,
      ...draft.synonyms,
    ].map(normalizeCatalogName).where((name) => name.isNotEmpty).toSet();

List<String> _preciseSynonyms(String name, Iterable<String> aliases) {
  final seen = {normalizeCatalogName(name)};
  return List.unmodifiable([
    for (final alias in aliases)
      if (alias.trim().isNotEmpty && seen.add(normalizeCatalogName(alias)))
        alias.trim(),
  ]);
}

const _romanNumbers = ['I', 'II', 'III', 'IV'];

/// The terms of an instrument for its part [number] ("Trp. 2", "Trp. II",
/// "2. Trompete"), so first and second parts stay apart. Empty without a
/// number from 1 to 4.
List<String> numberedTerms(Iterable<String> terms, int? number) {
  if (number == null || number < 1 || number > _romanNumbers.length) {
    return const [];
  }
  final roman = _romanNumbers[number - 1];
  return [
    for (final term in terms.map((term) => term.trim()))
      if (term.isNotEmpty) ...[
        '$term $number',
        '$term $roman',
        if (!term.contains('.') && term.length > 4) '$number. $term',
      ],
  ];
}

/// The part number when [name] is [base] with a number ("Trompete 2",
/// "Trompete II", "2. Trompete"), else null.
int? partNumberOf(String name, String base) {
  final normalizedBase = normalizeCatalogName(base);
  final normalizedName = normalizeCatalogName(name);
  int? number(String token) {
    final roman = _romanNumbers.indexOf(token.toUpperCase());
    return roman >= 0 ? roman + 1 : int.tryParse(token);
  }

  if (normalizedName.startsWith('$normalizedBase ')) {
    return number(normalizedName.substring(normalizedBase.length + 1));
  }
  if (normalizedName.endsWith(' $normalizedBase')) {
    return number(
      normalizedName.substring(
        0,
        normalizedName.length - normalizedBase.length - 1,
      ),
    );
  }
  return null;
}
