import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

const _channel = MethodChannel('de.attendix/open_document');

/// Opens the local file [uri] in the app that edits it (a score in
/// Sibelius, a Word document in Word) and brings that app to the front, also
/// when the file is open there already (Mac app:
/// macos/Runner/MainFlutterWindow.swift, `DocumentOpener`). Windows: Explorer
/// hands the file (only inside "Downloads") to its standard app, which
/// brings an open document to the front itself; the plain path, not a
/// `file:` URL, so names with "ü" or "ß" arrive as they are. Without the Mac
/// channel (an older Mac build, other platforms) the file is handed over
/// with [launchUrl].
Future<bool> openDocumentInApp(Uri uri) async {
  if (!kIsWeb && uri.isScheme('file')) {
    if (defaultTargetPlatform == TargetPlatform.windows) return _openOnWindows(uri.toFilePath(windows: true));
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      try {
        final opened = await _channel.invokeMethod<bool>('open', {'path': uri.toFilePath()});
        if (opened != null) return opened;
      } on MissingPluginException {
        // Older Mac build: plain hand-over below.
      } on PlatformException catch (e) {
        debugPrint('[DocumentOpener] $e');
      }
    }
  }
  return launchUrl(uri);
}

/// How [revealInFolder] opens the folder when the Mac build has no
/// `reveal` yet; tests swap it.
@visibleForTesting
Future<bool> Function(Uri uri) revealFallbackLauncher = launchUrl;

/// Windows: starts a program without waiting for it; tests swap it.
@visibleForTesting
Future<void> Function(String executable, List<String> arguments) windowsProcessStarter = _startDetached;

/// Windows: whether a file exists, and the "Downloads" folder; tests swap them.
@visibleForTesting
Future<bool> Function(String path) windowsFileExists = _fileExists;
@visibleForTesting
Future<Directory?> Function() windowsDownloadsDirectory = getDownloadsDirectory;

Future<void> _startDetached(String executable, List<String> arguments) =>
    Process.start(executable, arguments, mode: ProcessStartMode.detached);

Future<bool> _fileExists(String path) => File(path).exists();

/// "Im Ordner zeigen" after a download (Mac and Windows app) or for a file kept in step
/// with Sibelius or Word (Mac and Windows app): a Finder or Explorer window
/// with the file at [path] selected, only for an existing file inside
/// "Downloads".
///
/// Mac: `DocumentOpener`, method `reveal`; without that channel (an older
/// Mac build) the folder of the file opens. Windows: `explorer /select,`
/// ([windowsRevealArguments]); for a name Explorer cannot take
/// ([windowsExplorerTakesPath]) only its folder opens. Elsewhere it does
/// nothing and returns false.
Future<bool> revealInFolder(String path) async {
  if (kIsWeb) return false;
  if (defaultTargetPlatform == TargetPlatform.windows) return _revealOnWindows(path);
  if (defaultTargetPlatform != TargetPlatform.macOS) return false;
  try {
    final shown = await _channel.invokeMethod<bool>('reveal', {'path': path});
    if (shown != null) return shown;
  } on MissingPluginException {
    // Older Mac build: open the folder below.
  } on PlatformException catch (e) {
    debugPrint('[DocumentOpener] $e');
    return false;
  }
  try {
    return await revealFallbackLauncher(Uri.file(path).resolve('.'));
  } catch (e) {
    debugPrint('[DocumentOpener] $e');
    return false;
  }
}

/// [path] with "\" only (Attendix joins paths with "/"; Explorer wants "\").
String windowsBackslashPath(String path) => path.replaceAll('/', r'\');

/// Whether [path] (Windows, "\" only) is an absolute local path inside
/// [folder]: a drive path (`C:\…`), no "." or ".." segment (nor one ending
/// in a dot or space), no NUL and none
/// of the characters a Windows name cannot hold (`"` would end the
/// argument for Explorer), compared without regard to case.
bool windowsPathInside(String path, String folder) {
  final drive = RegExp(r'^[A-Za-z]:\\');
  if (!drive.hasMatch(path) || !drive.hasMatch(folder)) return false;
  final segments = path.substring(3).split(r'\');
  // Also no segment ending in a dot or space (Windows drops those: ".. " is "..").
  if (segments.any((s) => s.isEmpty || s.endsWith('.') || s.endsWith(' ') || s.contains(RegExp(r'[\x00-\x1f<>:"|?*]')))) {
    return false;
  }
  final root = folder.replaceFirst(RegExp(r'\\+$'), '');
  return path.toLowerCase().startsWith('${root.toLowerCase()}\\');
}

/// The arguments of `explorer.exe` that open the folder of [path] with the
/// file selected: `/select,` and the path as its own argument. Dart quotes
/// an argument with spaces, so Explorer gets `/select, "C:\…\Partitur.sib"`
/// (a path in "Attendix Noten" always has a space).
List<String> windowsRevealArguments(String path) => ['/select,', path];

/// Whether Explorer takes [path] as one path, exactly as it is: it cuts an
/// unquoted argument at a comma (Dart quotes only one with a space:
/// "Violine_1,2.pdf" would become "Violine_1" and "2.pdf") and replaces
/// "%NAME%" with an environment variable ("%USERPROFILE%.pdf").
bool windowsExplorerTakesPath(String path) => !path.contains('%') && (!path.contains(',') || path.contains(' '));
/// Explorer by its full path (a program name alone is looked up in the
/// app's and the current folder first).
String windowsExplorer() => '${Platform.environment['SystemRoot'] ?? r'C:\Windows'}\\explorer.exe';

/// [path] ("\" only) when it is an existing file inside "Downloads" that
/// Explorer can be handed, else null.
Future<String?> _windowsDownload(String path) async {
  final file = windowsBackslashPath(path);
  final downloads = await windowsDownloadsDirectory();
  if (downloads == null) return null;
  if (!windowsPathInside(file, windowsBackslashPath(downloads.path))) return null;
  if (!await windowsFileExists(file)) return null;
  return file;
}

Future<bool> _revealOnWindows(String path) async {
  try {
    final file = await _windowsDownload(path);
    if (file == null) return false;
    // Explorer ends with exit code 1 also when it worked: not looked at.
    if (windowsExplorerTakesPath(file)) {
      await windowsProcessStarter(windowsExplorer(), windowsRevealArguments(file));
      return true;
    }
    // A name Explorer would read differently ("a,b.pdf", "%TEMP%.pdf"):
    // its folder opens, without the file selected.
    final folder = windowsRevealFolder(file);
    if (folder == null) return false;
    await windowsProcessStarter(windowsExplorer(), [folder]);
    return true;
  } catch (e) {
    debugPrint('[DocumentOpener] $e');
    return false;
  }
}

/// The folder of [file] ("\" only) as Explorer takes it ("D:\" for a file
/// at a drive root), or null when Explorer would read the folder
/// differently too ([windowsExplorerTakesPath]).
String? windowsRevealFolder(String file) {
  final cut = file.lastIndexOf(r'\');
  if (cut < 2) return null;
  final folder = cut == 2 ? file.substring(0, 3) : file.substring(0, cut);
  return windowsExplorerTakesPath(folder) ? folder : null;
}

/// Whether Explorer may open [path] in its app: only a score or a Word
/// document (Explorer runs an ".exe", ".bat", ".lnk" … it is handed).
bool windowsOpenableDocument(String path) {
  final name = path.toLowerCase();
  return name.endsWith('.sib') || name.endsWith('.docx');
}

Future<bool> _openOnWindows(String path) async {
  try {
    if (!windowsOpenableDocument(path)) return false;
    final file = await _windowsDownload(path);
    // Checked again on the path Explorer gets, which it must read as it is.
    if (file == null || !windowsOpenableDocument(file) || !windowsExplorerTakesPath(file)) return false;
    await windowsProcessStarter(windowsExplorer(), [file]);
    return true;
  } catch (e) {
    debugPrint('[DocumentOpener] $e');
    return false;
  }
}
