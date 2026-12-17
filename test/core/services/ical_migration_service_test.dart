import 'dart:convert';

import 'package:attendix/core/services/ical_migration_service.dart';
import 'package:attendix/core/services/offline_queue_service.dart'
    show rootScaffoldMessengerKey;
import 'package:attendix/core/theme/app_theme.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, SupabaseClient;

void main() {
  group('legacy iCal migration helpers', () {
    test('legacyIcalHitId groups variations of the same calendar feed without "null"', () {
      final hitA = LegacyIcalHit(
        fn: 'ical-personal',
        query: 'tenantId=12&personId=99&hideExcused=1&lang=en',
        lastSeen: DateTime.utc(2026, 11, 21, 10),
      );
      final hitB = LegacyIcalHit(
        fn: 'ical-personal',
        query: 'tenantId=12&personId=99',
        lastSeen: DateTime.utc(2026, 11, 22, 10),
      );
      final orgHit = LegacyIcalHit(
        fn: 'ical-tenant',
        query: 'tenantId=12&key=abc&detailed=1',
        lastSeen: DateTime.utc(2026, 11, 21, 10),
      );

      expect(legacyIcalHitId(hitA), 'ical-personal|12|99||');
      expect(legacyIcalHitId(hitB), legacyIcalHitId(hitA));
      expect(legacyIcalHitId(orgHit), 'ical-tenant|12||abc|1');
    });

    test('uniqueLegacyIcalFeeds keeps the newest entry per calendar and caps at 3', () {
      final hits = [
        LegacyIcalHit(
          fn: 'ical-personal',
          query: 'tenantId=1&personId=10&lang=de',
          lastSeen: DateTime.utc(2026, 11, 20),
        ),
        LegacyIcalHit(
          fn: 'ical-personal',
          query: 'tenantId=1&personId=10&lang=en',
          lastSeen: DateTime.utc(2026, 11, 22),
        ),
        LegacyIcalHit(
          fn: 'ical-tenant',
          query: 'tenantId=1',
          lastSeen: DateTime.utc(2026, 11, 21),
        ),
        LegacyIcalHit(
          fn: 'ical-tenant',
          query: 'tenantId=2',
          lastSeen: DateTime.utc(2026, 11, 21),
        ),
        LegacyIcalHit(
          fn: 'ical-tenant',
          query: 'tenantId=3',
          lastSeen: DateTime.utc(2026, 11, 21),
        ),
      ];

      final unique = uniqueLegacyIcalFeeds(hits);
      expect(unique, hasLength(3));
      expect(unique.first.query, 'tenantId=1&personId=10&lang=en');
    });

    test('filterOpenLegacyIcalHits hides a calendar marked as done for good', () {
      final hit = LegacyIcalHit(
        fn: 'ical-personal',
        query: 'tenantId=7&personId=3',
        lastSeen: DateTime.utc(2026, 11, 23, 12),
      );
      final id = legacyIcalHitId(hit);

      expect(filterOpenLegacyIcalHits([hit], const {}), hasLength(1));

      // The old address is still fetched weeks later: stays hidden anyway.
      final dismissedLongAgo =
          hit.lastSeen.subtract(const Duration(days: 30)).millisecondsSinceEpoch;
      expect(filterOpenLegacyIcalHits([hit], {id: dismissedLongAgo}), isEmpty);
    });

    test('filterOpenLegacyIcalHits shows further calendars once the first 3 are done', () {
      final hits = [
        for (var i = 1; i <= 4; i++)
          LegacyIcalHit(
            fn: 'ical-tenant',
            query: 'tenantId=$i',
            lastSeen: DateTime.utc(2026, 11, 23, 12),
          ),
      ];
      final dismissed = {
        for (final hit in hits.take(3)) legacyIcalHitId(hit): 1,
      };
      final open = filterOpenLegacyIcalHits(hits, dismissed);
      expect(open.map((h) => h.query), ['tenantId=4']);
    });

    test('isIcalMigrationSnoozed respects the stored date', () async {
      final now = DateTime.utc(2026, 12, 17, 20);
      SharedPreferences.setMockInitialValues({
        kIcalMigrationSnoozedUntilKey:
            now.add(const Duration(days: 1)).millisecondsSinceEpoch,
      });
      final prefs = await SharedPreferences.getInstance();
      expect(isIcalMigrationSnoozed(prefs, now), isTrue);
      expect(
        isIcalMigrationSnoozed(prefs, now.add(const Duration(days: 2))),
        isFalse,
      );

      SharedPreferences.setMockInitialValues({});
      expect(
        isIcalMigrationSnoozed(await SharedPreferences.getInstance(), now),
        isFalse,
      );
    });

    test('legacyIcalReplacementLink points to configured baseUrl', () {
      final hit = LegacyIcalHit(
        fn: 'ical-tenant',
        query: 'tenantId=7',
        lastSeen: DateTime.utc(2026, 11, 22),
      );
      expect(
        legacyIcalReplacementLink(hit, baseUrl: 'https://api.attendix.de'),
        'https://api.attendix.de/functions/v1/ical-tenant?tenantId=7',
      );
    });

    test('legacyIcalTenantId and legacyIcalDisplayEntry include tenant names when known', () {
      final hit = LegacyIcalHit(
        fn: 'ical-tenant',
        query: 'tenantId=12',
        lastSeen: DateTime.utc(2026, 11, 22),
      );
      const link = 'https://api.attendix.de/functions/v1/ical-tenant?tenantId=12';

      expect(legacyIcalTenantId(hit), 12);
      expect(
        legacyIcalDisplayEntry(hit, link, tenantNames: const {12: 'Jugendorchester'}),
        'Jugendorchester\n$link',
      );
      expect(
        legacyIcalDisplayEntry(hit, link, tenantNames: const {12: 'Jugendorchester'}, index: 1),
        '1. Jugendorchester\n$link',
      );
      expect(
        legacyIcalDisplayEntry(hit, link, tenantNames: const {99: 'Andere'}),
        link,
      );
      expect(
        legacyIcalDisplayEntry(hit, link, index: 2),
        '2. $link',
      );
    });
  });

  group('IcalMigrationService & dialog', () {
    setUp(() {
      IcalMigrationService.instance.reset();
    });

    testWidgets('checkOnce calls RPC once, copies without closing, saves on Done',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final copiedTexts = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedTexts.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      var rpcCalls = 0;
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/rpc/my_ical_legacy_hits')) {
          rpcCalls++;
          return http.Response(
            jsonEncode([
              {
                'fn': 'ical-personal',
                'query': 'tenantId=12&personId=5',
                'last_seen': '2026-11-23T10:00:00Z',
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        return http.Response('[]', 200, request: request);
      });
      final supabase = SupabaseClient(
        'https://api.attendix.de',
        'test-key',
        httpClient: client,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );

      final launchedUris = <Uri>[];
      late BuildContext rootContext;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          scaffoldMessengerKey: rootScaffoldMessengerKey,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.forPlatform(Brightness.light, TargetPlatform.iOS),
          home: Scaffold(
            body: Builder(
              builder: (ctx) {
                rootContext = ctx;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final checkFuture = IcalMigrationService.instance.checkOnce(
        supabase: supabase,
        contextResolver: () => rootContext,
        prefs: prefs,
        baseUrl: 'https://api.attendix.de',
        openGuide: (uri) async => launchedUris.add(uri),
      );
      await tester.pumpAndSettle();

      expect(rpcCalls, 1);
      expect(find.text('Kalender-Abo neu einrichten'), findsOneWidget);
      expect(
        find.textContaining(
          'https://api.attendix.de/functions/v1/ical-personal?tenantId=12&personId=5',
        ),
        findsOneWidget,
      );

      // Copy keeps dialog open.
      await tester.tap(find.byTooltip('Link kopieren'));
      await tester.pump();
      expect(
        copiedTexts,
        ['https://api.attendix.de/functions/v1/ical-personal?tenantId=12&personId=5'],
      );
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.text('Kalender-Abo neu einrichten'), findsOneWidget);

      // Open guide keeps dialog open.
      await tester.tap(find.text('Anleitung öffnen'));
      await tester.pump();
      expect(launchedUris, [Uri.parse('https://support.apple.com/de-de/102301')]);
      expect(find.text('Kalender-Abo neu einrichten'), findsOneWidget);

      // Done persists dismissal and closes dialog.
      await tester.tap(find.text('Erledigt'));
      await tester.pumpAndSettle();
      await checkFuture;

      expect(find.text('Kalender-Abo neu einrichten'), findsNothing);
      final stored =
          jsonDecode(prefs.getString(kIcalMigrationDismissedKey)!) as Map<String, dynamic>;
      expect(stored.containsKey('ical-personal|12|5||'), isTrue);

      // Calling checkOnce a second time in the same session is a no-op.
      await IcalMigrationService.instance.checkOnce(
        supabase: supabase,
        contextResolver: () => rootContext,
        prefs: prefs,
        baseUrl: 'https://api.attendix.de',
      );
      expect(rpcCalls, 1);

      // Wait out GlobalToast 3s auto-hide timer before test teardown.
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('showIcalMigrationDialog shows numbered links and copy buttons for multiple feeds',
        (tester) async {
      var dismissedCalled = false;
      late BuildContext rootContext;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.forPlatform(Brightness.light, TargetPlatform.android),
          home: Scaffold(
            body: Builder(
              builder: (ctx) {
                rootContext = ctx;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final dialogFuture = showIcalMigrationDialog(
        rootContext,
        [
          LegacyIcalHit(
            fn: 'ical-personal',
            query: 'tenantId=1&personId=2',
            lastSeen: DateTime.utc(2026, 11, 23),
          ),
          LegacyIcalHit(
            fn: 'ical-tenant',
            query: 'tenantId=9',
            lastSeen: DateTime.utc(2026, 11, 23),
          ),
        ],
        baseUrl: 'https://api.attendix.de',
        onDismissed: (_) async {
          dismissedCalled = true;
        },
      );
      await tester.pumpAndSettle();

      expect(find.text('Link 1 kopieren'), findsNothing);
      expect(find.text('Link 2 kopieren'), findsNothing);
      expect(find.byTooltip('Link 1 kopieren'), findsOneWidget);
      expect(find.byTooltip('Link 2 kopieren'), findsOneWidget);
      expect(
        find.text('https://api.attendix.de/functions/v1/ical-personal?tenantId=1&personId=2'),
        findsOneWidget,
      );
      expect(
        find.text('https://api.attendix.de/functions/v1/ical-tenant?tenantId=9'),
        findsOneWidget,
      );

      await tester.tap(find.text('Später'));
      await tester.pumpAndSettle();
      await dialogFuture;

      expect(dismissedCalled, isFalse);
      expect(find.text('Kalender-Abo neu einrichten'), findsNothing);
    });

    test('checkOnce ignores RPC errors without throwing', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'rpc unavailable'}),
          500,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      });
      final supabase = SupabaseClient(
        'https://api.attendix.de',
        'test-key',
        httpClient: client,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );

      await IcalMigrationService.instance.checkOnce(
        supabase: supabase,
        contextResolver: () => null,
        prefs: prefs,
      );
      expect(IcalMigrationService.instance.hasChecked, isTrue);
    });

    testWidgets('checkOnce shows group name above link while copying only the URL',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final copiedTexts = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedTexts.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      final client = MockClient((request) async {
        if (request.url.path.endsWith('/rpc/my_ical_legacy_hits')) {
          return http.Response(
            jsonEncode([
              {
                'fn': 'ical-tenant',
                'query': 'tenantId=12',
                'last_seen': '2026-11-23T10:00:00Z',
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        return http.Response('[]', 200, request: request);
      });
      final supabase = SupabaseClient(
        'https://api.attendix.de',
        'test-key',
        httpClient: client,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );

      late BuildContext rootContext;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          scaffoldMessengerKey: rootScaffoldMessengerKey,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.forPlatform(Brightness.light, TargetPlatform.iOS),
          home: Scaffold(
            body: Builder(
              builder: (ctx) {
                rootContext = ctx;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final checkFuture = IcalMigrationService.instance.checkOnce(
        supabase: supabase,
        contextResolver: () => rootContext,
        prefs: prefs,
        baseUrl: 'https://api.attendix.de',
        tenantNamesResolver: () async => const {12: 'Jugendorchester'},
      );
      await tester.pumpAndSettle();

      expect(find.text('Jugendorchester'), findsOneWidget);
      expect(
        find.text('https://api.attendix.de/functions/v1/ical-tenant?tenantId=12'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Link kopieren'));
      await tester.pump();
      expect(
        copiedTexts,
        ['https://api.attendix.de/functions/v1/ical-tenant?tenantId=12'],
      );

      await tester.tap(find.text('Später'));
      await tester.pumpAndSettle();
      await checkFuture;
      await tester.pump(const Duration(seconds: 4));

      // "Später" hides the notice for about a week.
      final snoozedUntil = prefs.getInt(kIcalMigrationSnoozedUntilKey);
      expect(snoozedUntil, isNotNull);
      final now = DateTime.now();
      expect(isIcalMigrationSnoozed(prefs, now), isTrue);
      expect(
        isIcalMigrationSnoozed(prefs, now.add(const Duration(days: 8))),
        isFalse,
      );
      expect(prefs.getString(kIcalMigrationDismissedKey), isNull);
    });

    test('checkOnce skips the server check while snoozed', () async {
      SharedPreferences.setMockInitialValues({
        kIcalMigrationSnoozedUntilKey: DateTime.now()
            .add(const Duration(days: 3))
            .millisecondsSinceEpoch,
      });
      final prefs = await SharedPreferences.getInstance();
      var rpcCalls = 0;
      final client = MockClient((request) async {
        rpcCalls++;
        return http.Response('[]', 200, request: request);
      });
      final supabase = SupabaseClient(
        'https://api.attendix.de',
        'test-key',
        httpClient: client,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );

      await IcalMigrationService.instance.checkOnce(
        supabase: supabase,
        contextResolver: () => null,
        prefs: prefs,
      );
      expect(rpcCalls, 0);
    });

    testWidgets('showIcalMigrationDialog with multiple feeds shows tenant names and copies clean URLs',
        (tester) async {
      final copiedTexts = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedTexts.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      late BuildContext rootContext;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          scaffoldMessengerKey: rootScaffoldMessengerKey,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.forPlatform(Brightness.light, TargetPlatform.android),
          home: Scaffold(
            body: Builder(
              builder: (ctx) {
                rootContext = ctx;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final dialogFuture = showIcalMigrationDialog(
        rootContext,
        [
          LegacyIcalHit(
            fn: 'ical-personal',
            query: 'tenantId=1&personId=2',
            lastSeen: DateTime.utc(2026, 11, 23),
          ),
          LegacyIcalHit(
            fn: 'ical-tenant',
            query: 'tenantId=9',
            lastSeen: DateTime.utc(2026, 11, 23),
          ),
        ],
        baseUrl: 'https://api.attendix.de',
        tenantNames: const {1: 'Posaunenchor', 9: 'Jugendchor'},
        onDismissed: (_) async {},
      );
      await tester.pumpAndSettle();

      expect(find.text('Posaunenchor'), findsOneWidget);
      expect(find.text('Jugendchor'), findsOneWidget);
      expect(
        find.text('https://api.attendix.de/functions/v1/ical-personal?tenantId=1&personId=2'),
        findsOneWidget,
      );
      expect(
        find.text('https://api.attendix.de/functions/v1/ical-tenant?tenantId=9'),
        findsOneWidget,
      );
      expect(find.text('Anleitung öffnen'), findsOneWidget);
      expect(find.text('Erledigt'), findsOneWidget);
      expect(find.text('Später'), findsOneWidget);

      await tester.tap(find.byTooltip('Link 2 kopieren'));
      await tester.pump();
      expect(copiedTexts, ['https://api.attendix.de/functions/v1/ical-tenant?tenantId=9']);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(find.text('Später'));
      await tester.pumpAndSettle();
      await dialogFuture;
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('checkOnce still shows URL if tenantNamesResolver throws',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/rpc/my_ical_legacy_hits')) {
          return http.Response(
            jsonEncode([
              {
                'fn': 'ical-tenant',
                'query': 'tenantId=12',
                'last_seen': '2026-11-23T10:00:00Z',
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        return http.Response('[]', 200, request: request);
      });
      final supabase = SupabaseClient(
        'https://api.attendix.de',
        'test-key',
        httpClient: client,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );

      late BuildContext rootContext;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.forPlatform(Brightness.light, TargetPlatform.iOS),
          home: Scaffold(
            body: Builder(
              builder: (ctx) {
                rootContext = ctx;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final checkFuture = IcalMigrationService.instance.checkOnce(
        supabase: supabase,
        contextResolver: () => rootContext,
        prefs: prefs,
        baseUrl: 'https://api.attendix.de',
        tenantNamesResolver: () async => throw Exception('offline'),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('https://api.attendix.de/functions/v1/ical-tenant?tenantId=12'),
        findsOneWidget,
      );

      await tester.tap(find.text('Später'));
      await tester.pumpAndSettle();
      await checkFuture;
    });
  });
}
