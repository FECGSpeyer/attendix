import 'dart:async';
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
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent, AuthState;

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

/// Signs in `u1`; [signIn] switches the account (as a sign-in on the device).
({ProviderContainer container, void Function(String userId) signIn}) _signedIn() {
  final auth = MockGoTrueClient();
  setupMockUser(auth, userId: 'u1');
  final changes = StreamController<AuthState>.broadcast();
  final container = ProviderContainer(
    overrides: [
      supabaseClientProvider.overrideWithValue(createMockSupabaseClient(auth: auth)),
      authStateProvider.overrideWith((ref) => changes.stream),
      connectivityProvider.overrideWith((ref) => const Stream<bool>.empty()),
    ],
  );
  container.listen(authStateProvider, (_, _) {});
  return (
    container: container,
    signIn: (userId) {
      setupMockUser(auth, userId: userId);
      changes.add(const AuthState(AuthChangeEvent.signedIn, null));
    },
  );
}

/// Hands out [bytes] for every file (no network).
class _FakeFiles extends Fake implements SongFileService {
  _FakeFiles(this.bytes);

  final Uint8List bytes;

  @override
  int? get tenantId => 7;

  @override
  Future<Uint8List?> downloadFileBytes(String url) async => bytes;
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

    test('a short gap while saving a copy idle for two weeks does not let it go', () {
      final idle = now - 15 * _day;
      final copy = _copy('/a.sib', modified: idle, openedAt: idle);
      expect(rdSibeliusCheckoutStale(copy, now), isTrue);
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
      expect(
        rdSibeliusStateFromJson(rdSibeliusStateJson([_copy('/b.sib')], const {})).checkouts.single.openedAt,
        isNull,
      );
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

    late void Function(String userId) signIn;

    Future<ProviderContainer> start(List<RdSibeliusCheckout> copies) async {
      SharedPreferences.setMockInitialValues({'rd_sibelius_state_v1': rdSibeliusStateJson(copies, const {})});
      final signedIn = _signedIn();
      final container = signedIn.container;
      signIn = signedIn.signIn;
      addTearDown(container.dispose);
      await container.read(rdSibeliusSyncProvider.notifier).start();
      return container;
    }

    Future<List<String>> stored() async => [
      for (final c
          in rdSibeliusStateFromJson(
            (await SharedPreferences.getInstance()).getString('rd_sibelius_state_v1'),
          ).checkouts)
        c.path,
    ];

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

      // Missing for a moment while Sibelius saves: asked rather than lost.
      file.deleteSync();
      expect(await sync.hasChangesNotUploaded(file.path), isTrue);
    });

    test('idle copies and copies whose folder is gone are let go on the next comparison', () async {
      final file = File('${dir.path}/Partitur.sib')..writeAsStringSync('score');
      final now = DateTime.now().millisecondsSinceEpoch;
      final modified = file.statSync().modified.millisecondsSinceEpoch;
      // Unchanged since it was opened 15 days ago.
      final old = File('${dir.path}/Alt.sib')..writeAsStringSync('old score');
      old.setLastModifiedSync(DateTime.fromMillisecondsSinceEpoch(now - 15 * _day));
      final oldModified = old.statSync().modified.millisecondsSinceEpoch;
      final container = await start([
        _copy(file.path, modified: modified, openedAt: now),
        _copy(old.path, modified: oldModified, openedAt: oldModified),
        _copy('${dir.path}/weg/Weg.sib', modified: now),
      ]);
      await container.read(rdSibeliusSyncProvider.notifier).scanNow();

      expect([for (final c in container.read(rdSibeliusSyncProvider).open) c.path], [file.path]);
      expect(old.existsSync(), isTrue);
    });

    test('a copy idle for two weeks stays while Sibelius replaces its file (save comes up)', () async {
      final path = '${dir.path}/Alt.sib';
      final old = DateTime.now().millisecondsSinceEpoch - 15 * _day;
      // Its file is missing for a moment (Sibelius writes the new one).
      final container = await start([_copy(path, modified: old, openedAt: old)]);
      await container.read(rdSibeliusSyncProvider.notifier).scanNow();

      expect([for (final c in container.read(rdSibeliusSyncProvider).open) c.path], [path]);
      expect(await stored(), [path]);
    });

    test('an idle copy saved meanwhile (app closed) is not let go before its save is compared', () async {
      final file = File('${dir.path}/Partitur.sib')..writeAsStringSync('saved while the app was closed');
      final old = DateTime.now().millisecondsSinceEpoch - 15 * _day;
      final container = await start([_copy(file.path, modified: old, openedAt: old)]);
      await container.read(rdSibeliusSyncProvider.notifier).scanNow();

      expect(container.read(rdSibeliusSyncProvider).open, hasLength(1));
      expect(await container.read(rdSibeliusSyncProvider.notifier).hasChangesNotUploaded(file.path), isTrue);
    });

    test('another account sees nothing of the first: no copies, no notices, no parts', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final work = Directory('${dir.path}/Werk')..createSync();
      final score = File('${work.path}/Partitur.sib')..writeAsStringSync('score');
      final parts = Directory('${work.path}/$rdSibeliusPartsFolder')..createSync();
      File('${parts.path}/Violine.pdf').writeAsStringSync('pdf');
      File('${parts.path}/$rdSibeliusExportDone').writeAsStringSync('');
      final bringToFront = RdSibeliusSync.bringToFront;
      RdSibeliusSync.bringToFront = () async {};
      addTearDown(() => RdSibeliusSync.bringToFront = bringToFront);
      final modified = score.statSync().modified.millisecondsSinceEpoch;
      final container = await start([
        _copy(score.path, modified: modified, openedAt: now, failedModified: modified + 1),
      ]);
      final sync = container.read(rdSibeliusSyncProvider.notifier);
      sync.addConflictForTest(
        const RdSibeliusConflict(
          tenantId: 7,
          songId: 1,
          userId: 'u1',
          fileName: 'Partitur.sib',
          copyName: 'Partitur (aus Sibelius).sib',
        ),
      );
      await sync.scanNow();
      var state = container.read(rdSibeliusSyncProvider);
      expect(state.open, hasLength(1));
      expect(state.waiting, hasLength(1));
      expect(state.conflicts, hasLength(1));
      expect(state.partsFor(7, 1), isNotNull);

      signIn('u2');
      await Future<void>.delayed(Duration.zero);
      state = container.read(rdSibeliusSyncProvider);
      expect(state.open, isEmpty);
      expect(state.waiting, isEmpty);
      expect(state.conflicts, isEmpty);
      expect(state.parts, isEmpty);
      await sync.scanNow();
      expect(container.read(rdSibeliusSyncProvider).parts, isEmpty);
      expect(await sync.takeParts(parts.path), isNull);

      // Back to the first account: all of it shows again.
      signIn('u1');
      await Future<void>.delayed(Duration.zero);
      await sync.scanNow();
      state = container.read(rdSibeliusSyncProvider);
      expect(state.open, hasLength(1));
      expect(state.conflicts, hasLength(1));
    });

    group('a file that does not open (Sibelius or Word missing)', () {
      const file = SongFile(fileName: 'Partitur.sib', fileType: '', url: 'https://x/partitur.sib');
      final bytes = Uint8List.fromList(utf8.encode('score'));

      final openFile = RdSibeliusSync.openFile;
      final downloads = RdSibeliusSync.downloadsDirectory;
      setUp(() => RdSibeliusSync.downloadsDirectory = () async => dir);
      tearDown(() {
        RdSibeliusSync.openFile = openFile;
        RdSibeliusSync.downloadsDirectory = downloads;
      });

      Future<RdSibeliusOpen> edit(ProviderContainer container) => container
          .read(rdSibeliusSyncProvider.notifier)
          .edit(service: _FakeFiles(bytes), songId: 1, songName: 'Ouvertüre', groupName: 'Orchester', file: file);

      test('is not shown as opened: the new copy is taken back', () async {
        RdSibeliusSync.openFile = (_) async => false;
        final container = await start(const []);

        expect(await edit(container), RdSibeliusOpen.notOpened);
        expect(container.read(rdSibeliusSyncProvider).open, isEmpty);
        expect(await stored(), isEmpty);
        // Its fresh file goes too (no "Partitur (2).sib" next time).
        final left = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.sib'));
        expect(left, isEmpty);
      });

      test('a copy open before stays when it does not come to the front', () async {
        RdSibeliusSync.openFile = (_) async => true;
        final container = await start(const []);
        expect(await edit(container), RdSibeliusOpen.opened);
        final path = container.read(rdSibeliusSyncProvider).open.single.path;

        RdSibeliusSync.openFile = (_) async => false;
        expect(await edit(container), RdSibeliusOpen.notOpened);
        expect([for (final c in container.read(rdSibeliusSyncProvider).open) c.path], [path]);
        expect(File(path).existsSync(), isTrue);
      });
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
            home: Scaffold(
              body: SingleChildScrollView(child: RdContinueEditingCard(data: data, files: const [score, word])),
            ),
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

    testWidgets('a save Word keeps locked shows that it goes up once the file is closed', (tester) async {
      await pump(tester, RdSibeliusState(open: [_copy('/a/Partitur.sib')], locked: const {'/a/Partitur.sib'}));
      expect(find.text('Wird hochgeladen, sobald die Datei geschlossen ist'), findsOneWidget);
      expect(find.text('Lädt hoch …'), findsNothing);
      expect(find.text('Erneut hochladen'), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('a failed upload: "Weiter in Sibelius" and ••• sit in the middle of the taller row', (tester) async {
      await pump(tester, RdSibeliusState(open: [_copy('/a/Partitur.sib', failedModified: 5)]));
      final row = tester.getRect(find.byKey(const Key('rd-continue-failed')));
      final button = tester.getRect(find.byType(RdContinueButton));
      final more = tester.getRect(find.byIcon(Icons.more_horiz));
      expect(button.center.dy, moreOrLessEquals(row.center.dy, epsilon: 0.5));
      expect(more.center.dy, moreOrLessEquals(row.center.dy, epsilon: 0.5));
      // Icon and name stay at the top, "Erneut hochladen" below the name.
      expect(tester.getRect(find.byIcon(Icons.cloud_off_outlined)).top, lessThan(button.top));
      expect(
        tester.getRect(find.text('Erneut hochladen')).top,
        greaterThan(tester.getRect(find.text('Partitur.sib')).bottom),
      );

      // Without a failed upload the row stays as before: the button at the top.
      await pump(tester, RdSibeliusState(open: [_copy('/a/Partitur.sib')]));
      final plain = tester.getRect(find.byType(RdContinueButton));
      final name = tester.getRect(find.text('Partitur.sib'));
      expect(plain.top, lessThanOrEqualTo(name.top));
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('a save still to upload stays when the file was replaced or deleted in Attendix', (tester) async {
      // The copy's file is no longer among the files of the Werk.
      final gone = _copy('/a/Alt.sib', fileName: 'Alt.sib', url: 'https://x/alt.sib', failedModified: 5);
      await pump(tester, RdSibeliusState(open: [gone]));
      expect(find.text('Alt.sib'), findsOneWidget);
      expect(find.text('Erneut hochladen'), findsOneWidget);

      await pump(
        tester,
        RdSibeliusState(
          open: [_copy('/a/Alt.sib', fileName: 'Alt.sib', url: 'https://x/alt.sib')],
          uploading: const {'/a/Alt.sib'},
        ),
      );
      expect(find.text('Lädt hoch …'), findsOneWidget);

      // Nothing waits: not listed (the file is gone).
      await pump(tester, RdSibeliusState(open: [_copy('/a/Alt.sib', fileName: 'Alt.sib', url: 'https://x/alt.sib')]));
      expect(find.byKey(const Key('rd-continue-editing')), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('is gone when nothing is open; a conflict is noted until closed', (tester) async {
      await pump(tester, const RdSibeliusState());
      expect(find.byKey(const Key('rd-continue-editing')), findsNothing);

      const conflict = RdSibeliusConflict(
        tenantId: 7,
        songId: 1,
        userId: 'u1',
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

  testWidgets('the open dot keeps the icon in its column and sits at its corner', (tester) async {
    Future<(Rect, Rect?)> place(RdSibeliusCheckout? copy) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Row(
              children: [
                SizedBox(
                  width: 36,
                  child: RdOpenDot(copy: copy, child: const Icon(Icons.music_note_outlined, size: 22)),
                ),
                const Expanded(child: Text('Partitur.sib')),
              ],
            ),
          ),
        ),
      );
      final dot = find.byKey(const Key('rd-open-dot'));
      return (tester.getRect(find.byType(Icon)), dot.evaluate().isEmpty ? null : tester.getRect(dot));
    }

    final (plain, _) = await place(null);
    final (icon, dot) = await place(_copy('/a/Partitur.sib'));
    // The glyph stays centred in the column (as without the dot).
    expect(icon.center, plain.center);
    expect(icon.width, 22);
    expect(dot!.right, icon.right + 2);
    expect(dot.right, lessThanOrEqualTo(36));
  });

  test('a click on an open Word file in the table brings it back in Word', () {
    final table = readDartLibrary('lib/features/songs/presentation/widgets/work/work_files.dart');
    expect(table, contains('if (rdOpensInSibelius(file) || rdReadOpenCopy(ref, widget.data.song.id, file) != null)'));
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
