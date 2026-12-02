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
