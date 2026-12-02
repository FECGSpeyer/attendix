import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/song_file_removed.dart';
import '../../../core/services/song_file_service.dart';

/// Replaced and deleted files of a Werk that can still be brought back
/// ("Dateien wiederherstellen" in the Werk's "•••"), newest first.
final rdRemovedFilesProvider = FutureProvider.autoDispose.family<List<RemovedSongFile>, int>((ref, songId) async {
  final service = await ref.watch(readySongFileServiceProvider.future);
  return service.loadRemovedFiles(songId);
});
