import 'dart:typed_data';

import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/services/gemeinde_app_chat_service.dart';
import 'package:attendix/core/services/gemeinde_app_print_service.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:attendix/shared/widgets/gemeinde_app_connect.dart';
import 'package:attendix/shared/widgets/gemeinde_app_print.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:attendix/core/config/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthClientOptions, SupabaseClient;

class _FakePrint implements GemeindeAppPrintService {
  final jobs = <(int, String, GemeindeAppPrintJob)>[];
  final favorites = <String?>[];
  Object? error;

  @override
  Future<List<GemeindeAppPrinter>> printers(int tenantId) async => const [];

  @override
  Future<void> setFavorite(int tenantId, String? printerId) async {
    if (error != null) throw error!;
    favorites.add(printerId);
  }

  @override
  Future<void> print(int tenantId, Uint8List pdf, String name, GemeindeAppPrintJob job) async {
    if (error != null) throw error!;
    jobs.add((tenantId, name, job));
  }
}

class _FakeChat implements GemeindeAppChatService {
  var confirmed = false;

  @override
  Future<GemeindeAppConnection> connect(int tenantId) async =>
      const GemeindeAppConnection(linked: false, code: '482917', url: 'https://example.invalid/x');

  @override
  Future<GemeindeAppConnection> connectStatus(int tenantId) async =>
      GemeindeAppConnection(linked: confirmed, name: 'Anna');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _office = GemeindeAppPrinter(
  id: 'office',
  name: 'Kopierer Büro',
  site: 'speyer',
  location: 'Büro',
  supportsDuplex: true,
  colorAllowed: true,
  anywhere: true,
  trays: [GemeindeAppTray(source: 'tray-1', mediaSize: 'a4'), GemeindeAppTray(source: 'tray-2', mediaSize: 'a5')],
);
const _hall = GemeindeAppPrinter(id: 'hall', name: 'Saal', site: 'speyer', wifiSsid: 'Bethaus');

GemeindeAppPrinter _favorite(GemeindeAppPrinter p) =>
    GemeindeAppPrinter(id: p.id, name: p.name, favorite: true, anywhere: p.anywhere);

void main() {
  late _FakePrint service;
  late _FakeChat chat;
  GemeindeAppPrintOutcome? outcome;

  setUp(() {
    service = _FakePrint();
    chat = _FakeChat();
    outcome = null;
  });

  Future<void> pump(WidgetTester tester, Future<void> Function(BuildContext context) open,
      {Size size = const Size(390, 844), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentTenantIdProvider.overrideWithValue(7),
        gemeindeAppPrintServiceProvider.overrideWithValue(service),
        gemeindeAppChatServiceProvider.overrideWithValue(chat),
        gemeindeAppPrintersProvider.overrideWith((ref) async => GemeindeAppPrinters(const [])),
        supabaseClientProvider.overrideWithValue(
          SupabaseClient('https://example.invalid', 'key', authOptions: const AuthClientOptions(autoRefreshToken: false)),
        ),
      ],
      child: MaterialApp(
        theme: buildRdTheme(RdFarbwelt.values.first, Brightness.light),
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(builder: (context) => TextButton(onPressed: () => open(context), child: const Text('open'))),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> open(WidgetTester tester, List<GemeindeAppPrinter> printers,
          {Size size = const Size(390, 844), double textScale = 1}) =>
      pump(tester, size: size, textScale: textScale, (context) async {
        outcome = await showGemeindeAppPrintSheet(
          context,
          printers: printers,
          title: 'Großer Gott',
          options: [
            (label: 'A4', build: () async => Uint8List(1)),
            (label: '2 × A5', build: () async => Uint8List(2)),
          ],
          otherPrinter: true,
        );
      });

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('with a favourite one tap prints', (tester) async {
    await open(tester, [_favorite(_office), _hall]);
    expect(find.text('Saal'), findsNothing);
    await tapVisible(tester, find.text('Drucken auf Kopierer Büro'));
    expect(service.jobs.single.$1, 7);
    expect(service.jobs.single.$3.printer.id, 'office');
    expect(outcome, GemeindeAppPrintOutcome.sent);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('choices reach the job', (tester) async {
    await open(tester, [_office, _hall]);
    expect(find.byKey(const Key('gemeinde-app-print-send')), findsNothing);
    await tapVisible(tester, find.text('Kopierer Büro'));
    await tapVisible(tester, find.byTooltip('Mehr'));
    await tapVisible(tester, find.text('Doppelseitig'));
    await tester.enterText(find.byKey(const Key('gemeinde-app-print-pages')), '1-3');
    await tapVisible(tester, find.text('Drucken auf Kopierer Büro'));
    final job = service.jobs.single.$3;
    expect((job.copies, job.duplex, job.color, job.pages, job.mediaSource), (2, true, false, '1-3', null));
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the star saves the favourite, a refusal takes it back', (tester) async {
    await open(tester, [_office, _hall]);
    await tapVisible(tester, find.byTooltip('„Saal“ als Lieblingsdrucker merken'));
    expect(service.favorites, ['hall']);
    await tapVisible(tester, find.byTooltip('„Saal“ nicht mehr als Lieblingsdrucker'));
    expect(service.favorites, ['hall', null]);
    service.error = const GemeindeAppChatException('Geht nicht');
    await tapVisible(tester, find.byTooltip('„Saal“ als Lieblingsdrucker merken'));
    expect(find.byTooltip('„Saal“ als Lieblingsdrucker merken'), findsOneWidget);
    expect(find.text('Geht nicht'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a printer for on site only does not print elsewhere', (tester) async {
    await open(tester, [_hall]);
    expect(find.text('Dieser Drucker druckt nur im WLAN des Bethauses. (Bethaus)'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('gemeinde-app-print-send')));
    expect(service.jobs, isEmpty);
  });

  testWidgets('a failure keeps the window open, "other printer" closes it', (tester) async {
    await open(tester, [_office]);
    service.error = const GemeindeAppChatException(null);
    await tapVisible(tester, find.byKey(const Key('gemeinde-app-print-send')));
    expect(find.text('Drucken fehlgeschlagen'), findsOneWidget);
    expect(outcome, isNull);
    await tester.pump(const Duration(seconds: 10));
    await tapVisible(tester, find.text('Anderer Drucker (AirPrint …)'));
    expect(outcome, GemeindeAppPrintOutcome.other);
  });

  for (final (width, scale) in [(320.0, 1.6), (390.0, 1.0), (1280.0, 1.0)]) {
    testWidgets('fits at $width with text ×$scale', (tester) async {
      await open(tester, [_office, _hall], size: Size(width, 844), textScale: scale);
      await tapVisible(tester, find.text('Kopierer Büro'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('connecting waits for the confirmation in the Gemeinde App', (tester) async {
    bool? connected;
    await pump(tester, (context) async => connected = await showGemeindeAppConnectSheet(context, 7),
        size: const Size(320, 700), textScale: 1.6);
    expect(find.text('482 917'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
    expect(connected, isNull);
    chat.confirmed = true;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 500));
    expect(connected, isTrue);
    await tester.pump(const Duration(seconds: 10));
  });
}
