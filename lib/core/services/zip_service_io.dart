import 'dart:io';
import 'dart:math' as math;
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
  await _removeOldShareFolders(tempDir);
  // A folder of its own: nothing someone else put into a shared temporary
  // folder (Linux: /tmp) under the same name is written into.
  final folder = await tempDir.createTemp(_shareFolderPrefix);
  final separator = Platform.pathSeparator;
  final windows = defaultTargetPlatform == TargetPlatform.windows;
  // Windows: the whole path below [windowsMaxPath].
  final maxLength = windows ? math.min(windowsShareMaxLength, windowsMaxPath - folder.path.length - separator.length) : null;
  if (maxLength != null && maxLength < 8) throw const DownloadsFolderException('path too long');
  final name = downloadFileName(fileName, 0, windows: windows, maxLength: maxLength);
  final file = File(childPath(folder.path, name, separator: separator));
  await file.writeAsBytes(data);

  await shareFiles([XFile(file.path)], text: text, sharePositionOrigin: sharePositionOrigin ?? shareOriginFor());
}

const _shareFolderPrefix = 'attendix_share_';

/// How long a shared file stays in the temporary folder: the app that got
/// it (Mail, WhatsApp …) may read it a while after the share sheet closed.
/// Tests shorten it.
@visibleForTesting
Duration shareFolderMaxAge = const Duration(hours: 1);

/// Removes the folders of earlier shares ([saveZipFile]) older than
/// [shareFolderMaxAge]; never fails.
Future<void> _removeOldShareFolders(Directory tempDir) async {
  try {
    final now = DateTime.now();
    await for (final entry in tempDir.list(followLinks: false)) {
      if (entry is! Directory) continue;
      final name = entry.path.substring(entry.path.lastIndexOf(Platform.pathSeparator) + 1);
      if (!name.startsWith(_shareFolderPrefix)) continue;
      try {
        if (now.difference((await entry.stat()).modified) > shareFolderMaxAge) {
          await entry.delete(recursive: true);
        }
      } catch (_) {
        // In use or gone already: next time.
      }
    }
  } catch (e) {
    debugPrint('[saveZipFile] cleanup: $e');
  }
}

/// Windows: marks [path] as downloaded from the internet (Mark of the Web,
/// the `Zone.Identifier` stream with `ZoneId=3`), so SmartScreen and Office
/// ask before opening it, as for a browser download; tests swap it.
@visibleForTesting
Future<void> Function(String path) markOfTheWebWriter = _writeMarkOfTheWeb;

Future<void> _writeMarkOfTheWeb(String path) async {
  // Only NTFS has the stream; elsewhere (tests on Linux) "x.pdf:Zone.Identifier" would be a file.
  if (!Platform.isWindows) return;
  await File('$path:Zone.Identifier').writeAsString('[ZoneTransfer]\r\nZoneId=3\r\n', flush: true);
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
/// Windows: only file types Attendix uses ([windowsAllowedDownloadType],
/// else [BlockedFileTypeException]), marked as downloaded from the
/// internet ([markOfTheWebWriter]).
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
      // Explorer would run or follow it ("Im Ordner zeigen", double-click).
      if (windows && !windowsAllowedDownloadType(name)) throw BlockedFileTypeException(name);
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
      if (windows) {
        try {
          await markOfTheWebWriter(file.path);
        } catch (e) {
          // FAT32 or exFAT have no streams: the file stays, unmarked.
          debugPrint('[saveDownload] Mark of the Web: $e');
        }
      }
      return file.path;
    }
  } on FileSystemException catch (e) {
    debugPrint('[saveDownload] $e');
    throw DownloadsFolderException(e);
  }
  throw const DownloadsFolderException('no free file name');
}
