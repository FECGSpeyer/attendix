import 'dart:typed_data';

/// Non-web build: no browser window.
bool isStandaloneWebApp() => false;

bool openInNewTab(String url) => false;

bool downloadBytesInBrowser(Uint8List bytes, String fileName) => false;

void setUnloadWarning(Object owner, bool unsaved) {}

Future<bool?> shareUrlInBrowser(String url, {String? title}) async => null;

Future<void> printPdfInBrowser(Uint8List bytes, {Duration timeout = const Duration(seconds: 20)}) =>
    Future.error(UnsupportedError('printPdfInBrowser: no browser'));
