import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/features/practice/data/practice_visibility.dart';
import 'package:attendix/features/practice/data/tuner_instruments.dart';
import 'package:attendix/features/practice/data/tuner_providers.dart';
import 'package:attendix/features/practice/presentation/widgets/practice_section.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:attendix/shared/widgets/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Üben: both tiles are equally high when a subtitle wraps', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        initialRedesignSettingsProvider.overrideWithValue(const RedesignSettings()),
        practiceToolsVisibleProvider.overrideWithValue(true),
        // Long name: "Altsaxophon · a′ = 440 Hz" wraps on a phone.
        tunerInstrumentProvider.overrideWithValue(tunerInstrumentById('alto_saxophone')),
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
        home: const Scaffold(
          body: Padding(padding: EdgeInsets.all(16), child: SingleChildScrollView(child: PracticeSection())),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final cards = find.byType(RdCard);
    expect(cards, findsNWidgets(2));
    final metronome = tester.getSize(cards.at(0));
    final tuner = tester.getSize(cards.at(1));
    expect(find.text('Altsaxophon · a′ = 440 Hz'), findsOneWidget);
    expect(metronome.height, tuner.height);
  });
}
