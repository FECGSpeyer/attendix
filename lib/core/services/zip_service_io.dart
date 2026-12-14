import 'dart:io';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../utils/share_origin.dart';
import 'downloads_folder.dart';

/// Save and share a generated file on native platforms (iOS, Android,
/// macOS). [text] is the message next to the file (e.g. "Song-Dateien" for
/// the ZIP of a work); [sharePositionOrigin] anchors the iPad popover
/// (default: middle of the screen).
Future<void> saveZipFile(Uint8List data, String fileName, {String? text, Rect? sharePositionOrigin}) async {
  final tempDir = await getTemporaryDirectory();
  final file = File('${tempDir.path}/$fileName');
  await file.writeAsBytes(data);

  await Share.shareXFiles([XFile(file.path)], text: text, sharePositionOrigin: sharePositionOrigin ?? shareOriginFor());
}

/// Where [saveDownload] puts files on the Mac; tests swap it for a folder of
/// their own.
@visibleForTesting
Future<Directory?> Function() downloadsDirectoryLookup = getDownloadsDirectory;

/// "Herunterladen" of Werk files. The Mac app writes the file straight into
/// "Downloads" (sandbox: `com.apple.security.files.downloads.read-write`),
/// an existing file stays and the new one becomes "Datei (1).pdf"; returns
/// the path of the saved file. iOS and Android keep the share sheet
/// ([saveZipFile]) and return null.
///
/// Throws [DownloadsFolderException] when the file cannot be written.
Future<String?> saveDownload(Uint8List data, String fileName, {String? text, Rect? sharePositionOrigin}) async {
  if (defaultTargetPlatform != TargetPlatform.macOS) {
    await saveZipFile(data, fileName, text: text, sharePositionOrigin: sharePositionOrigin);
    return null;
  }
  final Directory? folder;
  try {
    folder = await downloadsDirectoryLookup();
  } catch (e) {
    debugPrint('[saveDownload] $e');
    throw DownloadsFolderException(e);
  }
  if (folder == null) throw const DownloadsFolderException();
  var base = folder.path;
  try {
    base = await folder.resolveSymbolicLinks();
  } catch (_) {
    // Keep the path as it is.
  }
  base = withoutSandboxContainer(base);
  try {
    // `exclusive` never replaces a file, also not one written in between.
    for (var n = 0; n < 1000; n++) {
      final file = File('$base${Platform.pathSeparator}${downloadFileName(fileName, n)}');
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
