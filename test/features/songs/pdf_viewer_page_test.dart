import 'package:attendix/core/theme/app_icons.dart';
import 'dart:async';
import 'dart:io';

import 'package:attendix/features/songs/presentation/widgets/pdf_viewer_page.dart';
import 'package:attendix/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pdfx/pdfx.dart';
// ignore: implementation_imports
import 'package:pdfx/src/renderer/interfaces/platform.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PDF_SCROLL: the PDF viewer is a full-screen page (no bottom sheet whose
/// drag-to-close gesture takes the vertical swipes) with a scroll and a
/// page-by-page mode.
/// A loaded three-page PDF whose pages never finish rendering.
class _FakeDocument extends PdfDocument {
  _FakeDocument() : super(sourceName: 'fake', id: 'fake', pagesCount: 3);

  @override
  Future<void> close() async {}

  @override
  Future<PdfPage> getPage(int pageNumber, {bool autoCloseAndroid = false}) =>
      Completer<PdfPage>().future;

  @override
  bool operator ==(Object other) => identical(this, other);

  @override
  int get hashCode => 1;
}

class _FakePdfx extends PdfxPlatform {
  @override
  Future<PdfDocument> openAsset(String name, {String? password}) async => _FakeDocument();

  @override
  Future<PdfDocument> openData(FutureOr<Uint8List> data, {String? password}) async =>
      _FakeDocument();

  @override
  Future<PdfDocument> openFile(String filePath, {String? password}) async => _FakeDocument();
}

class _PdfClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(Stream.value(Uint8List.fromList('%PDF'.codeUnits)), 200);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Widget app() => MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showPdfViewer(
                  context,
                  url: 'https://example.invalid/noten.pdf',
                  fileName: 'Noten Trompete 1.pdf',
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

  testWidgets('opens as a full-screen page, not as a bottom sheet', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('open'));
    await settle(tester);

    expect(find.byType(PdfViewerPage), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    final route = ModalRoute.of(tester.element(find.byType(PdfViewerPage)));
    expect(route, isA<PageRoute<void>>());
    expect((route! as PageRoute<void>).fullscreenDialog, isTrue);
    expect(find.text('Noten Trompete 1.pdf'), findsOneWidget);

    // Closes with the X.
    await tester.tap(find.byTooltip('Schließen'));
    await settle(tester);
    expect(find.byType(PdfViewerPage), findsNothing);
  });

  testWidgets('a failed download offers retry and opening externally', (tester) async {
    // Widget tests answer every HTTP request with 400.
    await tester.pumpWidget(app());
    await tester.tap(find.text('open'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await settle(tester);

    expect(find.text('PDF konnte nicht geladen werden'), findsOneWidget);
    expect(find.byTooltip('Extern öffnen'), findsOneWidget);
    expect(find.byIcon(AppIcons.refresh), findsOneWidget);
    // No page switch without a document.
    expect(find.byTooltip('Seitenweise blättern'), findsNothing);
  });

  group('print button', () {
    final previousPdfx = PdfxPlatform.instance;
    setUp(() => PdfxPlatform.instance = _FakePdfx());
    tearDown(() {
      PdfxPlatform.instance = previousPdfx;
      PdfViewerPage.debugIsWebOverride = null;
      debugDefaultTargetPlatformOverride = null;
    });

    /// Opens the viewer with a loaded PDF on [platform] (web or app).
    Future<void> openLoaded(WidgetTester tester, TargetPlatform platform, {required bool web}) async {
      PdfViewerPage.debugIsWebOverride = web;
      debugDefaultTargetPlatformOverride = platform;
      await http.runWithClient(() async {
        await tester.pumpWidget(app());
        await tester.tap(find.text('open'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
        await settle(tester);
      }, _PdfClient.new);
    }

    IconButton printButton(WidgetTester tester) => tester.widget<IconButton>(
        find.ancestor(of: find.byIcon(AppIcons.printOutlined), matching: find.byType(IconButton)));

    for (final platform in [TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux]) {
      testWidgets('web on ${platform.name}: "Drucken" next to "Extern öffnen"', (tester) async {
        await openLoaded(tester, platform, web: true);
        expect(find.byTooltip('Drucken'), findsOneWidget);
        expect(printButton(tester).onPressed, isNotNull);
        expect(find.byTooltip('Extern öffnen'), findsOneWidget);
        debugDefaultTargetPlatformOverride = null;
      });

      testWidgets('app on ${platform.name}: "Drucken" instead of "Extern öffnen"', (tester) async {
        await openLoaded(tester, platform, web: false);
        expect(find.byTooltip('Drucken'), findsOneWidget);
        expect(find.byTooltip('Extern öffnen'), findsNothing);
        debugDefaultTargetPlatformOverride = null;
      });
    }

    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      testWidgets('web on ${platform.name} (phone/tablet): unchanged, no print button', (tester) async {
        await openLoaded(tester, platform, web: true);
        expect(find.byTooltip('Drucken'), findsNothing);
        expect(find.byTooltip('Extern öffnen'), findsOneWidget);
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('a failed print shows a message', (tester) async {
      await openLoaded(tester, TargetPlatform.macOS, web: true);
      // No printing plugin in a test: the call fails (covers the error
      // branch only, not the browser's print dialog).
      await tester.tap(find.byTooltip('Drucken'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await settle(tester);
      expect(find.text('Datei konnte nicht gedruckt werden'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
      // Toast timer.
      await tester.pump(const Duration(seconds: 5));
    });
  });

  test('the viewer no longer uses a bottom sheet and offers both modes', () {
    final source = File('lib/features/songs/presentation/widgets/pdf_viewer_page.dart').readAsStringSync();
    expect(source, isNot(contains('showModalBottomSheet')));
    expect(source, contains('fullscreenDialog: true'));
    expect(source, contains('PdfViewPinch('));
    expect(source, contains('scrollDirection: Axis.vertical'));
    expect(source, contains('pageSnapping: true'));
    expect(source, contains('pdfViewModeStorageKey'));

    final opener = File('lib/features/songs/presentation/widgets/song_file_opener.dart').readAsStringSync();
    expect(opener, contains('showPdfViewer(context'));
  });

  test('phones and tablets share the PDF (print from the share sheet)', () {
    final source = File('lib/features/songs/presentation/widgets/pdf_viewer_page.dart').readAsStringSync();
    expect(source, contains('Share.shareXFiles('));
    expect(source, contains("mimeType: 'application/pdf'"));
    expect(source, contains('AppIcons.adaptiveShare'));
    // Mac: print directly (its share menu has no print).
    expect(source, contains('Printing.layoutPdf('));
  });

  test('song file opener opens the full-screen PDF viewer page directly', () {
    final opener = File('lib/features/songs/presentation/widgets/song_file_opener.dart').readAsStringSync();
    expect(opener, contains('await showPdfViewer(context'));
    expect(opener, isNot(contains('showPdfViewerSheet')));
  });
}
