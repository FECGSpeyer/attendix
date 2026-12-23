import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/features/practice/data/practice_settings.dart';
import 'package:attendix/features/practice/presentation/pages/metronome_page.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app() => ProviderScope(
      overrides: [initialRedesignSettingsProvider.overrideWithValue(const RedesignSettings())],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
        home: const MetronomePage(),
      ),
    );

String _bpm(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('metronome-bpm'))).data!;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({practiceBpmStorageKey: 100}));

  testWidgets('Metronom: shows the stored tempo and changes it', (tester) async {
    tester.view.physicalSize = const Size(393, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Metronom'), findsOneWidget);
    expect(_bpm(tester), '100');
    expect(find.text('BPM · Andante'), findsOneWidget);

    await tester.tap(find.byTooltip('Schneller'));
    await tester.pumpAndSettle();
    expect(_bpm(tester), '101');

    await tester.tap(find.text('3/4'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(practiceMeterStorageKey), '3/4');
    expect(prefs.getInt(practiceBpmStorageKey), 101);

    for (final label in ['TAKT', 'UNTERTEILUNG', 'Klang', 'Erste Zählzeit betonen', 'Tippen', 'Start']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
  });
}
