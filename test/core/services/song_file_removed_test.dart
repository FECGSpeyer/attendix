import 'package:attendix/core/services/song_file_removed.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _file(String name) => {
  'storageName': '${name}_x',
  'fileName': '$name.pdf',
  'fileType': 'application/pdf',
  'url': 'https://x/songs/1/2/${name}_x',
  'instrumentId': 3,
};

void main() {
  final t0 = DateTime.utc(2026, 12, 1, 12);

  group('addRemovedFiles', () {
    test('keeps a deleted file and drops entries older than 30 days', () {
      final old = RemovedSongFile(file: _file('alt'), removedAt: t0.subtract(const Duration(days: 31)), reason: RemovedFileReason.deleted);
      final change = addRemovedFiles(
        current: [old],
        removed: [_file('viola')],
        reason: RemovedFileReason.deleted,
        now: t0,
        files: const [],
      );
      expect(change.entries.map((e) => e.file['fileName']), ['viola.pdf']);
      expect(change.objectsToRemove, {'alt_x'});
    });

    test('Sibelius saves of one session keep only the state before it', () {
      final first = addRemovedFiles(
        current: const [],
        removed: [_file('s0')],
        reason: RemovedFileReason.sibelius,
        now: t0,
        files: [_file('s1')],
        replacedBy: _file('s1')['url'] as String,
      );
      final second = addRemovedFiles(
        current: first.entries,
        removed: [_file('s1')],
        reason: RemovedFileReason.sibelius,
        now: t0.add(const Duration(minutes: 10)),
        files: [_file('s2')],
        replacedBy: _file('s2')['url'] as String,
      );
      expect(second.entries, hasLength(1));
      expect(second.entries.single.file['fileName'], 's0.pdf');
      expect(second.entries.single.replacedBy, _file('s2')['url']);
      expect(second.objectsToRemove, {'s1_x'});

      final later = addRemovedFiles(
        current: second.entries,
        removed: [_file('s2')],
        reason: RemovedFileReason.sibelius,
        now: t0.add(const Duration(minutes: 50)),
        files: [_file('s3')],
        replacedBy: _file('s3')['url'] as String,
      );
      expect(later.entries, hasLength(2));
      expect(later.objectsToRemove, isEmpty);
    });

    test('round trip through JSON', () {
      final change = addRemovedFiles(
        current: const [],
        removed: [_file('viola')],
        reason: RemovedFileReason.replaced,
        now: t0,
        files: const [],
        replacedBy: 'u',
        fromSibelius: true,
      );
      final back = readRemovedFiles(change.toJson()).single;
      expect(back.reason, RemovedFileReason.replaced);
      expect(back.replacedBy, 'u');
      expect(back.fromSibelius, isTrue);
      expect(back.removedAt, t0);
    });
  });

  test('restoring a replaced file swaps it with the current one', () {
    final entry = RemovedSongFile(
      file: _file('alt'),
      removedAt: t0,
      reason: RemovedFileReason.replaced,
      replacedBy: _file('neu')['url'] as String,
    );
    final result = restoreRemovedFile(files: [_file('neu'), _file('horn')], removed: [entry], entry: entry, now: t0);
    expect(result.files.map((f) => f['fileName']), ['alt.pdf', 'horn.pdf']);
    expect(result.removed.single.file['fileName'], 'neu.pdf');
    expect(result.removed.single.replacedBy, _file('alt')['url']);
  });

  test('a deleted file comes back at the end and is no longer listed', () {
    final entry = RemovedSongFile(file: _file('horn'), removedAt: t0, reason: RemovedFileReason.deleted);
    final result = restoreRemovedFile(files: [_file('viola')], removed: [entry], entry: entry, now: t0);
    expect(result.files.map((f) => f['fileName']), ['viola.pdf', 'horn.pdf']);
    expect(restorableFiles([entry], result.files, t0), isEmpty);
  });
}
