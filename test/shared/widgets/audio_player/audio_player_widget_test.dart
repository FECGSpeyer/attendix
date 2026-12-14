import 'package:attendix/core/theme/app_icons.dart';
import 'package:attendix/core/services/audio_player/audio_player_service.dart';
import 'package:attendix/core/services/audio_player/audio_player_state.dart';
import 'package:attendix/shared/widgets/audio_player/audio_player_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/beta_event_alignment_fixture.dart' show loadBetaEventFixtureFonts;

class _StubService extends AudioPlayerService {
  _StubService(this._state);
  AudioPlayerState _state;

  @override
  AudioPlayerState build() => _state;

  void setForTest(AudioPlayerState s) {
    _state = s;
    state = s;
  }
}

Widget _harness({required AudioPlayerState initial}) {
  final stub = _StubService(initial);
  return ProviderScope(
    overrides: [
      audioPlayerServiceProvider.overrideWith(() => stub),
    ],
    child: const MaterialApp(
      home: Scaffold(body: AudioPlayerWidget()),
    ),
  );
}

void main() {
  group('AudioPlayerWidget', () {
    testWidgets('renders nothing when no file is loaded', (tester) async {
      await tester.pumpWidget(_harness(initial: const AudioPlayerState()));
      expect(find.byType(Slider), findsNothing);
      expect(find.byIcon(AppIcons.playCircleFill), findsNothing);
    });

    testWidgets('shows song title and current/total time when a file is loaded',
        (tester) async {
      await tester.pumpWidget(_harness(
        initial: const AudioPlayerState(
          currentUrl: 'https://example.com/a.mp3',
          currentFileName: 'a.mp3',
          currentSongName: 'Konzert in D',
          isPlaying: true,
          currentTime: Duration(seconds: 12),
          duration: Duration(minutes: 3, seconds: 30),
        ),
      ));

      expect(find.text('Konzert in D'), findsOneWidget);
      expect(find.text('0:12'), findsOneWidget);
      expect(find.text('3:30'), findsOneWidget);
      expect(find.byIcon(AppIcons.pauseCircleFilled), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
    });

    testWidgets('320 px at 1.6x: title not cut off, times on one line', (tester) async {
      // The app font (Roboto), not the block font of tests: real widths.
      await tester.runAsync(loadBetaEventFixtureFonts);
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final stub = _StubService(const AudioPlayerState(
        currentUrl: 'https://example.com/a.mp3',
        currentFileName: 'a.mp3',
        currentSongName: 'Festliche Ouvertüre',
        isPlaying: true,
        currentTime: Duration(minutes: 12, seconds: 34),
        duration: Duration(minutes: 15, seconds: 2),
      ));
      await tester.pumpWidget(ProviderScope(
        overrides: [audioPlayerServiceProvider.overrideWith(() => stub)],
        child: MaterialApp(
          theme: ThemeData(fontFamily: 'Roboto'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: const Scaffold(bottomNavigationBar: AudioPlayerWidget(largeClose: true)),
        ),
      ));

      expect(tester.takeException(), isNull);
      // Times: one line each (the 10 px label at 1.6x is 16 px high).
      for (final time in ['12:34', '15:02']) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(time));
        expect(paragraph.size.height, lessThan(10 * 1.6 * 2), reason: time);
        expect(paragraph.didExceedMaxLines, isFalse, reason: time);
      }
      // Title: its row is as high as the text (not clipped to 22 px).
      final title = find.text('Festliche Ouvertüre');
      final line = tester.renderObject<RenderParagraph>(title).size.height;
      final row = tester.getSize(find.ancestor(of: title, matching: find.byType(ConstrainedBox)).first).height;
      expect(row, greaterThanOrEqualTo(line));
      expect(line, greaterThan(22));
      expect(find.byType(Slider), findsOneWidget);
      expect(tester.getSize(find.byType(Slider)).width, greaterThan(60));
    });

    testWidgets('falls back to file name when songName is empty',
        (tester) async {
      await tester.pumpWidget(_harness(
        initial: const AudioPlayerState(
          currentUrl: 'https://example.com/foo.mp3',
          currentFileName: 'foo.mp3',
          duration: Duration(minutes: 1),
        ),
      ));

      expect(find.text('foo.mp3'), findsOneWidget);
    });
  });
}
