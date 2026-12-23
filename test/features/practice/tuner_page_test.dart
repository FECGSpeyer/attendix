import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/features/practice/data/microphone.dart';
import 'package:attendix/features/practice/data/practice_settings.dart';
import 'package:attendix/features/practice/data/tuner_providers.dart';
import 'package:attendix/features/practice/presentation/pages/tuner_page.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMic implements TunerMicrophone {
  _FakeMic({this.problem});

  final MicrophoneProblem? problem;
  StreamController<Float64List>? controller;
  int starts = 0;

  @override
  int get sampleRate => 44100;

  @override
  Future<Stream<Float64List>> start() async {
    starts++;
    if (problem != null) throw MicrophoneException(problem!);
    controller = StreamController<Float64List>();
    return controller!.stream;
  }

  void play(double hz) {
    final n = 44100 ~/ 2;
    final out = Float64List(n);
    for (var i = 0; i < n; i++) {
      out[i] = 0.5 * math.sin(2 * math.pi * hz * i / 44100);
    }
    controller!.add(out);
  }

  /// Plays [hz] and lets the page show it.
  Future<void> playAndShow(WidgetTester tester, double hz) async {
    play(hz);
    await tester.pump();
    await tester.pump();
  }

  @override
  Future<void> stop() async {
    await controller?.close();
    controller = null;
  }

  @override
  Future<void> dispose() => stop();
}

Widget _app(_FakeMic mic) => ProviderScope(
  overrides: [
    initialRedesignSettingsProvider.overrideWithValue(const RedesignSettings()),
    tunerMicrophoneFactoryProvider.overrideWithValue(() => mic),
    ownTunerInstrumentProvider.overrideWithValue(null),
  ],
  child: MaterialApp(
    locale: const Locale('de'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
    home: const TunerPage(),
  ),
);

Future<void> _pump(WidgetTester tester, _FakeMic mic) async {
  tester.view.physicalSize = const Size(393, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(mic));
  await tester.pumpAndSettle();
}

String _note(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('tuner-note'))).data!;

void main() {
  testWidgets('Violine: detects the string and says what to do', (tester) async {
    SharedPreferences.setMockInitialValues({practiceTunerInstrumentStorageKey: 'violin'});
    final mic = _FakeMic();
    await _pump(tester, mic);

    expect(find.text('Stimmgerät'), findsOneWidget);
    expect(find.text('Violine'), findsOneWidget);
    expect(find.text('Spiel einen Ton'), findsOneWidget);
    expect(mic.starts, 1);
    for (final string in ['G', 'D', 'A', 'E']) {
      expect(find.bySemanticsLabel(RegExp('Saite $string stimmen')), findsOneWidget, reason: string);
    }

    // A slightly low A string.
    await mic.playAndShow(tester, 436);
    expect(_note(tester), 'A');
    expect(find.textContaining('Zu tief'), findsOneWidget);
    expect(find.textContaining('Saite etwas fester spannen'), findsOneWidget);

    await mic.playAndShow(tester, 440);
    expect(find.text('Gestimmt'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Spiel einen Ton'), findsOneWidget);
  });

  testWidgets('Klarinette shows the written note', (tester) async {
    SharedPreferences.setMockInitialValues({practiceTunerInstrumentStorageKey: 'clarinet'});
    final mic = _FakeMic();
    await _pump(tester, mic);

    expect(find.text('Orchester-A'), findsOneWidget);
    expect(find.text('Blasorchester-B'), findsOneWidget);
    // Concert B♭ = written C.
    await mic.playAndShow(tester, 466.16);
    expect(_note(tester), 'C');
    expect(find.textContaining('klingt B · 466'), findsOneWidget);

    await tester.tap(find.text('Klingend'));
    await tester.pumpAndSettle();
    await mic.playAndShow(tester, 466.16);
    expect(_note(tester), 'B');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(practiceShowWrittenStorageKey), isFalse);
  });

  testWidgets('denied microphone shows a hint and retry', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final mic = _FakeMic(problem: MicrophoneProblem.denied);
    await _pump(tester, mic);

    expect(find.text('Chromatisch'), findsWidgets);
    expect(find.text('Erneut versuchen'), findsOneWidget);
    await tester.tap(find.text('Erneut versuchen'));
    await tester.pumpAndSettle();
    expect(mic.starts, 2);
  });

  testWidgets('Kammerton can be changed', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _pump(tester, _FakeMic());

    await tester.tap(find.byKey(const ValueKey('tuner-a4')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('442 Hz').last);
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(practiceA4StorageKey), 442);
  });
}
