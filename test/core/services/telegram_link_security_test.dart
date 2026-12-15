// Telegram account link (ticket 10b): the app asks the attendix-bot Edge
// Function for a one-time link of the signed-in account and never builds a
// link from the account id (anyone knowing an id could take over that
// account's Telegram notifications). Server side: supabase/functions/
// attendix-bot/link.test.ts.
import 'dart:async';
import 'dart:convert';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/services/telegram_service.dart';
import 'package:attendix/features/profile/presentation/pages/notifications_page.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../golden/support/golden_backend.dart';
import '../../golden/support/golden_harness.dart';
import '../../helpers/source_reader.dart';

const _userId = '11111111-1111-4111-8111-111111111111';
final _token = 'l${'Ab3_-' * 8}xyz';

class _FakeTelegram extends TelegramService {
  _FakeTelegram(super.supabase, this.result);
  final Future<Uri?> Function() result;
  int calls = 0;

  /// Settings reads; when set, later reads answer this chat id (the bot
  /// linked the chat meanwhile).
  int configReads = 0;
  String? linkedChatId;

  /// When set, "Trennen" waits for it (a save still running).
  Completer<void>? disconnecting;

  @override
  Future<void> disconnectTelegram(String configId) => disconnecting?.future ?? Future<void>.value();

  @override
  Future<Uri?> createLinkUrl() {
    calls++;
    return result();
  }

  @override
  Future<NotificationConfig> getNotificationConfig(String userId) async {
    configReads++;
    final config = await super.getNotificationConfig(userId);
    final chatId = linkedChatId;
    return chatId == null ? config : config.copyWith(telegramChatId: chatId);
  }
}

void main() {
  group('Multi-Tenant Security: Telegram link only with a one-time token', () {
    SupabaseClient client(List<http.Request> requests, Object? answer, {int status = 200}) {
      return SupabaseClient(
        'https://api.attendix.de',
        'test-key',
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(jsonEncode(answer), status,
              headers: {'content-type': 'application/json'}, request: request);
        }),
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
    }

    test('asks attendix-bot for a link_token and returns the t.me link', () async {
      final requests = <http.Request>[];
      final service = TelegramService(client(requests, {'url': 'https://t.me/attendix_bot?start=$_token'}));
      final uri = await service.createLinkUrl();
      expect(uri.toString(), 'https://t.me/attendix_bot?start=$_token');
      expect(requests, hasLength(1));
      expect(requests.single.method.toUpperCase(), 'POST');
      expect(requests.single.url.path, endsWith('/functions/v1/attendix-bot'));
      // The account comes from the JWT on the server, never from the body.
      expect(jsonDecode(requests.single.body), {'action': 'link_token'});
    });

    test('throws when the function fails (no link is made up)', () async {
      final service = TelegramService(client([], {'error': 'unauthorized'}, status: 401));
      await expectLater(service.createLinkUrl(), throwsA(isA<FunctionException>()));
    });

    testWidgets('gives up after linkTimeout when the function does not answer', (tester) async {
      final service = TelegramService(SupabaseClient(
        'https://api.attendix.de',
        'test-key',
        httpClient: MockClient((request) => Completer<http.Response>().future),
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      ));
      Object? error;
      unawaited(service.createLinkUrl().then((_) {}, onError: (Object e) => error = e));
      await tester.pump(TelegramService.linkTimeout - const Duration(seconds: 1));
      expect(error, isNull);
      await tester.pump(const Duration(seconds: 2));
      expect(error, isA<TimeoutException>());
    });

    test('only https://t.me/…?start=<token> is accepted', () {
      Uri? parse(Object? url) => TelegramService.parseLinkUrl({'url': url});
      expect(parse('https://t.me/attendix_bot?start=$_token'), isNotNull);
      // The old link with the account id.
      expect(parse('https://t.me/attendix_bot?start=$_userId'), isNull);
      expect(parse('https://t.me/attendix_bot'), isNull);
      expect(parse('http://t.me/attendix_bot?start=$_token'), isNull);
      expect(parse('https://evil.example/attendix_bot?start=$_token'), isNull);
      expect(parse('https://t.me/other_bot?start=$_token'), isNull);
      expect(parse('https://t.me:8443/attendix_bot?start=$_token'), isNull);
      expect(parse('https://user@t.me/attendix_bot?start=$_token'), isNull);
      expect(parse('https://t.me/attendix_bot?start=$_token&startgroup=x'), isNull);
      expect(parse('https://t.me/attendix_bot?start=$_token#x'), isNull);
      expect(parse('javascript:alert(1)'), isNull);
      expect(parse(42), isNull);
      expect(TelegramService.parseLinkUrl(null), isNull);
      expect(TelegramService.parseLinkUrl('https://t.me/attendix_bot?start=$_token'), isNull);
    });

    test('saving the settings never writes telegram_chat_id, "Trennen" only clears it', () async {
      final requests = <http.Request>[];
      final service = TelegramService(client(requests, const <Object>[]));
      await service.updateNotificationConfig(
        NotificationConfig(id: _userId, telegramChatId: '6666', enabled: false),
      );
      expect(requests.single.method, 'PATCH');
      expect(requests.single.url.queryParameters['id'], 'eq.$_userId');
      final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
      expect(body.containsKey('telegram_chat_id'), isFalse);
      expect(body['enabled'], false);

      await service.disconnectTelegram(_userId);
      expect(requests.last.url.queryParameters['id'], 'eq.$_userId');
      expect(jsonDecode(requests.last.body), {'telegram_chat_id': ''});
    });

    test('source: no link is built from the account id any more', () {
      final service = readDartLibrary('lib/core/services/telegram_service.dart');
      final page = readDartLibrary('lib/features/profile/presentation/pages/notifications_page.dart');
      expect(service, isNot(contains('getBotLink')));
      expect(service, isNot(contains(r'?start=$')));
      expect(page, isNot(contains('getBotLink')));
      expect(page, contains('createLinkUrl()'));
    });
  });

  group('RdNotificationsPage: connect Telegram', () {
    Future<_FakeTelegram> pumpPage(WidgetTester tester, Future<Uri?> Function() result) async {
      late _FakeTelegram fake;
      await pumpGolden(
        tester,
        const RdNotificationsPage(),
        look: GoldenLook.beta,
        path: '/ich/benachrichtigungen',
        overrides: [
          telegramServiceProvider.overrideWith((ref) => fake = _FakeTelegram(ref.watch(supabaseClientProvider), result)),
        ],
        tables: {
          'notifications': [
            {'id': goldenUserId, 'created_at': '2026-01-01T00:00:00Z', 'telegram_chat_id': '', 'enabled': true},
          ],
        },
      );
      return fake;
    }

    testWidgets('"Verbinden" creates a link and shows "Telegram öffnen"', (tester) async {
      final fake = await pumpPage(tester, () async => Uri.parse('https://t.me/attendix_bot?start=$_token'));
      await tester.tap(find.text('Verbinden'));
      await settle(tester);
      expect(fake.calls, 1);
      expect(find.text('Telegram verbinden'), findsOneWidget);
      expect(find.text('Tippe in Telegram auf „Starten“. Der Link gilt 15 Minuten und nur einmal.'), findsOneWidget);
      expect(find.text('Telegram öffnen'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await settle(tester);
      expect(find.text('Telegram öffnen'), findsNothing);
    });

    testWidgets('a second tap while the link is created makes no second link', (tester) async {
      final pending = Completer<Uri?>();
      final fake = await pumpPage(tester, () => pending.future);
      await tester.tap(find.text('Verbinden'));
      await tester.pump();
      await tester.tap(find.text('Verbinden'), warnIfMissed: false);
      await tester.pump();
      expect(fake.calls, 1);
      pending.complete(Uri.parse('https://t.me/attendix_bot?start=$_token'));
      await settle(tester);
      expect(find.text('Telegram öffnen'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await settle(tester);
    });

    testWidgets('an unexpected answer shows an error instead of a dialog', (tester) async {
      await pumpPage(tester, () async => null);
      await tester.tap(find.text('Verbinden'));
      await settle(tester);
      expect(find.text('Telegram öffnen'), findsNothing);
      expect(
        find.text('Der Telegram-Link konnte nicht erstellt werden. Bitte versuche es später erneut.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('too many links: says to wait instead of a generic error', (tester) async {
      await pumpPage(tester, () async => throw FunctionException(status: 429, details: {'error': 'rate_limited'}));
      await tester.tap(find.text('Verbinden'));
      await settle(tester);
      expect(find.text('Telegram öffnen'), findsNothing);
      expect(
        find.text('Du hast gerade mehrere Telegram-Links erstellt. Bitte warte ein paar Minuten.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('no answer in time shows an error instead of a dialog', (tester) async {
      await pumpPage(tester, () async => throw TimeoutException('link_token'));
      await tester.tap(find.text('Verbinden'));
      await settle(tester);
      expect(find.text('Telegram öffnen'), findsNothing);
      expect(
        find.text('Der Telegram-Link konnte nicht erstellt werden. Bitte versuche es später erneut.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('back from Telegram: the settings are read again and show the link', (tester) async {
      final fake = await pumpPage(tester, () async => Uri.parse('https://t.me/attendix_bot?start=$_token'));
      expect(fake.configReads, 1);
      expect(find.text('Verbinden'), findsOneWidget);
      // The bot linked the chat while the app was in the background.
      fake.linkedChatId = '424242';
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(fake.configReads, 2);
      expect(find.text('Verbinden'), findsNothing);
      expect(find.text('Trennen'), findsOneWidget);
    });

    testWidgets('back from Telegram while "Trennen" is saved: the reload does not undo it', (tester) async {
      final fake = await pumpPage(tester, () async => null);
      fake.linkedChatId = '424242';
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.text('Trennen'), findsOneWidget);
      final saving = fake.disconnecting = Completer<void>();
      await tester.tap(find.text('Trennen'));
      await settle(tester);
      // Confirm button of the dialog.
      await tester.tap(find.text('Trennen').last);
      await settle(tester);
      expect(find.text('Verbinden'), findsOneWidget);
      final reads = fake.configReads;
      // The server still has the chat until the save is done.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(fake.configReads, reads, reason: 'no reload while a save is running');
      expect(find.text('Verbinden'), findsOneWidget);
      saving.complete();
      await settle(tester);
      expect(find.text('Verbinden'), findsOneWidget);
    });

    testWidgets('a failed link shows an error instead of a dialog', (tester) async {
      final fake = await pumpPage(tester, () async => throw Exception('function failed'));
      await tester.tap(find.text('Verbinden'));
      await settle(tester);
      expect(fake.calls, 1);
      expect(find.text('Telegram öffnen'), findsNothing);
      expect(
        find.text('Der Telegram-Link konnte nicht erstellt werden. Bitte versuche es später erneut.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
