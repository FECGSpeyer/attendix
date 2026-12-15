import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../data/models/song/song.dart';
import 'downloads_folder.dart';
import 'zip_service_stub.dart'
    if (dart.library.io) 'zip_service_io.dart'
    if (dart.library.js_interop) 'zip_service_web.dart' as platform;
import '../../l10n/l10n.dart';

/// No archive was shared because some of its selected files could not load.
/// Keep their names so callers can show the complete failure without turning
/// a long list into a generic technical-error message.
class ZipDownloadException implements Exception {
  ZipDownloadException(Iterable<String> fileNames)
      : failedFileNames = List<String>.unmodifiable(fileNames);

  final List<String> failedFileNames;

  String message([AppLocalizations? l10n]) {
    final t = l10n ?? l10nWithoutContext;
    return '${t.coreFlutterZipFailed}. ${t.songsFlutterFileDownloadFailed(failedFileNames.join(', '))}';
  }

  @override
  String toString() => message();
}

/// Service for creating and sharing ZIP archives
class ZipService {
  /// The bytes of [files] in order (4 at a time), null for a file that
  /// fails to load; [onProgress] counts the finished downloads. For sharing
  /// several files one by one ("Teilen" of a selection).
  Future<List<Uint8List?>> loadAll(List<SongFile> files, {void Function(int done, int total)? onProgress}) =>
      downloadAll(files, onProgress: onProgress);

  /// Download all song files as a ZIP archive. [onProgress] is told how
  /// many download attempts have finished (for a "3 von 19" hint);
  /// [onPacked] runs right before the share sheet (or download) opens.
  /// Returns where the Mac or Windows app saved the ZIP ("Downloads"), else null.
  Future<String?> downloadSongFilesAsZip({
    required List<SongFile> files,
    required String songName,
    void Function(int done, int total)? onProgress,
    VoidCallback? onPacked,
  }) async {
    if (files.isEmpty) {
      throw Exception(l10nWithoutContext.coreFlutterNoFilesToDownload);
    }

    final bodies = await downloadAll(files, onProgress: onProgress);
    final failed = [
      for (var i = 0; i < files.length; i++)
        if (bodies[i] == null) files[i].fileName,
    ];
    if (failed.isNotEmpty) throw ZipDownloadException(failed);

    // Add in the order of the list (equal names get " (2)" etc.), with
    // names Windows can unpack too ("Wer?.pdf", "CON.pdf", "Lied."). Stored
    // without compression: PDFs and MP3s hardly shrink, and deflating them
    // only blocks the UI.
    final archive = Archive();
    final names = archiveEntryNames([for (final f in files) f.fileName]);
    for (var i = 0; i < files.length; i++) {
      final bytes = bodies[i]!;
      archive.addFile(ArchiveFile.noCompress(names[i], bytes.length, bytes));
    }

    // Encode to ZIP
    final zipData = ZipEncoder().encode(archive, level: DeflateLevel.none);

    // Generate safe filename
    final safeName = sanitizeFileName(songName);
    final fileName = '${safeName}_files.zip';

    onPacked?.call();

    // Use platform-specific implementation
    return platform.saveDownload(Uint8List.fromList(zipData), fileName, text: l10nWithoutContext.coreFlutterSongFiles);
  }

  /// Loads [files] a few at a time instead of one after another; a file
  /// that fails to load is null.
  @visibleForTesting
  static Future<List<Uint8List?>> downloadAll(
    List<SongFile> files, {
    void Function(int done, int total)? onProgress,
    Future<Uint8List?> Function(String url)? load,
    int parallel = 4,
  }) async {
    final get = load ?? _load;
    final result = List<Uint8List?>.filled(files.length, null);
    var next = 0;
    var done = 0;
    onProgress?.call(0, files.length);
    Future<void> worker() async {
      while (next < files.length) {
        final i = next++;
        try {
          if (files[i].url.isNotEmpty) result[i] = await get(files[i].url);
        } catch (e) {
          // The caller rejects the archive when any member is null.
          debugPrint('Failed to download ${files[i].fileName}: $e');
        }
        onProgress?.call(++done, files.length);
      }
    }

    await Future.wait([for (var w = 0; w < parallel && w < files.length; w++) worker()]);
    return result;
  }

  static Future<Uint8List?> _load(String url) async {
    final response = await http.get(Uri.parse(url));
    return response.statusCode == 200 ? response.bodyBytes : null;
  }

  /// The names of the ZIP entries for [fileNames], in order: cleaned with
  /// the Windows rules (the ZIP is unpacked on any computer), equal ones
  /// with " (2)" ([uniqueArchiveName]).
  @visibleForTesting
  static List<String> archiveEntryNames(List<String> fileNames) {
    final used = <String>{};
    return [for (final name in fileNames) uniqueArchiveName(name, used, windows: true)];
  }

  /// [name] cleaned like a file in "Downloads" ([downloadFileName]: no
  /// folders, NUL, control or direction characters, leading dots), or
  /// "name (2).ext", "name (3).ext" … when [used] has it; the returned name
  /// is added to [used]. [windows]: also with the Windows naming rules
  /// (the entries of a ZIP, the files shared one by one in the Windows
  /// app); [maxLength]: the whole name at most that long, " (12)" included.
  static String uniqueArchiveName(String name, Set<String> used, {bool windows = false, int? maxLength}) {
    // Room for " (nn)" a duplicate gets.
    final clean = downloadFileName(name, 0, windows: windows, maxLength: maxLength == null ? null : maxLength - 6);
    var result = clean;
    final dot = fileExtensionStart(clean);
    final base = dot < 0 ? clean : clean.substring(0, dot);
    final ext = dot < 0 ? '' : clean.substring(dot);
    for (var n = 2; used.contains(result.toLowerCase()); n++) {
      result = '$base ($n)$ext';
    }
    used.add(result.toLowerCase());
    return result;
  }

  /// [name] as a file name on every platform: no NUL, control or direction
  /// characters, no leading dots, no `<>:"/\\|?*`, spaces as `_`, at most
  /// [maxFileStemBytes] UTF-8 bytes; "songs" when nothing is left.
  @visibleForTesting
  static String sanitizeFileName(String name) {
    final safe = stripUnsafeNameChars(
      name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_').replaceAll(RegExp(r'\s+'), '_').replaceAll(RegExp(r'_+'), '_'),
    );
    final short = truncateUtf8(safe, maxFileStemBytes);
    return short.isEmpty ? 'songs' : short;
  }
}

/// Provider for ZipService
final zipServiceProvider = Provider<ZipService>((ref) {
  return ZipService();
});
