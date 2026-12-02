import '../../data/models/song/song.dart';

/// Why a file left a Werk's files ("Dateien wiederherstellen").
enum RemovedFileReason {
  /// Saved again in Sibelius (score) on the Mac.
  sibelius,

  /// Replaced by another file ("Durch neue Version ersetzen …", upload with
  /// "Ersetzt", "Neue Stimmen aus Sibelius").
  replaced,

  /// Deleted.
  deleted,
}

/// How long a replaced or deleted file can be brought back.
const removedFileKeep = Duration(days: 30);

/// Saves in Sibelius closer together than this are one session: only the
/// state before the session is kept.
const sibeliusSessionGap = Duration(minutes: 30);

/// A replaced or deleted file of a Werk, kept for [removedFileKeep]
/// (`songs.removed_files`, newest first). Its storage object stays where it
/// was; [replacedBy] is the URL of the file that took its place.
class RemovedSongFile {
  const RemovedSongFile({
    required this.file,
    required this.removedAt,
    required this.reason,
    this.replacedBy,
    this.fromSibelius = false,
  });

  /// The entry as it was in `songs.files` (Ionic keys).
  final Map<String, dynamic> file;
  final DateTime removedAt;
  final RemovedFileReason reason;
  final String? replacedBy;

  /// Replaced by parts exported from Sibelius ("ersetzt aus Sibelius").
  final bool fromSibelius;

  String get url => (file['url'] as String?) ?? '';

  /// Storage object of the file (very old uploads: their file name).
  String? get storageObject {
    final s = file['storageName'];
    if (s is String && s.isNotEmpty) return s;
    final n = file['fileName'];
    return n is String && n.isNotEmpty ? n : null;
  }

  SongFile get songFile => SongFile.fromJson({
    'fileName': '',
    'fileType': '',
    'url': '',
    ...file,
  });

  DateTime expiresAt() => removedAt.add(removedFileKeep);

  bool expired(DateTime now) => !now.isBefore(expiresAt());

  /// Null for an entry that cannot be read (it is dropped).
  static RemovedSongFile? fromJson(dynamic json) {
    if (json is! Map) return null;
    final file = json['file'];
    final at = DateTime.tryParse('${json['removedAt']}');
    if (file is! Map || at == null || file['url'] is! String) return null;
    return RemovedSongFile(
      file: Map<String, dynamic>.from(file),
      removedAt: at.toUtc(),
      reason: RemovedFileReason.values.where((r) => r.name == json['reason']).firstOrNull ?? RemovedFileReason.deleted,
      replacedBy: json['replacedBy'] as String?,
      fromSibelius: json['fromSibelius'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'file': file,
    'removedAt': removedAt.toUtc().toIso8601String(),
    'reason': reason.name,
    if (replacedBy != null) 'replacedBy': replacedBy,
    if (fromSibelius) 'fromSibelius': true,
  };

  RemovedSongFile copyWith({DateTime? removedAt, String? replacedBy}) => RemovedSongFile(
    file: file,
    removedAt: removedAt ?? this.removedAt,
    reason: reason,
    replacedBy: replacedBy ?? this.replacedBy,
    fromSibelius: fromSibelius,
  );
}

/// The readable entries of `songs.removed_files`.
List<RemovedSongFile> readRemovedFiles(dynamic json) => [
  for (final e in (json is List ? json : const []))
    if (RemovedSongFile.fromJson(e) case final entry?) entry,
];

/// The new `removed_files` list after files left the Werk, and the storage
/// objects that are free now (expired entries, and a Sibelius save of the
/// same session that is not kept).
class RemovedFilesChange {
  const RemovedFilesChange(this.entries, this.objectsToRemove);

  final List<RemovedSongFile> entries;
  final Set<String> objectsToRemove;

  List<Map<String, dynamic>> toJson() => [for (final e in entries) e.toJson()];
}

/// Puts [removed] (entries of `songs.files`) in front of [current] and drops
/// what is older than [removedFileKeep]. A Sibelius save that follows another
/// save of the same file within [sibeliusSessionGap] keeps only the state
/// before the session: the in-between save is let go. Objects still used by
/// [files] (the Werk's files after the change) or by a kept entry are never
/// listed for removal.
RemovedFilesChange addRemovedFiles({
  required List<RemovedSongFile> current,
  required List<Map<String, dynamic>> removed,
  required RemovedFileReason reason,
  required DateTime now,
  required List<dynamic> files,
  String? replacedBy,
  bool fromSibelius = false,
}) {
  final entries = [...current];
  final drop = <String>{};
  for (final file in removed) {
    final url = (file['url'] as String?) ?? '';
    final session =
        reason == RemovedFileReason.sibelius
            ? entries.indexWhere(
              (e) =>
                  e.reason == RemovedFileReason.sibelius &&
                  e.replacedBy == url &&
                  now.difference(e.removedAt) < sibeliusSessionGap,
            )
            : -1;
    if (session >= 0) {
      final object = RemovedSongFile(file: file, removedAt: now, reason: reason).storageObject;
      if (object != null) drop.add(object);
      entries[session] = entries[session].copyWith(removedAt: now, replacedBy: replacedBy);
      continue;
    }
    entries.add(
      RemovedSongFile(
        file: Map<String, dynamic>.from(file),
        removedAt: now,
        reason: reason,
        replacedBy: replacedBy,
        fromSibelius: fromSibelius,
      ),
    );
  }
  for (final e in entries.where((e) => e.expired(now))) {
    final object = e.storageObject;
    if (object != null) drop.add(object);
  }
  final kept = entries.where((e) => !e.expired(now)).toList()..sort((a, b) => b.removedAt.compareTo(a.removedAt));
  drop.removeAll(usedStorageObjects(files, kept));
  return RemovedFilesChange(kept, drop);
}

/// Storage objects that [files] and [entries] still point to.
Set<String> usedStorageObjects(List<dynamic> files, List<RemovedSongFile> entries) => {
  for (final f in files)
    if (f is Map)
      if (RemovedSongFile(file: Map<String, dynamic>.from(f), removedAt: DateTime(0), reason: RemovedFileReason.deleted).storageObject
          case final object?)
        object,
  for (final e in entries)
    if (e.storageObject case final object?) object,
};

/// What "Dateien wiederherstellen" shows: entries not yet expired whose file
/// is not one of the Werk's files again, newest first.
List<RemovedSongFile> restorableFiles(List<RemovedSongFile> entries, List<dynamic> files, DateTime now) {
  final live = {for (final f in files) if (f is Map) f['url']};
  return [
    for (final e in entries)
      if (!e.expired(now) && !live.contains(e.url)) e,
  ]..sort((a, b) => b.removedAt.compareTo(a.removedAt));
}

/// The Werk's files and `removed_files` after [entry] is brought back. A
/// replaced file takes the place of the file that replaced it (which is kept
/// in its stead, so this can be taken back); otherwise it is added at the end.
({List<Map<String, dynamic>> files, List<RemovedSongFile> removed}) restoreRemovedFile({
  required List<Map<String, dynamic>> files,
  required List<RemovedSongFile> removed,
  required RemovedSongFile entry,
  required DateTime now,
}) {
  final rest = [for (final e in removed) if (e.url != entry.url) e];
  final next = [...files];
  final target = entry.replacedBy == null ? -1 : next.indexWhere((f) => f['url'] == entry.replacedBy);
  if (target >= 0) {
    final current = next[target];
    next[target] = Map<String, dynamic>.from(entry.file);
    rest.insert(
      0,
      RemovedSongFile(file: current, removedAt: now, reason: RemovedFileReason.replaced, replacedBy: entry.url),
    );
  } else {
    next.add(Map<String, dynamic>.from(entry.file));
  }
  return (files: next, removed: rest);
}
