import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../l10n/l10n.dart';
import '../plan/plan.dart';

part 'song.freezed.dart';
part 'song.g.dart';

/// Song model - represents a song/piece in the repertoire
@freezed
class Song with _$Song {
  const factory Song({
    int? id,
    int? tenantId,
    required String name,
    int? number,
    String? prefix,
    @Default(false) bool withChoir,
    @Default(false) bool withSolo,
    /// Computed client-side from history (last past entry). Not a DB column.
    @JsonKey(includeToJson: false) String? lastSung,
    /// Computed client-side: next planned (future) history entry. Not a DB column.
    @JsonKey(includeToJson: false) String? nextPlanned,
    String? link,
    /// Computed client-side: conductor of [lastSung]. Not a DB column.
    @JsonKey(includeToJson: false) String? conductor,
    String? composer,
    int? legacyId,
    @JsonKey(name: 'instrument_ids') List<int>? instrumentIds,
    List<SongFile>? files,
    int? difficulty,
    /// Legacy single category (superseded by [categoryIds])
    String? category,
    /// Song category ids (uuid[] column `category_ids`)
    @JsonKey(name: 'category_ids') List<String>? categoryIds,
    /// Values of the tenant's `song_additional_fields`
    @JsonKey(name: 'additional_fields') Map<String, dynamic>? additionalFields,
    @JsonKey(name: 'created_at') DateTime? createdAt,
    /// SongBeamer file of the Werk, written by the Gemeinde App only
    /// (never sent back by Attendix).
    @JsonKey(name: 'beamer_file', includeToJson: false) @BeamerFileConverter() BeamerFile? beamerFile,
    /// Origin when the Werk was copied from another instance of the
    /// organisation (`songs.copied_from`, Ionic 4.17.13). Written only by
    /// the org copy, never by Song updates.
    @JsonKey(name: 'copied_from', includeToJson: false, fromJson: songCopiedFromOrNull) SongCopiedFrom? copiedFrom,
    /// Sammlung of the Werk (`songs.collection_id`); null = "Repertoire".
    /// Written only by [SongRepository.moveSongToCollection] and on create,
    /// never by Song updates (the column may not exist yet).
    @JsonKey(name: 'collection_id', includeToJson: false) int? collectionId,
    /// Tempo in beats per minute (`songs.tempo_bpm`), see [tempoBeat].
    @JsonKey(name: 'tempo_bpm') int? tempoBpm,
    /// Time signature such as `4/4` or `6/8` (`songs.time_signature`).
    @JsonKey(name: 'time_signature') String? timeSignature,
    /// Note the tempo counts (`songs.tempo_beat`): half, quarter,
    /// dotted_quarter or eighth; null = default of the time signature.
    @JsonKey(name: 'tempo_beat') String? tempoBeat,
  }) = _Song;

  factory Song.fromJson(Map<String, dynamic> json) => _$SongFromJson(json);
}

/// Origin of a Werk copied from another instance (`songs.copied_from`):
/// `{ tenantId, tenantName, songId, copiedAt }` (Ionic `SongCopiedFrom`).
@freezed
class SongCopiedFrom with _$SongCopiedFrom {
  const factory SongCopiedFrom({
    required int tenantId,
    required String tenantName,
    required int songId,
    required String copiedAt,
  }) = _SongCopiedFrom;

  factory SongCopiedFrom.fromJson(Map<String, dynamic> json) =>
      _$SongCopiedFromFromJson(json);
}

/// Tolerant `copied_from` parsing: a malformed value never breaks a Werk.
SongCopiedFrom? songCopiedFromOrNull(Object? json) {
  if (json is! Map) return null;
  try {
    return SongCopiedFrom(
      tenantId: (json['tenantId'] as num).toInt(),
      tenantName: (json['tenantName'] ?? '').toString(),
      songId: (json['songId'] as num).toInt(),
      copiedAt: (json['copiedAt'] ?? '').toString(),
    );
  } catch (_) {
    return null;
  }
}

/// Song file attachment
@freezed
class SongFile with _$SongFile {
  const factory SongFile({
    String? storageName,
    @JsonKey(name: 'created_at') String? createdAt,
    required String fileName,
    required String fileType,
    required String url,
    int? instrumentId,
    String? note,
  }) = _SongFile;

  factory SongFile.fromJson(Map<String, dynamic> json) =>
      _$SongFileFromJson(json);
}

/// Song history - when a song was played
@freezed
class SongHistory with _$SongHistory {
  const factory SongHistory({
    int? id,
    int? tenantId,
    /// DB column is `songId` (camelCase, see Ionic pickHistoryFields)
    @JsonKey(name: 'songId') int? songId,
    @JsonKey(name: 'attendance_id') int? attendanceId,
    @JsonKey(name: 'person_id') int? personId,
    String? date,
    /// Computed client-side (conductor person name or otherConductor). Not a DB column.
    @JsonKey(includeToJson: false) String? conductorName,
    String? otherConductor,
    int? count,
    bool? visible,
    @JsonKey(name: 'created_at') DateTime? createdAt,
    /// Computed client-side: attendance typeInfo or type name. Not a DB column.
    @JsonKey(includeToJson: false) String? typeTitle,
    /// Computed client-side: date of the linked attendance. Not a DB column.
    @JsonKey(includeToJson: false) String? attendanceDate,
    @JsonKey(includeToJson: false) Song? song,
  }) = _SongHistory;

  factory SongHistory.fromJson(Map<String, dynamic> json) =>
      _$SongHistoryFromJson(json);
}

/// Song category
@freezed
class SongCategory with _$SongCategory {
  const factory SongCategory({
    String? id,
    @JsonKey(name: 'tenant_id') int? tenantId,
    required String name,
    @Default(0) int index,
    @JsonKey(name: 'created_at') DateTime? createdAt,
  }) = _SongCategory;

  factory SongCategory.fromJson(Map<String, dynamic> json) =>
      _$SongCategoryFromJson(json);
}

/// Who sees a Sammlung ([SongCollection.visibility]).
enum SongCollectionVisibility {
  /// Every member.
  all('all'),

  /// Only the leads (admin, responsible, viewer).
  leads('leads'),

  /// The leads and the persons of [SongCollection.groupIds].
  groups('groups');

  const SongCollectionVisibility(this.value);
  final String value;

  static SongCollectionVisibility fromValue(String? value) =>
      values.firstWhere((v) => v.value == value, orElse: () => SongCollectionVisibility.all);
}

/// A Sammlung of Werke (`song_collections`, Beta "Noten-Bereich neu
/// gedacht"). "Repertoire" has no row (songs without a Sammlung).
@freezed
class SongCollection with _$SongCollection {
  const factory SongCollection({
    int? id,
    @JsonKey(name: 'tenant_id') int? tenantId,
    required String name,
    /// Number prefix of its Werke ("E" → E1, E2 …).
    @Default('') String prefix,
    /// `all`, `leads` or `groups` (see [SongCollectionVisibility]).
    @Default('all') String visibility,
    /// Groups that see it when [visibility] is `groups`.
    @JsonKey(name: 'group_ids') @Default([]) List<int> groupIds,
    /// Its Werke can be put into a Termin programme or a plan.
    @Default(true) bool plannable,
    /// The public Werke link shows its Werke (only when visible to all).
    @JsonKey(name: 'public_link') @Default(true) bool publicLink,
    @Default(0) int index,
    @JsonKey(name: 'created_at', includeToJson: false) DateTime? createdAt,
  }) = _SongCollection;

  factory SongCollection.fromJson(Map<String, dynamic> json) =>
      _$SongCollectionFromJson(json);
}

extension SongCollectionX on SongCollection {
  SongCollectionVisibility get visibleTo => SongCollectionVisibility.fromValue(visibility);
}

/// Extension for Song
extension SongExtension on Song {
  /// Full song number with prefix; empty without a number (a Kürzel alone
  /// says nothing: "T" in the list of a Sammlung).
  String get fullNumber {
    if (number == null) return '';
    return '${prefix ?? ''}$number'.trim();
  }
  
  /// Display name with number
  String get displayName {
    final fn = fullNumber;
    if (fn.isEmpty) return name;
    return '$fn - $name';
  }
  
  /// Difficulty label
  String? get difficultyLabel {
    if (difficulty == null) return null;
    switch (difficulty!) {
      case 1: return l10nWithoutContext.coreFlutterDifficultyEasy;
      case 2: return l10nWithoutContext.coreFlutterDifficultyMedium;
      case 3: return l10nWithoutContext.coreFlutterDifficultyHard;
      case 4: return l10nWithoutContext.coreFlutterDifficultyVeryHard;
      default: return null;
    }
  }
}