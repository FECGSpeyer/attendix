import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/services/song_file_service.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_logic.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_sync.dart';
import 'package:attendix/features/songs/presentation/pages/work_page.dart';
import 'package:attendix/features/songs/presentation/widgets/work/continue_editing_card.dart';
import 'package:attendix/shared/widgets/components/components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_layout_invariants.dart';

/// "Weiterbearbeiten" (Mac and Windows app) on the smallest phone width with
/// large text: "Erneut hochladen" is not cut and has the size of the
/// actions next to it, "Weiter in Sibelius" on top stays inside its card.
class _FixedSync extends RdSibeliusSync {
  _FixedSync(this.initial);

  final RdSibeliusState initial;

  @override
  RdSibeliusState build() => initial;

  @override
  Future<void> start() async {}
}

const _score = SongFile(fileName: 'Partitur.sib', fileType: '', url: 'https://x/partitur.sib');

const _failed = RdSibeliusCheckout(
  path: '/Users/x/Downloads/Attendix Noten/Orchester/1 Ouvertüre/Partitur.sib',
  tenantId: 7,
  songId: 1,
  userId: 'u1',
  url: 'https://x/partitur.sib',
  storageName: null,
  fileName: 'Partitur.sib',
  hash: 'h',
  modified: 1,
  openedAt: 1,
  failedModified: 1,
  failedAt: 1,
);

final _data = SongDetailData(
  song: const Song(id: 1, name: 'Ouvertüre', files: [_score]),
  tenantType: 'orchestra',
  instruments: const [],
  categories: const [],
  additionalFields: const [],
  history: const [],
  readOnly: false,
);

/// The size the text of [label] is drawn in.
double _fontSize(WidgetTester tester, String label) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
  return paragraph.text.style!.fontSize!;
}

void main() {
  const profile = UiViewportProfile.narrowPhoneLargeText;

  Future<void> pump(WidgetTester tester, Widget child) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    await pumpUiApp(
      tester,
      Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: child)),
      profile: profile,
      overrides: [
        songFileServiceProvider.overrideWith((ref) => SongFileService(ref.watch(supabaseClientProvider), 7)),
        rdSibeliusSyncProvider.overrideWith(() => _FixedSync(const RdSibeliusState(open: [_failed], waiting: [_failed]))),
      ],
    );
  }

  testWidgets('a failed upload at 320 px and 1.6x: "Erneut hochladen" is not cut, 14 like its neighbours', (
    tester,
  ) async {
    await runCapturingFlutterErrors(() async {
      await pump(tester, RdContinueEditingCard(data: _data, files: const [_score]));
      final retry = find.text('Erneut hochladen');
      expect(retry, findsOneWidget);
      final button = tester.getRect(find.ancestor(of: retry, matching: find.byType(OutlinedButton)));
      final text = tester.getRect(retry);
      // The text fits inside the button (no fixed height that cuts it).
      expect(text.top, greaterThanOrEqualTo(button.top));
      expect(text.bottom, lessThanOrEqualTo(button.bottom));
      expect(button.height, greaterThanOrEqualTo(36));
      expect(_fontSize(tester, 'Erneut hochladen'), 14);
      expect(_fontSize(tester, 'Im Ordner zeigen'), 14);
      expectHorizontallyWithinViewport(tester, retry, profile.size);
      expectHorizontallyWithinViewport(tester, find.text('Weiter in Sibelius'), profile.size);
    });
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('"Weiter in Sibelius" on top stays inside its card at 320 px and 1.6x, also longer in English', (
    tester,
  ) async {
    await runCapturingFlutterErrors(() async {
      for (final label in ['Weiter in Sibelius', 'Continue in Sibelius']) {
        await pump(tester, rdWorkPartCardForTest(title: 'Partitur', detail: 'SIB', continueLabel: label));
        final button = find.byType(FilledButton);
        expect(button, findsOneWidget);
        expectHorizontallyWithinViewport(tester, button, profile.size);
        final card = tester.getRect(find.byType(RdCard));
        expect(tester.getRect(button).right, lessThanOrEqualTo(card.right));
      }
    });
    debugDefaultTargetPlatformOverride = null;
  });
}
