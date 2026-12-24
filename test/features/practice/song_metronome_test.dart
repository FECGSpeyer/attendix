import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/practice/data/metronome_controller.dart';
import 'package:attendix/features/practice/data/metronome_engine.dart';
import 'package:attendix/features/practice/data/practice_settings.dart';
import 'package:attendix/features/practice/presentation/pages/metronome_page.dart';
import 'package:attendix/features/practice/presentation/widgets/metronome_floating_bar.dart';
import 'package:attendix/features/practice/presentation/widgets/song_metronome_row.dart';
import 'package:attendix/features/practice/presentation/widgets/song_tempo_editor.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(ProviderContainer container, Widget child) => UncontrolledProviderScope(
  container: container,
  child: MaterialApp(
    locale: const Locale('de'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
    home: Scaffold(body: child),
  ),
);

ProviderContainer _container() => ProviderContainer(
  overrides: [initialRedesignSettingsProvider.overrideWithValue(const RedesignSettings())],
);

const _song = Song(id: 7, name: 'Tochter Zion', tempoBpm: 92, timeSignature: '4/4');

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({practiceBpmStorageKey: 100});
    MetronomeController.debugAudioOverride = (_) async {};
  });
  tearDown(() => MetronomeController.debugAudioOverride = null);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(393, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('Werk row: starts the metronome in the Werk tempo and opens while it runs', (tester) async {
    phone(tester);
    final container = _container();
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container, const SongMetronomeRow(song: _song)));
    await tester.pumpAndSettle();

    expect(find.text('Metronom'), findsOneWidget);
    expect(find.text('92 BPM · 4/4 · Andante'), findsOneWidget);

    await tester.tap(find.byTooltip('Metronom mit Werktempo starten'));
    await tester.pump();
    final s = container.read(metronomeControllerProvider);
    expect(s.running, isTrue);
    expect(s.song?.songId, 7);
    expect(s.bpm, 92);
    // Opened: −/+ change the tempo of this session only.
    await tester.tap(find.byTooltip('Schneller'));
    await tester.pump();
    expect(container.read(metronomeControllerProvider).bpm, 93);
    expect(container.read(practiceSettingsProvider).bpm, isNot(93));

    await tester.tap(find.byTooltip('Metronom stoppen'));
    await tester.pump();
    expect(container.read(metronomeControllerProvider).running, isFalse);
  });

  testWidgets('Werk row: hidden without tempo or when the tools are hidden', (tester) async {
    expect(showSongMetronome(_song, PracticeToolsMode.auto), isTrue);
    expect(showSongMetronome(_song, PracticeToolsMode.hide), isFalse);
    expect(showSongMetronome(const Song(id: 1, name: 'A', timeSignature: '3/4'), PracticeToolsMode.show), isFalse);
  });

  testWidgets('Werk page closes: its metronome stops', (tester) async {
    phone(tester);
    final container = _container();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      _app(container, const SongMetronomeScope(songId: 7, child: SongMetronomeRow(song: _song))),
    );
    await tester.tap(find.byTooltip('Metronom mit Werktempo starten'));
    await tester.pump();
    expect(container.read(metronomeControllerProvider).running, isTrue);
    await tester.pumpWidget(_app(container, const SizedBox()));
    await tester.pump();
    expect(container.read(metronomeControllerProvider).running, isFalse);
    expect(container.read(metronomeControllerProvider).song, isNull);
  });

  testWidgets('big metronome from the Werk: Werktempo, Langsamer üben, Zurück zu', (tester) async {
    phone(tester);
    final container = _container();
    addTearDown(container.dispose);
    container.read(metronomeControllerProvider.notifier).openSong(MetronomeSongTempo.of(_song)!);
    await tester.pumpWidget(_app(container, const MetronomePage(songId: 7)));
    await tester.pumpAndSettle();

    expect(find.text('Werktempo 92 BPM · 4/4'), findsOneWidget);
    expect(find.text('LANGSAMER ÜBEN'), findsNothing);
    expect(find.text('Langsamer üben'), findsOneWidget);
    expect(find.textContaining('Änderungen gelten nur jetzt'), findsOneWidget);

    await tester.tap(find.text('75 %'));
    await tester.pumpAndSettle();
    expect(container.read(metronomeControllerProvider).bpm, 69);
    expect(find.text('Zurück zu 92'), findsOneWidget);

    await tester.tap(find.text('Zurück zu 92'));
    await tester.pumpAndSettle();
    expect(container.read(metronomeControllerProvider).bpm, 92);
    // The own setting was not touched.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(practiceBpmStorageKey), 100);
  });

  testWidgets('Noten: the bar shows once the Werk metronome was started', (tester) async {
    phone(tester);
    final container = _container();
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container, const MetronomeFloatingBar()));
    expect(find.byKey(const ValueKey('metronome-floating-bar')), findsNothing);

    final c = container.read(metronomeControllerProvider.notifier)..openSong(MetronomeSongTempo.of(_song)!);
    await c.start();
    await tester.pump();
    expect(find.byKey(const ValueKey('metronome-floating-bar')), findsOneWidget);
    expect(find.text('92 BPM · 4/4'), findsOneWidget);

    await tester.tap(find.byTooltip('Metronom stoppen'));
    await tester.pump();
    expect(container.read(metronomeControllerProvider).running, isFalse);
    // Paused, the bar stays to start again.
    expect(find.byTooltip('Start'), findsOneWidget);
  });

  testWidgets('Werk bearbeiten: tempo, time signature and counted note', (tester) async {
    phone(tester);
    final container = _container();
    addTearDown(container.dispose);
    final changes = <(int?, MetronomeMeter?, MetronomeBeat?)>[];
    await tester.pumpWidget(
      _app(
        container,
        SingleChildScrollView(
          child: SongTempoEditor(
            songId: 7,
            songName: 'Tochter Zion',
            onChanged: (bpm, meter, beat) => changes.add((bpm, meter, beat)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Empty: "Probehören" waits for a tempo.
    await tester.tap(find.byTooltip('Schneller'));
    await tester.pump();
    expect(changes.last, (93, null, null));

    await tester.tap(find.text('6/8'));
    await tester.pump();
    // Compound time suggests dotted quarters.
    expect(changes.last, (93, MetronomeMeter.sixEight, MetronomeBeat.dottedQuarter));
    expect(find.text('Tempo bezieht sich auf'), findsOneWidget);

    await tester.tap(find.text('Achtel'));
    await tester.pump();
    expect(changes.last, (93, MetronomeMeter.sixEight, MetronomeBeat.eighth));

    await tester.tap(find.text('4/4'));
    await tester.pump();
    expect(changes.last, (93, MetronomeMeter.fourFour, null));
    expect(find.text('Tempo bezieht sich auf'), findsNothing);

    await tester.enterText(find.byKey(const Key('rd-work-edit-bpm')), '500');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(changes.last.$1, metronomeMaxBpm);

    await tester.tap(find.text('Probehören'));
    await tester.pump();
    final s = container.read(metronomeControllerProvider);
    expect(s.running, isTrue);
    expect(s.bpm, metronomeMaxBpm);
  });
}
