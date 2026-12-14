import 'dart:convert';
import 'dart:io';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/providers/connectivity_provider.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/services/song_file_service.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_logic.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_sync.dart';
import 'package:attendix/features/songs/presentation/widgets/work/continue_editing_card.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/source_reader.dart';
import '../../mocks/supabase_mocks.dart';

const _day = 24 * 60 * 60 * 1000;

RdSibeliusCheckout _copy(
  String path, {
  String userId = 'u1',
  String hash = 'h',
  int modified = 1000,
  int? openedAt,
  int? failedModified,
  String fileName = 'Partitur.sib',
  String url = 'https://x/partitur.sib',
}) => RdSibeliusCheckout(
  path: path,
  tenantId: 7,
  songId: 1,
  userId: userId,
  url: url,
  storageName: null,
  fileName: fileName,
  hash: hash,
  modified: modified,
  openedAt: openedAt,
  failedModified: failedModified,
  failedAt: failedModified == null ? null : 1,
  failCount: failedModified == null ? 0 : 1,
);

ProviderContainer _container() {
  final auth = MockGoTrueClient();
  setupMockUser(auth, userId: 'u1');
  return ProviderContainer(
    overrides: [
      supabaseClientProvider.overrideWithValue(createMockSupabaseClient(auth: auth)),
      connectivityProvider.overrideWith((ref) => const Stream<bool>.empty()),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('checkouts do not stay forever', () {
    final now = DateTime(2026, 12, 14).millisecondsSinceEpoch;

    test('a copy missing for a minute is let go, a short gap (Sibelius saving) is not', () {
      final copy = _copy('/a.sib', modified: now);
      expect(rdSibeliusCheckoutStale(copy, now, missingSince: now - 10 * 1000), isFalse);
      expect(rdSibeliusCheckoutStale(copy, now, missingSince: now - rdSibeliusMissingGrace.inMilliseconds), isTrue);
    });

    test('an idle copy is let go after two weeks unless a save waits for upload', () {
      final idle = now - rdSibeliusIdleLimit.inMilliseconds;
      expect(rdSibeliusCheckoutStale(_copy('/a.sib', modified: idle), now), isTrue);
      expect(rdSibeliusCheckoutStale(_copy('/a.sib', modified: idle, openedAt: now - _day), now), isFalse);
      expect(rdSibeliusCheckoutStale(_copy('/a.sib', modified: idle, failedModified: idle), now), isFalse);
    });

    test('when it was opened survives a restart', () {
      final copy = _copy('/a.sib', openedAt: 12345);
      final restored = rdSibeliusStateFromJson(rdSibeliusStateJson([copy], const {}));
      expect(restored.checkouts.single.openedAt, 12345);
      expect(rdSibeliusStateFromJson(rdSibeliusStateJson([_copy('/b.sib')], const {})).checkouts.single.openedAt, isNull);
    });
  });

  group('RdSibeliusSync (Mac app)', () {
    late Directory dir;

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      dir = Directory.systemTemp.createTempSync('t8_sibelius');
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      dir.deleteSync(recursive: true);
    });

    Future<ProviderContainer> start(List<RdSibeliusCheckout> copies) async {
      SharedPreferences.setMockInitialValues({'rd_sibelius_state_v1': rdSibeliusStateJson(copies, const {})});
      final container = _container();
      addTearDown(container.dispose);
      await container.read(rdSibeliusSyncProvider.notifier).start();
      return container;
    }

    test('only own open copies show; "Bearbeitung abschließen" lets the copy go and keeps the file', () async {
      final file = File('${dir.path}/Partitur.sib')..writeAsStringSync('score');
      final now = DateTime.now().millisecondsSinceEpoch;
      final own = _copy(file.path, modified: now, openedAt: now);
      final other = _copy('${dir.path}/Other.sib', userId: 'u2', modified: now);
      final container = await start([own, other]);
      final sync = container.read(rdSibeliusSyncProvider.notifier);

      expect([for (final c in container.read(rdSibeliusSyncProvider).open) c.path], [file.path]);

      await sync.finish(file.path);
      expect(container.read(rdSibeliusSyncProvider).open, isEmpty);
      expect(file.existsSync(), isTrue);
      final stored = (await SharedPreferences.getInstance()).getString('rd_sibelius_state_v1');
      expect([for (final c in rdSibeliusStateFromJson(stored).checkouts) c.path], [other.path]);
    });

    test('changes not uploaded yet are recognised before finishing', () async {
      final file = File('${dir.path}/Partitur.sib')..writeAsStringSync('score');
      final now = DateTime.now().millisecondsSinceEpoch;
      final hash = sha256.convert(utf8.encode('score')).toString();
      final container = await start([
        _copy(file.path, hash: hash, modified: now),
        _copy('${dir.path}/Wartet.sib', modified: now, failedModified: now),
      ]);
      final sync = container.read(rdSibeliusSyncProvider.notifier);

      expect(await sync.hasChangesNotUploaded(file.path), isFalse);
      file.writeAsStringSync('score, saved in Sibelius');
      expect(await sync.hasChangesNotUploaded(file.path), isTrue);
      expect(await sync.hasChangesNotUploaded('${dir.path}/Wartet.sib'), isTrue);
    });

    test('idle copies and copies whose folder is gone are let go on the next comparison', () async {
      final file = File('${dir.path}/Partitur.sib')..writeAsStringSync('score');
      final now = DateTime.now().millisecondsSinceEpoch;
      final modified = file.statSync().modified.millisecondsSinceEpoch;
      final container = await start([
        _copy(file.path, modified: modified, openedAt: now),
        _copy('${dir.path}/Alt.sib', modified: now - 15 * _day, openedAt: now - 15 * _day),
        _copy('${dir.path}/weg/Weg.sib', modified: now),
      ]);
      await container.read(rdSibeliusSyncProvider.notifier).scanNow();

      expect([for (final c in container.read(rdSibeliusSyncProvider).open) c.path], [file.path]);
    });

    test('an idle copy saved meanwhile (app closed) is not let go before its save is compared', () async {
      final file = File('${dir.path}/Partitur.sib')..writeAsStringSync('saved while the app was closed');
      final old = DateTime.now().millisecondsSinceEpoch - 15 * _day;
      final container = await start([_copy(file.path, modified: old, openedAt: old)]);
      await container.read(rdSibeliusSyncProvider.notifier).scanNow();

      expect(container.read(rdSibeliusSyncProvider).open, hasLength(1));
      expect(await container.read(rdSibeliusSyncProvider.notifier).hasChangesNotUploaded(file.path), isTrue);
    });

    test('only the own copy is finished', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final container = await start([_copy('${dir.path}/Fremd.sib', userId: 'u2', modified: now)]);
      await container.read(rdSibeliusSyncProvider.notifier).finish('${dir.path}/Fremd.sib');
      final stored = (await SharedPreferences.getInstance()).getString('rd_sibelius_state_v1');
      expect(rdSibeliusStateFromJson(stored).checkouts, hasLength(1));
    });
  });

  group('"Weiterbearbeiten" card', () {
    const score = SongFile(fileName: 'Partitur.sib', fileType: '', url: 'https://x/partitur.sib');
    const word = SongFile(fileName: 'Programmheft.docx', fileType: '', url: 'https://x/programmheft.docx');
    final data = SongDetailData(
      song: const Song(id: 1, name: 'Ouvertüre', files: [score, word]),
      tenantType: 'orchestra',
      instruments: const [],
      categories: const [],
      additionalFields: const [],
      history: const [],
      readOnly: false,
    );

    Future<void> pump(WidgetTester tester, RdSibeliusState state) async {
      final auth = MockGoTrueClient();
      setupMockUser(auth, userId: 'u1');
      final client = createMockSupabaseClient(auth: auth);
      await tester.pumpWidget(
        ProviderScope(
          // A fresh scope for every state.
          key: UniqueKey(),
          overrides: [
            supabaseClientProvider.overrideWithValue(client),
            songFileServiceProvider.overrideWithValue(SongFileService(client, 7)),
            rdSibeliusSyncProvider.overrideWith(() => _FixedSync(state)),
          ],
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: SingleChildScrollView(child: RdContinueEditingCard(data: data, files: const [score, word]))),
          ),
        ),
      );
      await tester.pump();
    }

    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.macOS);
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    testWidgets('lists the open files with "Weiter in Sibelius" and "Weiter in Word"', (tester) async {
      await pump(
        tester,
        RdSibeliusState(
          open: [
            _copy('/a/Partitur.sib'),
            _copy('/a/Programmheft.docx', fileName: 'Programmheft.docx', url: 'https://x/programmheft.docx'),
          ],
        ),
      );
      expect(find.text('WEITERBEARBEITEN'), findsOneWidget);
      expect(find.text('Weiter in Sibelius'), findsOneWidget);
      expect(find.text('Weiter in Word'), findsOneWidget);
      expect(find.text('Erneut hochladen'), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('shows "Lädt hoch …" and a failed upload with "Erneut hochladen"', (tester) async {
      await pump(tester, RdSibeliusState(open: [_copy('/a/Partitur.sib')], uploading: const {'/a/Partitur.sib'}));
      expect(find.text('Lädt hoch …'), findsOneWidget);

      await pump(tester, RdSibeliusState(open: [_copy('/a/Partitur.sib', failedModified: 5)]));
      expect(find.textContaining('Noch nicht hochgeladen'), findsOneWidget);
      expect(find.text('Erneut hochladen'), findsOneWidget);
      expect(find.text('Im Ordner zeigen'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('is gone when nothing is open; a conflict is noted until closed', (tester) async {
      await pump(tester, const RdSibeliusState());
      expect(find.byKey(const Key('rd-continue-editing')), findsNothing);

      const conflict = RdSibeliusConflict(
        tenantId: 7,
        songId: 1,
        fileName: 'Partitur.sib',
        copyName: 'Partitur (aus Sibelius).sib',
      );
      await pump(tester, const RdSibeliusState(conflicts: [conflict]));
      expect(find.textContaining('Partitur (aus Sibelius).sib'), findsOneWidget);
      await tester.tap(find.byTooltip('Ausblenden'));
      await tester.pump();
      expect(find.byKey(const Key('rd-continue-editing')), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  test('UI texts stay short: no explanations, no "Mac", "Finder" or "Abgleich"', () {
    final de = jsonDecode(File('lib/l10n/fragments/redesign.json').readAsStringSync()) as Map<String, dynamic>;
    final files = ((de['de'] as Map)['redesign'] as Map)['files'] as Map;
    final texts = [
      for (final e in files.entries)
        if ((e.key as String).startsWith('continue') || e.key == 'sibeliusWaiting' || e.key == 'sibeliusSaveFailed')
          e.value as String,
    ];
    expect(texts.length, greaterThan(10));
    for (final text in texts) {
      for (final word in ['Mac', 'Finder', 'Abgleich', 'zweite Kopie', 'dieselbe Datei', 'online bist']) {
        expect(text.contains(word), isFalse, reason: '"$text" contains "$word"');
      }
    }
  });

  test('the cards on top open a Sibelius score through the kept copy', () {
    final page = readDartLibrary('lib/features/songs/presentation/pages/work_page.dart');
    final calls = RegExp(r'rdOpenWorkFile\(context, ref, song, [\w.]+(, editable: [^)]+)?\)').allMatches(page).toList();
    expect(calls, hasLength(4));
    for (final call in calls) {
      expect(call.group(1), isNotNull, reason: call.group(0));
    }
    final actions = readDartLibrary('lib/features/songs/presentation/widgets/work/work_file_actions.dart');
    expect(actions, contains('if (editable != null && (rdOpensInSibelius(file) || rdReadOpenCopy('));
  });
}

class _FixedSync extends RdSibeliusSync {
  _FixedSync(this.initial);

  final RdSibeliusState initial;

  @override
  RdSibeliusState build() => initial;

  @override
  Future<void> start() async {}
}
