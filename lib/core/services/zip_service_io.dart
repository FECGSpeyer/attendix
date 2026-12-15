import 'dart:io';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../utils/share_origin.dart';
import 'downloads_folder.dart';

/// Where [saveZipFile] writes the file before sharing it, and how it hands
/// it to the share sheet; tests swap them.
@visibleForTesting
Future<Directory> Function() temporaryDirectoryLookup = getTemporaryDirectory;
@visibleForTesting
Future<void> Function(List<XFile> files, {String? text, Rect? sharePositionOrigin}) shareFiles =
    _shareFiles;

Future<void> _shareFiles(List<XFile> files, {String? text, Rect? sharePositionOrigin}) =>
    Share.shareXFiles(files, text: text, sharePositionOrigin: sharePositionOrigin);

/// Save and share a generated file on native platforms (iOS, Android; on
/// the desktop for generated files such as exports). [text] is the message next to the file (e.g. "Song-Dateien" for
/// the ZIP of a work); [sharePositionOrigin] anchors the iPad popover
/// (default: middle of the screen). [fileName] may come from the server: it
/// is cleaned ([downloadFileName]) and the file always lands directly in the
/// temporary folder ("../" or "C:\" in the name cannot leave it).
Future<void> saveZipFile(Uint8List data, String fileName, {String? text, Rect? sharePositionOrigin}) async {
  final tempDir = await temporaryDirectoryLookup();
  // A folder of its own: nothing someone else put into a shared temporary
  // folder (Linux: /tmp) under the same name is written into.
  final folder = await tempDir.createTemp('share_');
  final file = File(childPath(folder.path, shareFileName(fileName), separator: Platform.pathSeparator));
  await file.writeAsBytes(data);

  await shareFiles([XFile(file.path)], text: text, sharePositionOrigin: sharePositionOrigin ?? shareOriginFor());
}

/// Where [saveDownload] puts files on the Mac and on Windows; tests swap it for a folder of
/// their own.
@visibleForTesting
Future<Directory?> Function() downloadsDirectoryLookup = getDownloadsDirectory;

/// "Herunterladen" of Werk files. The Mac app writes the file straight into
/// "Downloads" (sandbox: `com.apple.security.files.downloads.read-write`),
/// the Windows app too (names as Windows allows them, the whole path below
/// [windowsMaxPath]); an existing file stays and the new one becomes
/// "Datei (1).pdf"; returns the path of the saved file. iOS and Android keep
/// the share sheet ([saveZipFile]) and return null.
///
/// Throws [DownloadsFolderException] when the file cannot be written.
Future<String?> saveDownload(Uint8List data, String fileName, {String? text, Rect? sharePositionOrigin}) async {
  final platform = defaultTargetPlatform;
  if (platform != TargetPlatform.macOS && platform != TargetPlatform.windows) {
    await saveZipFile(data, fileName, text: text, sharePositionOrigin: sharePositionOrigin);
    return null;
  }
  final windows = platform == TargetPlatform.windows;
  final Directory? folder;
  try {
    folder = await downloadsDirectoryLookup();
  } catch (e) {
    debugPrint('[saveDownload] $e');
    throw DownloadsFolderException(e);
  }
  if (folder == null) throw const DownloadsFolderException();
  var base = folder.path;
  if (!windows) {
    try {
      base = await folder.resolveSymbolicLinks();
    } catch (_) {
      // Keep the path as it is.
    }
    base = withoutSandboxContainer(base);
  }
  // Windows: "Im Ordner zeigen" checks the path against the same folder
  // (`revealInFolder`), so it stays as Windows gives it.
  final separator = Platform.pathSeparator;
  if (base.endsWith(separator)) base = base.substring(0, base.length - separator.length);
  final maxLength = windows ? windowsMaxPath - base.length - separator.length : null;
  try {
    // `exclusive` never replaces a file, also not one written in between.
    for (var n = 0; n < 1000; n++) {
      final name = downloadFileName(fileName, n, windows: windows, maxLength: maxLength);
      if (maxLength != null && name.length > maxLength) throw const DownloadsFolderException('path too long');
      final file = File(childPath(base, name, separator: separator));
      try {
        await file.create(exclusive: true);
      } on PathExistsException {
        continue;
      }
      try {
        await file.writeAsBytes(data, flush: true);
      } catch (_) {
        // No empty "Noten.pdf" left behind (disk full …).
        try {
          await file.delete();
        } catch (_) {}
        rethrow;
      }
      return file.path;
    }
  } on FileSystemException catch (e) {
    debugPrint('[saveDownload] $e');
    throw DownloadsFolderException(e);
  }
  throw const DownloadsFolderException('no free file name');
}
