part of 'song_file_service.dart';

/// "Dateien wiederherstellen": replaced and deleted files of a Werk.
mixin _SongFileRemovedMixin on _SongFileServiceCore {
  /// The Werk's replaced and deleted files that can still be brought back,
  /// newest first (empty while `songs.removed_files` is missing).
  Future<List<RemovedSongFile>> loadRemovedFiles(int songId) async {
    final tenantId = _tenantId;
    if (tenantId == null) return const [];
    final song = await _selectSong(tenantId, songId, 'files');
    if (song == null) return const [];
    return restorableFiles(
      readRemovedFiles(song['removed_files']),
      (song['files'] as List?) ?? const [],
      DateTime.now().toUtc(),
    );
  }

  /// Brings [entry] back (see [restoreRemovedFile]). False when it is gone
  /// meanwhile (restored elsewhere or expired).
  Future<bool> restoreFile({
    required int songId,
    required RemovedSongFile entry,
    int? mainGroupId,
  }) =>
      _SongFileServiceCore._locked(
        _tenantId,
        songId,
        () => _restoreFile(songId: songId, entry: entry, mainGroupId: mainGroupId),
      );

  Future<bool> _restoreFile({
    required int songId,
    required RemovedSongFile entry,
    int? mainGroupId,
  }) async {
    DemoGuard.checkCurrent('updateSongFile'); // DEMO_GUARD
    final tenantId = _tenantId;
    if (tenantId == null) {
      throw Exception(l10nWithoutContext.coreFlutterNoTenantSelected);
    }
    final song = await _selectSong(tenantId, songId, 'files');
    if (song == null) throw const SongNotFoundException();
    final files = [for (final f in (song['files'] as List?) ?? const []) songFileJson(f)];
    final now = DateTime.now().toUtc();
    final current = readRemovedFiles(song['removed_files']);
    final found = restorableFiles(current, files, now).where((e) => e.url == entry.url).firstOrNull;
    if (found == null) return false;

    final restored = restoreRemovedFile(files: files, removed: current, entry: found, now: now);
    final change = addRemovedFiles(
      current: restored.removed,
      removed: const [],
      reason: RemovedFileReason.replaced,
      now: now,
      files: restored.files,
    );
    final written = await _updateSong(
      tenantId,
      songId,
      {
        'files': restored.files,
        'instrument_ids': SongFileService.instrumentIdsFromFiles(restored.files, mainGroupId: mainGroupId),
      },
      removed: change,
    );
    if (written.rows.isEmpty) throw const SongNotFoundException();
    if (written.removedStored) await _removeObjects(tenantId, songId, change.objectsToRemove);
    return true;
  }
}
