import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/features/songs/presentation/widgets/saved_to_downloads_toast.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ticket #5 (design review): "In Downloads gespeichert" is the floating
/// confirmation of the new design at the bottom, not the old toast at the
/// top over the header.
void main() {
  Future<void> show(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool fromSheet = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.petrol, brightness).copyWith(platform: TargetPlatform.macOS),
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
        home: Scaffold(
          body: Builder(
            builder:
                (context) => Center(
                  child: TextButton(
                    onPressed:
                        fromSheet
                            ? () => showModalBottomSheet<void>(
                              context: context,
                              builder:
                                  (sheet) => SizedBox(
                                    height: 600,
                                    child: Center(
                                      child: TextButton(
                                        onPressed: () => showSavedToDownloads(sheet, '/Users/x/Downloads/violine.pdf'),
                                        child: const Text('save'),
                                      ),
                                    ),
                                  ),
                            )
                            : () => showSavedToDownloads(context, '/Users/x/Downloads/violine.pdf'),
                    child: const Text('go'),
                  ),
                ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    if (fromSheet) {
      await tester.tap(find.text('save'));
      await tester.pumpAndSettle();
    }
  }

  const channel = MethodChannel('de.attendix/open_document');
  TestDefaultBinaryMessenger messenger() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  void reveal(bool shown) => messenger().setMockMethodCallHandler(channel, (call) async => shown);
  tearDown(() => messenger().setMockMethodCallHandler(channel, null));

  testWidgets('floats at the bottom with the toast colours, at most 560 wide', (tester) async {
    await show(tester);

    final bar = find.byType(SnackBar);
    expect(bar, findsOneWidget);
    expect(find.text('In Downloads gespeichert'), findsOneWidget);
    expect(find.text('Im Ordner zeigen'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);

    final rect = tester.getRect(find.descendant(of: bar, matching: find.byType(Material)).first);
    expect(rect.top, greaterThan(800 / 2), reason: 'not over the header');
    expect(rect.width, lessThanOrEqualTo(560));

    final p = rdPalette(RdFarbwelt.petrol, Brightness.light);
    final material = tester.widget<Material>(find.descendant(of: bar, matching: find.byType(Material)).first);
    expect(material.color, p.toastBg);
    final action = tester.widget<TextButton>(
      find.ancestor(of: find.text('Im Ordner zeigen'), matching: find.byType(TextButton)),
    );
    expect(action.style?.foregroundColor?.resolve({}), p.toastAction);
  });

  testWidgets('dark mode uses the dark toast colours', (tester) async {
    await show(tester, brightness: Brightness.dark);
    final p = rdPalette(RdFarbwelt.petrol, Brightness.dark);
    final bar = find.byType(SnackBar);
    final material = tester.widget<Material>(find.descendant(of: bar, matching: find.byType(Material)).first);
    expect(material.color, p.toastBg);
  });

  for (final width in [320.0, 360.0, 390.0]) {
    testWidgets('$width px at 1.6x: no overflow, everything readable', (tester) async {
      await show(tester, size: Size(width, 760), textScale: 1.6);
      expect(tester.takeException(), isNull);
      expect(find.text('In Downloads gespeichert'), findsOneWidget);
      expect(find.text('Im Ordner zeigen'), findsOneWidget);
    });
  }

  testWidgets('"Im Ordner zeigen" closes it', (tester) async {
    await show(tester);
    await tester.tap(find.text('Im Ordner zeigen'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('× closes it', (tester) async {
    await show(tester);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('"Im Ordner zeigen" that opens nothing: a short error says so', (tester) async {
    // The Mac app: Finder answers through the native channel.
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    reveal(false);
    await show(tester);
    await tester.tap(find.text('Im Ordner zeigen'));
    await tester.pumpAndSettle();
    expect(find.text('Der Ordner konnte nicht geöffnet werden.'), findsOneWidget);
    // The toast goes away by itself.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('"Im Ordner zeigen" that works shows no error', (tester) async {
    // The Mac app: Finder answers through the native channel.
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    reveal(true);
    await show(tester);
    await tester.tap(find.text('Im Ordner zeigen'));
    await tester.pumpAndSettle();
    expect(find.text('Der Ordner konnte nicht geöffnet werden.'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('from a bottom sheet (song menu) it shows above the sheet, not behind it', (tester) async {
    // The Mac app: Finder answers through the native channel.
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    reveal(true);
    await show(tester, fromSheet: true);
    // Not the page's bar under the sheet.
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('In Downloads gespeichert'), findsOneWidget);
    // Drawn above the sheet: a tap on "Im Ordner zeigen" reaches the toast.
    final button = find.textContaining(RegExp('Im Ordner zeigen', caseSensitive: false));
    expect(button, findsOneWidget);
    final hit = tester.hitTestOnBinding(tester.getCenter(button));
    expect(hit.path.any((e) => e.target == tester.renderObject(button)), isTrue);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  });
}
