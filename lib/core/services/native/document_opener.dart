import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

const _channel = MethodChannel('de.attendix/open_document');

/// Opens the local file [uri] in the app that edits it (Mac app: a score in
/// Sibelius, a Word document in Word) and brings that app to the front, also
/// when the file is open there already (macos/Runner/MainFlutterWindow.swift,
/// `DocumentOpener`). Without that channel (other platforms, an older Mac
/// build, tests) the file is handed over with [launchUrl].
Future<bool> openDocumentInApp(Uri uri) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS && uri.isScheme('file')) {
    try {
      final opened = await _channel.invokeMethod<bool>('open', {'path': uri.toFilePath()});
      if (opened != null) return opened;
    } on MissingPluginException {
      // Older Mac build: plain hand-over below.
    } on PlatformException catch (e) {
      debugPrint('[DocumentOpener] $e');
    }
  }
  return launchUrl(uri);
}

/// How [revealInFinder] opens the folder when the Mac build has no
/// `reveal` yet; tests swap it.
@visibleForTesting
Future<bool> Function(Uri uri) revealFallbackLauncher = launchUrl;

/// "Im Ordner zeigen" after a download in the Mac app: opens a Finder window
/// with the file at [path] selected (`DocumentOpener`, method `reveal`; it
/// only shows files inside "Downloads"). Without that channel (an older Mac
/// build) the folder of the file opens. Off the Mac it does nothing and
/// returns false.
Future<bool> revealInFinder(String path) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.macOS) return false;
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
