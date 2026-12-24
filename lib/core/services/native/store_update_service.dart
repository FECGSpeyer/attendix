import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../constants/app_constants.dart';
import 'native_platform.dart';
import 'store_update_stub.dart'
    if (dart.library.io) 'store_update_io.dart' as impl;

/// NATIVE_MISC: closest Flutter equivalent of Ionic's OTA live update
/// (@capawesome/capacitor-live-update, `LiveUpdateService`).
///
/// Ionic downloads a signed web bundle from Supabase Storage and swaps it in
/// ("Update installieren" on login + settings). A Flutter app ships compiled
/// Dart in the native binary, so a new version can only come from the store.
/// On every cold start the native app therefore asks the store whether a
/// newer version exists and – like Ionic's `updateAvailable` signal – exposes
/// an "Update installieren" action:
/// * iOS: public iTunes lookup API → opens the App Store page.
/// * Android: Google Play In-App Updates API (immediate update), falling back
///   to the Play Store page.
/// * Windows (WINDOWS_APP): the newest GitHub release of the Windows app
///   (built by every release, docs/windows.md) → downloads its installer,
///   which updates the installed app in place.
/// Web keeps the service-worker update flow (`app_update_service_web.dart`).
class StoreUpdateService {
  StoreUpdateService({
    http.Client? client,
    Future<String?> Function()? installedVersion,
  })  : _client = client,
        _installedVersion = installedVersion ?? nativeIosAppVersion;

  final http.Client? _client;

  /// Version of the installed app (native build name); falls back to
  /// [AppConstants.appVersion] when the platform cannot tell.
  final Future<String?> Function() _installedVersion;

  /// Bundle id / applicationId: the Ionic store ID, so the Flutter app ships
  /// as an update of the existing store apps.
  static const bundleId = 'io.stephanus.attendix';

  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=$bundleId';

  /// The App Store entry is shared with the Ionic app (4.x). Flutter store
  /// releases start at 5.0.0, so a lower store version is the Ionic app and
  /// never an update for this one.
  static const firstFlutterStoreVersion = '5.0.0';

  /// Returns the action that installs the update, or null when the app is
  /// up to date (or the store could not be asked). Never throws.
  Future<Future<void> Function()?> check() async {
    if (isWindowsApp) {
      try {
        return await _checkWindows();
      } catch (e) {
        if (kDebugMode) debugPrint('[StoreUpdate] Windows check failed: $e');
        return null;
      }
    }
    if (!isNativeApp) return null;
    try {
      if (isNativeIos) return await _checkIos();
      if (isNativeAndroid) return await _checkAndroid();
    } catch (e) {
      if (kDebugMode) debugPrint('[StoreUpdate] check failed: $e');
    }
    return null;
  }

  Future<Future<void> Function()?> _checkIos() async {
    final uri = Uri.https('itunes.apple.com', '/lookup', {
      'bundleId': bundleId,
      // cache-buster like Ionic's manifest fetch
      't': '${DateTime.now().millisecondsSinceEpoch}',
    });
    final client = _client ?? http.Client();
    try {
      final res = await client.get(uri);
      if (res.statusCode != 200) return null;
      final store = parseItunesLookup(res.body);
      if (store == null) return null;
      final installed = await _installedVersion() ?? AppConstants.appVersion;
      if (!isUpdateFor(store.version, installed)) return null;
      return () => _openStore(store.url);
    } finally {
      if (_client == null) client.close();
    }
  }

  /// GitHub API of the newest release (the Windows app; the repo is public).
  static final windowsReleaseUri =
      Uri.https('api.github.com', '/repos/FECGSpeyer/attendix/releases/latest');

  /// Name of the installer in every Windows release
  /// (.github/workflows/deploy-cloudflare.yml, job "Windows-App").
  static const windowsInstallerName = 'Attendix-Setup.exe';

  Future<Future<void> Function()?> _checkWindows() async {
    final client = _client ?? http.Client();
    try {
      final res = await client.get(windowsReleaseUri, headers: const {
        'Accept': 'application/vnd.github+json',
      });
      if (res.statusCode != 200) return null;
      final release = parseWindowsRelease(res.body);
      if (release == null) return null;
      final installed = await _installedVersion() ?? AppConstants.appVersion;
      if (compareVersions(release.version, installed) <= 0) return null;
      return () => _openStore(release.url);
    } finally {
      if (_client == null) client.close();
    }
  }

  /// Version (tag `v0.209.0` → `0.209.0`) and installer download of a GitHub
  /// release, or null when the release has no Windows installer.
  static ({String version, String url})? parseWindowsRelease(String body) {
    try {
      final json = jsonDecode(body);
      if (json is! Map) return null;
      final tag = json['tag_name'];
      final assets = json['assets'];
      if (tag is! String || assets is! List) return null;
      final version = tag.startsWith('v') ? tag.substring(1) : tag;
      if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) return null;
      for (final asset in assets) {
        if (asset is! Map || asset['name'] != windowsInstallerName) continue;
        final url = asset['browser_download_url'];
        if (url is! String) return null;
        final uri = Uri.tryParse(url);
        // Only a download from GitHub itself.
        if (uri == null || uri.scheme != 'https' || uri.host != 'github.com') return null;
        return (version: version, url: url);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Future<void> Function()?> _checkAndroid() async {
    if (!await impl.playUpdateAvailable()) return null;
    return () async {
      if (await impl.performPlayUpdate()) return;
      await _openStore(playStoreUrl);
    };
  }

  static Future<void> _openStore(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (kDebugMode) debugPrint('[StoreUpdate] open store failed: $e');
    }
  }

  /// Whether [storeVersion] is a newer Flutter release than [appVersion].
  static bool isUpdateFor(String storeVersion, String appVersion) =>
      compareVersions(storeVersion, firstFlutterStoreVersion) >= 0 &&
      compareVersions(storeVersion, appVersion) > 0;

  /// Parses an iTunes lookup response into store version and App Store URL.
  static ({String version, String url})? parseItunesLookup(String body) {
    try {
      final json = jsonDecode(body);
      if (json is! Map || json['resultCount'] == 0) return null;
      final results = json['results'];
      if (results is! List || results.isEmpty) return null;
      final first = results.first;
      if (first is! Map) return null;
      final version = first['version'];
      final url = first['trackViewUrl'];
      if (version is! String || url is! String || version.isEmpty) return null;
      return (version: version, url: url);
    } catch (_) {
      return null;
    }
  }

  /// Numeric "x.y.z" compare (Ionic `LiveUpdateService.compareVersions`).
  /// Returns -1 if `a < b`, 0 if equal, 1 if `a > b`.
  static int compareVersions(String a, String b) {
    List<int> parse(String v) =>
        v.split('+').first.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final av = parse(a);
    final bv = parse(b);
    final len = av.length > bv.length ? av.length : bv.length;
    for (var i = 0; i < len; i++) {
      final x = i < av.length ? av[i] : 0;
      final y = i < bv.length ? bv[i] : 0;
      if (x > y) return 1;
      if (x < y) return -1;
    }
    return 0;
  }
}
