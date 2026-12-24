import 'package:attendix/shared/widgets/dialogs/native_app_ad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('store follows the user agent like Ionic', () {
    final ios = NativeAppAdStore.forUserAgent(isIos: true);
    expect(ios.name, 'App Store');
    expect(ios.url, contains('apps.apple.com'));
    final other = NativeAppAdStore.forUserAgent(isIos: false);
    expect(other.name, 'Play Store');
    expect(other.url, contains('play.google.com'));
  });

  testWidgets('dialog shows the Ionic texts and closes with "Später"',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showNativeAppAdDialog(
            context,
            NativeAppAdStore.forUserAgent(isIos: false),
          ),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Attendix als App verfügbar!'), findsOneWidget);
    expect(find.textContaining('Jetzt im Play Store herunterladen!'),
        findsOneWidget);
    expect(find.text('Zum Play Store'), findsOneWidget);

    await tester.tap(find.text('Später'));
    await tester.pumpAndSettle();
    expect(find.text('Attendix als App verfügbar!'), findsNothing);
  });

  test('Windows download points at the installer of the newest release', () {
    expect(windowsAppDownloadUrl,
        'https://github.com/FECGSpeyer/attendix/releases/latest/download/Attendix-Setup.exe');
    // Outside the browser (tests, apps) never a Windows browser.
    expect(isWindowsBrowser, isFalse);
  });

  testWidgets('Windows hint offers the download and closes with "Später"',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showWindowsAppAdDialog(context),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Attendix gibt es jetzt für Windows'), findsOneWidget);
    expect(find.textContaining('Sibelius oder Word'), findsOneWidget);
    expect(find.text('Jetzt herunterladen'), findsOneWidget);

    await tester.tap(find.text('Später'));
    await tester.pumpAndSettle();
    expect(find.text('Attendix gibt es jetzt für Windows'), findsNothing);
  });
}
