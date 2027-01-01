import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/supabase_config.dart';
import '../providers/realtime_providers.dart' show attendanceRefetchCounter;

/// NEXT_EVENT: iOS widget "Nächster Termin" (home screen, lock screen, CarPlay).
///
/// The widget loads and answers the Termine itself through the Edge Function
/// `next-event-widget`. This service only gives it the access: a token the
/// function issues for the signed-in account, kept in a keychain group shared
/// with the widget (ios/Runner/NextEventWidgetPlugin.swift). Logout and
/// account switch revoke it. Docs: docs/next-event-widget.md.

/// In-app location of a tap on the widget
/// (`attendix://open-attendance?id=42&tenantId=7`), or null.
String? nextEventWidgetLocation(Uri uri) {
  if (uri.scheme != 'attendix' || uri.host != 'open-attendance') return null;
  final id = int.tryParse(uri.queryParameters['id'] ?? '');
  final tenantId = int.tryParse(uri.queryParameters['tenantId'] ?? '');
  if (id == null || tenantId == null) return null;
  return '/open-attendance?id=$id&tenantId=$tenantId';
}

/// Calls the Edge Function; replaceable in tests.
typedef NextEventWidgetInvoke = Future<Map<String, dynamic>> Function(Map<String, dynamic> body);

class NextEventWidgetService {
  NextEventWidgetService({
    required this.invoke,
    required this.url,
    required this.apiKey,
    MethodChannel? channel,
    DateTime Function()? now,
  })  : _channel = channel ?? const MethodChannel(channelName),
        _now = now ?? DateTime.now;

  static const channelName = 'de.attendix/next_event_widget';

  /// When the access was issued (ms); it is renewed well before the server
  /// drops an unused one (180 days).
  static const issuedAtKey = 'next_event_widget_issued_at';
  static const renewAfter = Duration(days: 30);

  static bool get isSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  final NextEventWidgetInvoke invoke;
  final String url;
  final String apiKey;
  final MethodChannel _channel;
  final DateTime Function() _now;

  /// Runs one after the other, so a logout never overtakes a registration.
  Future<void> _queue = Future.value();

  /// Gives the widget the access of [userId]; null takes it away. Never
  /// throws: the widget must not disturb the app. Retried when the app comes back.
  Future<void> sync(String? userId) => _queue = _queue.then((_) async {
        try {
          await _sync(userId);
        } catch (e) {
          debugPrint('[NextEventWidget] sync failed: $e');
        }
      });

  Future<void> _sync(String? userId) async {
    final access = await _channel.invokeMapMethod<String, dynamic>('access');
    final token = access?['token'] as String?;
    final owner = access?['userId'] as String?;

    if (token != null && owner != userId) {
      // First the widget, then the server: also without network it shows
      // nothing of the previous account.
      await _channel.invokeMethod<void>('clear');
      try {
        await invoke({'action': 'revoke', 'token': token});
      } catch (e) {
        debugPrint('[NextEventWidget] revoke failed: $e');
      }
    }
    if (userId == null) return;

    final prefs = await SharedPreferences.getInstance();
    final own = token != null && owner == userId;
    final issuedAt = DateTime.fromMillisecondsSinceEpoch(prefs.getInt(issuedAtKey) ?? 0);
    final sameServer = access?['url'] == url && access?['apiKey'] == apiKey;
    if (own && sameServer && _now().difference(issuedAt) < renewAfter) return;

    final response = await invoke({'action': 'register', if (own) 'replaces': token});
    final issued = response['token'] as String?;
    if (issued == null) return;
    final saved = await _channel.invokeMethod<bool>('save', {
      'token': issued,
      'url': url,
      'apiKey': apiKey,
      'userId': userId,
    });
    if (saved != true) {
      await invoke({'action': 'revoke', 'token': issued});
      return;
    }
    await prefs.setInt(issuedAtKey, _now().millisecondsSinceEpoch);
  }

  /// The widget loads again (after an answer in the app, on leaving the app).
  Future<void> reload() async {
    try {
      await _channel.invokeMethod<void>('reload');
    } catch (e) {
      debugPrint('[NextEventWidget] reload failed: $e');
    }
  }
}

final nextEventWidgetServiceProvider = Provider<NextEventWidgetService>((ref) {
  return NextEventWidgetService(
    url: SupabaseConfig.supabaseUrl,
    apiKey: SupabaseConfig.supabaseAnonKey,
    invoke: (body) async {
      final response = await ref.read(supabaseClientProvider).functions.invoke('next-event-widget', body: body);
      final data = response.data;
      return data is Map ? Map<String, dynamic>.from(data) : const {};
    },
  );
});

/// Read once at app start (main.dart): keeps the widget's access in step with
/// the signed-in account and its content with what happens in the app.
final nextEventWidgetBootstrapProvider = Provider<void>((ref) {
  if (!NextEventWidgetService.isSupported) return;
  final service = ref.watch(nextEventWidgetServiceProvider);
  ref.listen<String?>(currentAuthUserIdProvider, (previous, next) {
    unawaited(service.sync(next));
  }, fireImmediately: true);
  ref.listen<int>(attendanceRefetchCounter, (_, __) => unawaited(service.reload()));
  final lifecycle = AppLifecycleListener(
    // Also registers again after the widget dropped a refused access.
    onResume: () => unawaited(service.sync(ref.read(currentAuthUserIdProvider))),
    onHide: () => unawaited(service.reload()),
  );
  ref.onDispose(lifecycle.dispose);
});
