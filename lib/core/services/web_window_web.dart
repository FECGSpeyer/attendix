import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

@JS('window.navigator.standalone')
external bool? get _navigatorStandalone;

bool isStandaloneWebApp() {
  try {
    if (_navigatorStandalone == true) return true;
  } catch (_) {}
  try {
    for (final mode in const ['standalone', 'fullscreen', 'minimal-ui']) {
      if (web.window.matchMedia('(display-mode: $mode)').matches) return true;
    }
  } catch (_) {}
  return false;
}

void _clickLink(String url, {String? download}) {
  final link = web.document.createElement('a') as web.HTMLAnchorElement;
  link.href = url;
  if (download != null) {
    link.download = download;
  } else {
    link.target = '_blank';
    link.rel = 'noopener noreferrer';
  }
  link.style.display = 'none';
  web.document.body?.appendChild(link);
  link.click();
  link.remove();
}

bool openInNewTab(String url) {
  if (!isStandaloneWebApp()) {
    try {
      final opened = web.window.open(url, '_blank');
      if (opened != null) {
        try {
          opened.opener = null;
        } catch (_) {}
        return true;
      }
    } catch (_) {}
  }
  _clickLink(url);
  return true;
}

bool downloadBytesInBrowser(Uint8List bytes, String fileName) {
  final blob = web.Blob([bytes.toJS].toJS);
  final url = web.URL.createObjectURL(blob);
  _clickLink(url, download: fileName);
  Future.delayed(
      const Duration(seconds: 1), () => web.URL.revokeObjectURL(url));
  return true;
}

/// The iframe and blob URL of the last print, removed by [_endPrint].
web.HTMLIFrameElement? _printFrame;
String? _printUrl;

/// Removes the print iframe and frees its blob URL; only when [frame] is
/// still the current one (a newer print has its own).
void _endPrint(web.HTMLIFrameElement frame) {
  if (!identical(_printFrame, frame)) return;
  _printFrame = null;
  frame.remove();
  final url = _printUrl;
  _printUrl = null;
  if (url != null) web.URL.revokeObjectURL(url);
}

Future<void> printPdfInBrowser(
  Uint8List bytes, {
  Duration timeout = const Duration(seconds: 20),
}) {
  final previous = _printFrame;
  if (previous != null) _endPrint(previous);

  // The Blob copies the bytes: the caller's list stays usable.
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: 'application/pdf'));
  final url = web.URL.createObjectURL(blob);
  final frame = web.document.createElement('iframe') as web.HTMLIFrameElement;
  _printFrame = frame;
  _printUrl = url;
  // Invisible but laid out (Firefox prints nothing from a frame without
  // size), and no hit target above the app.
  frame.style.cssText =
      'position: fixed; right: 0; bottom: 0; width: 1px; height: 100px; opacity: 0; '
      'border: 0; margin: 0; padding: 0; pointer-events: none;';
  frame.setAttribute('aria-hidden', 'true');
  frame.tabIndex = -1;

  final completer = Completer<void>();
  late final Timer timer;

  void fail(Object error) {
    if (completer.isCompleted) return;
    timer.cancel();
    _endPrint(frame);
    completer.completeError(error);
  }

  void openInTabInstead(Object error) {
    // The tab still needs the blob URL: drop only the frame now.
    if (identical(_printFrame, frame)) {
      _printFrame = null;
      _printUrl = null;
      frame.remove();
    }
    try {
      openInNewTab(url);
    } catch (_) {
      web.URL.revokeObjectURL(url);
      completer.completeError(error);
      return;
    }
    Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
    completer.complete();
  }

  void printFrame() {
    if (completer.isCompleted) return;
    try {
      final window = frame.contentWindow;
      if (window == null) throw StateError('print frame has no window');
      window.focus();
      final watch = Stopwatch()..start();
      window.print();
      watch.stop();
      completer.complete();
      if (watch.elapsed > const Duration(seconds: 1)) {
        // print() waited for the dialog (Chrome, Firefox): done.
        _endPrint(frame);
      } else {
        // The dialog may still be open (Safari): tidy up after it, at the
        // latest with the next print or after a few minutes.
        late final JSFunction afterPrint;
        afterPrint = ((web.Event _) {
          web.window.removeEventListener('afterprint', afterPrint);
          _endPrint(frame);
        }).toJS;
        web.window.addEventListener('afterprint', afterPrint);
        Timer(const Duration(minutes: 5), () => _endPrint(frame));
      }
    } catch (e) {
      openInTabInstead(e);
    }
  }

  final userAgent = web.window.navigator.userAgent;
  final isSafari = userAgent.contains('Safari') && !userAgent.contains('Chrome');
  frame.addEventListener(
    'load',
    ((web.Event _) {
      timer.cancel();
      // Safari shows a blank page when printing right after load.
      Timer(Duration(milliseconds: isSafari ? 500 : 0), printFrame);
    }).toJS,
  );
  frame.addEventListener(
    'error',
    ((web.Event _) => fail(StateError('print frame failed to load'))).toJS,
  );
  timer = Timer(timeout, () => fail(TimeoutException('print frame did not load', timeout)));

  frame.src = url;
  final body = web.document.body;
  if (body == null) {
    fail(StateError('no document body'));
  } else {
    body.appendChild(frame);
  }
  return completer.future;
}

final Set<Object> _unsavedOwners = {};
bool _unloadListenerAdded = false;

void setUnloadWarning(Object owner, bool unsaved) {
  if (unsaved) {
    _unsavedOwners.add(owner);
  } else {
    _unsavedOwners.remove(owner);
  }
  if (_unloadListenerAdded) return;
  _unloadListenerAdded = true;
  try {
    web.window.addEventListener(
      'beforeunload',
      ((web.Event event) {
        if (_unsavedOwners.isEmpty) return;
        event.preventDefault();
        try {
          (event as web.BeforeUnloadEvent).returnValue = '';
        } catch (_) {}
      }).toJS,
    );
  } catch (_) {}
}

Future<bool?> shareUrlInBrowser(String url, {String? title}) async {
  final navigator = web.window.navigator;
  if (!(navigator as JSObject).has('share')) return false;
  try {
    await navigator.share(title == null ? web.ShareData(url: url) : web.ShareData(url: url, title: title)).toDart;
  } catch (e) {
    // Only a user cancel (AbortError) counts as handled. Any other error
    // (e.g. NotAllowedError after the user activation expired) -> false, so
    // the caller copies the link instead.
    return _errorName(e) == 'AbortError';
  }
  return true;
}

/// `DOMException.name` of a caught JS error, null when it has none.
String? _errorName(Object e) {
  try {
    final name = (e as JSObject).getProperty<JSAny?>('name'.toJS).dartify();
    if (name is String) return name;
  } catch (_) {}
  // Fallback: the JS error's toString() is "<name>: <message>".
  final text = e.toString();
  return text.contains('AbortError') ? 'AbortError' : null;
}
