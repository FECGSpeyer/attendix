import 'package:web/web.dart' as web;

/// LINKS_STARTUP: same raw localStorage key as Ionic
/// (`native_app_ad_shown`), so users who already saw the alert in the Ionic
/// app on attendix.de do not get it again.
const String _key = 'native_app_ad_shown';

bool nativeAppAdWasShown() {
  try {
    return web.window.localStorage.getItem(_key) != null;
  } catch (_) {
    return true; // Storage blocked: never nag.
  }
}

void markNativeAppAdShown() {
  try {
    web.window.localStorage.setItem(_key, 'true');
  } catch (_) {}
}

bool isIosUserAgent() {
  try {
    return RegExp('iPad|iPhone|iPod').hasMatch(web.window.navigator.userAgent);
  } catch (_) {
    return false;
  }
}

/// WINDOWS_APP: own flag for the hint on the Windows app, so people who saw
/// the store hint before still get it once.
const String _windowsKey = 'windows_app_ad_shown';

bool windowsAppAdWasShown() {
  try {
    return web.window.localStorage.getItem(_windowsKey) != null;
  } catch (_) {
    return true; // Storage blocked: never nag.
  }
}

void markWindowsAppAdShown() {
  try {
    web.window.localStorage.setItem(_windowsKey, 'true');
  } catch (_) {}
}

/// WINDOWS_APP: the browser runs on a Windows PC (not Windows Phone).
bool isWindowsUserAgent() {
  try {
    final ua = web.window.navigator.userAgent;
    return ua.contains('Windows') && !ua.contains('Windows Phone');
  } catch (_) {
    return false;
  }
}
