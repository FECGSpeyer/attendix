import 'dart:async';
import 'dart:io';

import 'package:attendix/core/theme/app_icons.dart';
import 'package:attendix/core/services/native/native_file_service.dart';
import 'package:attendix/features/songs/presentation/widgets/pdf_viewer_page.dart';
import 'package:attendix/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pdfx/pdfx.dart';
// ignore: implementation_imports
import 'package:pdfx/src/renderer/interfaces/platform.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _pdfContent = '%PDF-1.4 Noten';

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

/// Opens every PDF as [_FakeDocument]. Like pdf.js on the web, it takes
/// over the buffer it gets: afterwards the caller's list is unusable
/// (here: zeroed, a detached buffer cannot be made in the VM).
class _FakePdfx extends PdfxPlatform {
  final opened = <Uint8List>[];

  @override
  Future<PdfDocument> openAsset(String name, {String? password}) async => _FakeDocument();

  @override
  Future<PdfDocument> openData(FutureOr<Uint8List> data, {String? password}) async {
    final bytes = await data;
    opened.add(bytes);
    bytes.fillRange(0, bytes.length, 0);
    return _FakeDocument();
  }

  @override
  Future<PdfDocument> openFile(String filePath, {String? password}) async => _FakeDocument();
}

class _ChurchPrinters implements ChurchPrinting {
  final printed = <String>[];

  @override
  Future<bool> available() async => true;

  @override
  Future<bool> print(Uint8List pdf, String name) async {
    printed.add(name);
    return true;
  }
}

/// Answers every request with [body].
class _PdfClient extends http.BaseClient {
  _PdfClient([this.body = _pdfContent]);

  final String body;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(Stream.value(Uint8List.fromList(body.codeUnits)), 200);
}

/// Runs [body] with [client] for HTTP. `PdfDocument.openData` first checks
/// the real operating system without waiting for it; on Linux (CI) that
/// check fails as an uncaught error although [_FakePdfx] opens the PDF.
/// Only that error is dropped.
Future<void> _withPdf(Future<void> Function() body, http.Client Function() client) {
  final zone = Zone.current.fork(
    specification: ZoneSpecification(
      handleUncaughtError: (self, parent, zone, error, stack) {
        if (error is PlatformNotSupportedException) return;
        parent.handleUncaughtError(zone, error, stack);
      },
    ),
  );
  return zone.run(() => http.runWithClient(body, client));
}

/// PDF_SCROLL: the PDF viewer is a full-screen page (no bottom sheet whose
/// drag-to-close gesture takes the vertical swipes) with a scroll and a
/// page-by-page mode.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Widget app() => ProviderScope(child: MaterialApp(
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
      ));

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
    late PdfxPlatform previousPdfx;
    late _FakePdfx pdfx;
    setUp(() {
      previousPdfx = PdfxPlatform.instance;
      pdfx = _FakePdfx();
      PdfxPlatform.instance = pdfx;
    });
    tearDown(() {
      PdfxPlatform.instance = previousPdfx;
      PdfViewerPage.debugIsWebOverride = null;
      PdfViewerPage.debugPrintOverride = null;
      debugDefaultTargetPlatformOverride = null;
    });

    /// Opens the viewer with a loaded PDF on [platform] (web or app).
    Future<void> openLoaded(
      WidgetTester tester,
      TargetPlatform platform, {
      required bool web,
      String body = _pdfContent,
    }) async {
      PdfViewerPage.debugIsWebOverride = web;
      debugDefaultTargetPlatformOverride = platform;
      await _withPdf(() async {
        await tester.pumpWidget(app());
        await tester.tap(find.text('open'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
        await settle(tester);
      }, () => _PdfClient(body));
    }

    IconButton printButton(WidgetTester tester) => tester.widget<IconButton>(
        find.ancestor(of: find.byIcon(AppIcons.printOutlined), matching: find.byType(IconButton)));

    /// Lets the toast run out, so no timer is left at the end of the test.
    Future<void> finish(WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = null;
      await tester.pump(const Duration(seconds: 5));
    }

    const failed = 'Datei konnte nicht gedruckt werden';

    for (final platform in [TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux]) {
      testWidgets('web on ${platform.name}: "Drucken" instead of "Extern öffnen"', (tester) async {
        await openLoaded(tester, platform, web: true);
        expect(find.byTooltip('Drucken'), findsOneWidget);
        expect(printButton(tester).onPressed, isNotNull);
        expect(find.byTooltip('Extern öffnen'), findsNothing);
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
      testWidgets('app on ${platform.name}: "Teilen", no "Extern öffnen"', (tester) async {
        await openLoaded(tester, platform, web: false);
        expect(find.byTooltip('Teilen'), findsOneWidget);
        expect(find.byTooltip('Extern öffnen'), findsNothing);
        debugDefaultTargetPlatformOverride = null;
      });

      testWidgets('web on ${platform.name} (phone/tablet): unchanged, no print button', (tester) async {
        await openLoaded(tester, platform, web: true);
        expect(find.byTooltip('Drucken'), findsNothing);
        expect(find.byTooltip('Extern öffnen'), findsOneWidget);
        debugDefaultTargetPlatformOverride = null;
      });
    }

    for (final web in [false, true]) {
      testWidgets('church printers: print also on the iPhone (web: $web)', (tester) async {
        final church = _ChurchPrinters();
        NativeFileService.churchPrinting = church;
        addTearDown(NativeFileService.debugReset);
        await openLoaded(tester, TargetPlatform.iOS, web: web);
        await http.runWithClient(() async {
          await tester.tap(find.byTooltip('Drucken'));
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
          await settle(tester);
        }, _PdfClient.new);
        expect(church.printed, hasLength(1));
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('web: prints its own copy, also twice, after pdf.js took the buffer', (tester) async {
      final printed = <Uint8List>[];
      PdfViewerPage.debugPrintOverride = (bytes, name) async {
        printed.add(Uint8List.fromList(bytes));
        return true;
      };
      await openLoaded(tester, TargetPlatform.macOS, web: true);
      // The buffer given to the viewer is gone ...
      expect(pdfx.opened.single.every((b) => b == 0), isTrue);

      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('Drucken'));
        await settle(tester);
      }
      // ... but print still gets the whole PDF, each time.
      expect(printed, hasLength(2));
      for (final bytes in printed) {
        expect(String.fromCharCodes(bytes), _pdfContent);
      }
      expect(find.text(failed), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('a second tap while the dialog is open does not print again', (tester) async {
      var calls = 0;
      final dialog = Completer<bool>();
      PdfViewerPage.debugPrintOverride = (bytes, name) {
        calls++;
        return dialog.future;
      };
      await openLoaded(tester, TargetPlatform.windows, web: true);

      await tester.tap(find.byTooltip('Drucken'));
      await tester.pump();
      expect(printButton(tester).onPressed, isNull);
      await tester.tap(find.byTooltip('Drucken'), warnIfMissed: false);
      await tester.pump();
      expect(calls, 1);

      dialog.complete(true);
      await settle(tester);
      expect(printButton(tester).onPressed, isNotNull);
      debugDefaultTargetPlatformOverride = null;
    });

    for (final web in [true, false]) {
      testWidgets('${web ? 'web' : 'app'}: cancelling the dialog shows no error', (tester) async {
        String? printedName;
        PdfViewerPage.debugPrintOverride = (bytes, name) async {
          printedName = name;
          return false;
        };
        await openLoaded(tester, TargetPlatform.macOS, web: web);
        await tester.tap(find.byTooltip('Drucken'));
        await settle(tester);

        expect(printedName, 'Noten Trompete 1.pdf');
        expect(find.text(failed), findsNothing);
        expect(printButton(tester).onPressed, isNotNull);
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('an empty PDF is not sent to the printer and shows a message', (tester) async {
      var calls = 0;
      PdfViewerPage.debugPrintOverride = (bytes, name) async {
        calls++;
        return true;
      };
      await openLoaded(tester, TargetPlatform.macOS, web: true, body: '');
      await tester.tap(find.byTooltip('Drucken'));
      await settle(tester);

      expect(calls, 0);
      expect(find.text(failed), findsOneWidget);
      expect(printButton(tester).onPressed, isNotNull);
      await finish(tester);
    });

    testWidgets('web: a print that never opens times out with a message', (tester) async {
      PdfViewerPage.debugPrintOverride = (bytes, name) => Completer<bool>().future;
      await openLoaded(tester, TargetPlatform.macOS, web: true);
      await tester.tap(find.byTooltip('Drucken'));
      await tester.pump();
      expect(printButton(tester).onPressed, isNull);

      await tester.pump(PdfViewerPage.webPrintTimeout + const Duration(seconds: 1));
      await settle(tester);
      expect(find.text(failed), findsOneWidget);
      // Never stays locked.
      expect(printButton(tester).onPressed, isNotNull);
      await finish(tester);
    });

    testWidgets('a failed print shows a message', (tester) async {
      PdfViewerPage.debugPrintOverride = (bytes, name) async => throw StateError('no printer');
      await openLoaded(tester, TargetPlatform.macOS, web: true);
      await tester.tap(find.byTooltip('Drucken'));
      await settle(tester);
      expect(find.text(failed), findsOneWidget);
      expect(printButton(tester).onPressed, isNotNull);
      await finish(tester);
    });

    testWidgets('a PDF without a file name prints as datei.pdf', (tester) async {
      String? printedName;
      PdfViewerPage.debugPrintOverride = (bytes, name) async {
        printedName = name;
        return true;
      };
      PdfViewerPage.debugIsWebOverride = true;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      await _withPdf(() async {
        await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const PdfViewerPage(url: 'https://example.invalid/x', fileName: ' '),
          ),
        ));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
        await settle(tester);
      }, _PdfClient.new);
      await tester.tap(find.byTooltip('Drucken'));
      await settle(tester);
      expect(printedName, 'datei.pdf');
      debugDefaultTargetPlatformOverride = null;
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
