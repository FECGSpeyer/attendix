import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/providers/connectivity_provider.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/services/downloads_folder.dart';
import 'package:attendix/core/services/native/document_opener.dart';
import 'package:attendix/core/services/song_file_service.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_logic.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_sync.dart';
import 'package:attendix/features/songs/presentation/widgets/work/continue_editing_card.dart';
import 'package:attendix/features/songs/presentation/widgets/work/sibelius_actions.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import '../../mocks/supabase_mocks.dart';

/// "Weiterbearbeiten" and the comparison with Sibelius and Word in the
/// Windows app (TargetPlatform.windows on the test machine: the paths are
/// those of the host, Windows itself is not run here).

/// Hands out [bytes] for every file (no network).
class _FakeFiles extends Fake implements SongFileService {
  _FakeFiles(this.bytes);

  final Uint8List bytes;

  @override
  int? get tenantId => 7;

  @override
  Future<Uint8List?> downloadFileBytes(String url) async => bytes;
}

class _FixedSync extends RdSibeliusSync {
  _FixedSync(this.initial);

  final RdSibeliusState initial;

  @override
  RdSibeliusState build() => initial;

  @override
  Future<void> start() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Weiterbearbeiten in the Mac and Windows app; the Sibelius plug-in only on the Mac', () {
    final cases = {
      TargetPlatform.macOS: (true, true),
      TargetPlatform.windows: (true, false),
      TargetPlatform.linux: (false, false),
      TargetPlatform.iOS: (false, false),
      TargetPlatform.android: (false, false),
    };
    for (final MapEntry(key: platform, value: (edit, plugin)) in cases.entries) {
      debugDefaultTargetPlatformOverride = platform;
      expect(rdSibeliusSupported, edit, reason: '$platform');
      expect(rdSibeliusPluginSupported, plugin, reason: '$platform');
    }
  });

  group('names Windows can store', () {
    test('forbidden characters, trailing dots and spaces', () {
      expect(windowsSafeName('a<b>c:d"e/f\\g|h?i*j.sib'), 'a_b_c_d_e_f_g_h_i_j.sib');
      expect(windowsSafeName('Lied. . '), 'Lied');
      expect(windowsSafeName('Lied?', replacement: '-'), 'Lied-');
    });

    test('reserved device names get a leading "_", also with an extension', () {
      for (final name in [
        'CON',
        'prn',
        'Aux',
        'NUL',
        'COM1',
        'com9',
        'LPT1',
        'lpt3',
        'COM¹',
        'CON.sib',
        'nul.docx',
        'COM1 .sib',
      ]) {
        expect(windowsSafeName(name), '_$name', reason: name);
      }
      for (final name in ['CONSOLE.sib', 'Konzert', 'COM10', 'LPT', 'Aux-Stimme.sib']) {
        expect(windowsSafeName(name), name, reason: name);
      }
    });

    test('path segments of the work folder on Windows', () {
      expect(rdSafePathSegment('Chor: Sopran/Alt | "Tutti"?*', windows: true), 'Chor- Sopran-Alt - -Tutti---');
      expect(rdSafePathSegment('Ouvertüre <neu>', windows: true), 'Ouvertüre -neu-');
      expect(rdSafePathSegment('CON', windows: true), '_CON');
      expect(rdSafePathSegment('aux.sib', windows: true), '_aux.sib');
      expect(rdSafePathSegment('Werk...', windows: true), 'Werk');
      expect(rdSafePathSegment('...', windows: true), 'Werk');
      expect(rdSafePathSegment('No\u200Bten\u202E.sib', windows: true), 'Noten.sib');
      // Shorter on Windows (260 characters for the whole path), the extension stays.
      final long = rdSafePathSegment('${'a' * 100}.sib', windows: true);
      expect(long.length, 60);
      expect(long, endsWith('.sib'));
      expect(rdSafePathSegment('${'a' * 58} .x', windows: true), isNot(endsWith(' ')));
      // The Mac keeps its rules.
      expect(rdSafePathSegment('Chor? <A>', windows: false), 'Chor? <A>');
      expect(rdSafePathSegment('a' * 120, windows: false).length, 80);
    });

    test('the platform decides when not given', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(rdSafePathSegment('A?B'), 'A-B');
      expect(rdSibeliusWorkFolder(number: 12, name: 'Was? Wann?'), '12 Was- Wann-');
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(rdSafePathSegment('A?B'), 'A?B');
    });

    test(r'file names and paths with "\" and "/" (Windows lists folders with "\")', () {
      const path = r'C:\Users\x\Downloads/Attendix Noten/SO/12 Werk/Stimmen\Violine 1.pdf';
      expect(rdBaseName(path, windows: true), 'Violine 1.pdf');
      expect(rdBaseName('/Users/x/Stimmen/Violine 1.pdf', windows: false), 'Violine 1.pdf');
      expect(
        rdSamePath(
          r'C:\Users\x\Downloads/Attendix Noten/A/Stimmen\.attendix-export-fertig',
          r'c:\users\x\downloads\attendix noten\a\stimmen/.attendix-export-fertig',
          windows: true,
        ),
        isTrue,
      );
      expect(rdSamePath('/a/B', '/a/b', windows: false), isFalse);
    });
  });

  group('RdSibeliusSync (Windows app)', () {
    late Directory dir;
    final bytes = Uint8List.fromList(utf8.encode('score'));
    final openFile = RdSibeliusSync.openFile;
    final downloads = RdSibeliusSync.downloadsDirectory;
    final opened = <Uri>[];

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      dir = Directory.systemTemp.createTempSync('t8_windows');
      opened.clear();
      RdSibeliusSync.downloadsDirectory = () async => dir;
      RdSibeliusSync.openFile = (uri) async {
        opened.add(uri);
        return true;
      };
    });

    tearDown(() {
      RdSibeliusSync.openFile = openFile;
      RdSibeliusSync.downloadsDirectory = downloads;
      dir.deleteSync(recursive: true);
    });

    Future<ProviderContainer> start() async {
      SharedPreferences.setMockInitialValues({});
      final auth = MockGoTrueClient();
      setupMockUser(auth, userId: 'u1');
      final container = ProviderContainer(
        overrides: [
          supabaseClientProvider.overrideWithValue(createMockSupabaseClient(auth: auth)),
          authStateProvider.overrideWith((ref) => const Stream<AuthState>.empty()),
          connectivityProvider.overrideWith((ref) => const Stream<bool>.empty()),
        ],
      );
      addTearDown(container.dispose);
      await container.read(rdSibeliusSyncProvider.notifier).start();
      return container;
    }

    Future<RdSibeliusOpen> edit(ProviderContainer container, SongFile file, {String group = 'Chor: Sopran/Alt'}) =>
        container
            .read(rdSibeliusSyncProvider.notifier)
            .edit(
              service: _FakeFiles(bytes),
              songId: 1,
              songName: 'Was? Wann?',
              songNumber: 12,
              groupName: group,
              file: file,
            );

    test('the copy lies in Downloads › Attendix Noten › Gruppe › "Nr Werk", with Windows names', () async {
      final container = await start();
      const file = SongFile(fileName: 'Partitur|neu.sib', fileType: '', url: 'https://x/partitur.sib');

      expect(await edit(container, file), RdSibeliusOpen.opened);
      final path = container.read(rdSibeliusSyncProvider).open.single.path;
      expect(path, '${dir.path}/$rdSibeliusRootFolder/Chor- Sopran-Alt/12 Was- Wann-/Partitur-neu.sib');
      expect(File(path).readAsStringSync(), 'score');
      expect(opened.single, Uri.file(path));
    });

    test('opening it again takes the same file (no copy next to it)', () async {
      final container = await start();
      const file = SongFile(fileName: 'Partitur.sib', fileType: '', url: 'https://x/partitur.sib');
      await edit(container, file);
      final path = container.read(rdSibeliusSyncProvider).open.single.path;
      // Saved in Sibelius meanwhile (not yet compared).
      File(path).writeAsStringSync('score, saved');

      expect(await edit(container, file), RdSibeliusOpen.opened);
      expect([for (final c in container.read(rdSibeliusSyncProvider).open) c.path], [path]);
      expect(opened, [Uri.file(path), Uri.file(path)]);
      expect(File(path).readAsStringSync(), 'score, saved');
      final files = Directory(File(path).parent.path).listSync().whereType<File>();
      expect(files, hasLength(1));
    });

    test('another Werk whose name differs only in case gets its own folder (Windows ignores case)', () async {
      final container = await start();
      const file = SongFile(fileName: 'Partitur.sib', fileType: '', url: 'https://x/partitur.sib');
      final sync = container.read(rdSibeliusSyncProvider.notifier);
      await sync.edit(service: _FakeFiles(bytes), songId: 1, songName: 'Messe', groupName: 'Chor', file: file);
      await sync.edit(
        service: _FakeFiles(bytes),
        songId: 2,
        songName: 'messe',
        groupName: 'chor',
        file: const SongFile(fileName: 'Partitur.sib', fileType: '', url: 'https://x/other.sib'),
      );
      final paths = [for (final c in container.read(rdSibeliusSyncProvider).open) c.path];
      expect(paths, hasLength(2));
      expect(paths.last, endsWith('/chor/messe (2)/Partitur.sib'));
    });

    test('a Word document opens the same way', () async {
      final container = await start();
      const file = SongFile(fileName: 'Programmheft.docx', fileType: '', url: 'https://x/programmheft.docx');
      expect(await edit(container, file), RdSibeliusOpen.opened);
      expect(container.read(rdSibeliusSyncProvider).open.single.path, endsWith('/Programmheft.docx'));
    });

    test('a file stored with another extension (".exe", ".bat") is never handed to Windows', () async {
      final container = await start();
      for (final storage in ['partitur.exe', 'partitur.bat']) {
        final file = SongFile(fileName: 'Partitur.sib', fileType: '', url: 'https://x/$storage', storageName: storage);
        expect(await edit(container, file), RdSibeliusOpen.notOpened, reason: storage);
      }
      expect(opened, isEmpty);
      expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
    });

    test('a save is seen ("Lädt hoch …"), also when Word or Sibelius replace the file while saving', () async {
      final container = await start();
      const file = SongFile(fileName: 'Programmheft.docx', fileType: '', url: 'https://x/programmheft.docx');
      await edit(container, file);
      final sync = container.read(rdSibeliusSyncProvider.notifier);
      final path = container.read(rdSibeliusSyncProvider).open.single.path;

      // Word writes a temporary file, removes the original and renames:
      // the copy is missing for a moment and stays.
      File(path).deleteSync();
      await sync.scanNow();
      expect(container.read(rdSibeliusSyncProvider).open, hasLength(1));
      expect(await sync.hasChangesNotUploaded(path), isTrue);

      File(path)
        ..writeAsStringSync('saved in Word')
        ..setLastModifiedSync(DateTime.now().add(const Duration(seconds: 5)));
      await sync.scanNow();
      expect(container.read(rdSibeliusSyncProvider).uploading, {path});
      expect(await sync.hasChangesNotUploaded(path), isTrue);
    });

    test(r'Downloads with a trailing "\" or "/" (a drive root "D:\") gives paths without an empty segment', () async {
      expect(rdWithoutTrailingSeparator(r'D:\'), 'D:');
      expect(rdWithoutTrailingSeparator(r'C:\Users\x\Downloads\\'), r'C:\Users\x\Downloads');
      expect(rdWithoutTrailingSeparator('/Users/x/Downloads/'), '/Users/x/Downloads');
      expect(rdWithoutTrailingSeparator('/'), '/');
      expect(windowsPathInside(windowsBackslashPath('${rdWithoutTrailingSeparator(r'D:\')}/$rdSibeliusRootFolder/a.sib'), r'D:\'), isTrue);

      RdSibeliusSync.downloadsDirectory = () async => Directory('${dir.path}/');
      final container = await start();
      const file = SongFile(fileName: 'Partitur.sib', fileType: '', url: 'https://x/partitur.sib');
      expect(await edit(container, file), RdSibeliusOpen.opened);
      final path = container.read(rdSibeliusSyncProvider).open.single.path;
      expect(path, startsWith('${dir.path}/$rdSibeliusRootFolder/'));
      expect(path, isNot(contains('//')));
    });

    group('Word keeps an open document locked', () {
      final readFile = RdSibeliusSync.readFile;
      final locked = <String>{};

      setUp(() {
        locked.clear();
        RdSibeliusSync.readFile = (file) async {
          if (locked.contains(file.path)) {
            throw FileSystemException(
              'Cannot open file',
              file.path,
              const OSError('The process cannot access the file because it is being used by another process.', 32),
            );
          }
          return file.readAsBytes();
        };
      });

      tearDown(() => RdSibeliusSync.readFile = readFile);

      test('"Weiter in Word" brings Word to the front and never overwrites the copy', () async {
        final container = await start();
        const file = SongFile(
          fileName: 'Programmheft.docx',
          fileType: '',
          url: 'https://x/programmheft.docx',
          storageName: 'programmheft.docx',
        );
        await edit(container, file);
        final path = container.read(rdSibeliusSyncProvider).open.single.path;
        File(path).writeAsStringSync('typed in Word');
        locked.add(path);

        // Attendix has a newer file meanwhile: the locked copy still wins.
        const newer = SongFile(
          fileName: 'Programmheft.docx',
          fileType: '',
          url: 'https://x/programmheft-2.docx',
          storageName: 'programmheft.docx',
        );
        expect(await edit(container, file), RdSibeliusOpen.opened);
        expect(await edit(container, newer), RdSibeliusOpen.opened);
        expect(opened, [Uri.file(path), Uri.file(path), Uri.file(path)]);
        expect(File(path).readAsStringSync(), 'typed in Word');
      });

      test('a save while Word keeps the file open waits without "Lädt hoch …" flickering', () async {
        final container = await start();
        const file = SongFile(fileName: 'Programmheft.docx', fileType: '', url: 'https://x/programmheft.docx');
        await edit(container, file);
        final sync = container.read(rdSibeliusSyncProvider.notifier);
        final path = container.read(rdSibeliusSyncProvider).open.single.path;
        final states = <RdSibeliusState>[];
        container.listen(rdSibeliusSyncProvider, (_, next) => states.add(next));

        File(path)
          ..writeAsStringSync('saved in Word')
          ..setLastModifiedSync(DateTime.now().add(const Duration(seconds: 5)));
        locked.add(path);
        await sync.scanNow();
        expect(container.read(rdSibeliusSyncProvider).uploading, {path});

        // After the save settled the file cannot be read: waits for Word.
        await Future<void>.delayed(rdSibeliusSaveSettle + const Duration(milliseconds: 100));
        await sync.scanNow();
        expect(container.read(rdSibeliusSyncProvider).uploading, isEmpty);
        expect(container.read(rdSibeliusSyncProvider).locked, {path});
        expect(await sync.hasChangesNotUploaded(path), isTrue);

        // Every further poll keeps it so: no "Lädt hoch …" in between.
        final seen = states.length;
        for (var i = 0; i < 4; i++) {
          await sync.scanNow();
        }
        expect(states.length, seen);
        expect(container.read(rdSibeliusSyncProvider).locked, {path});

        // Word closed: read at the next poll, the wait note is gone.
        locked.clear();
        await sync.scanNow();
        expect(container.read(rdSibeliusSyncProvider).locked, isEmpty);
        expect(states.skip(seen).any((s) => s.locked.isEmpty), isTrue);
      });
    });

    test('no plug-in hint and no plug-in check on Windows', () async {
      final container = await start();
      expect(await container.read(rdSibeliusPluginInstalledProvider.future), isFalse);
      expect(await container.read(rdSibeliusPluginHintProvider.future), isFalse);
    });
  });

  testWidgets('the card "Weiterbearbeiten" shows in the Windows app', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    const score = SongFile(fileName: 'Partitur.sib', fileType: '', url: 'https://x/partitur.sib');
    final data = SongDetailData(
      song: const Song(id: 1, name: 'Ouvertüre', files: [score]),
      tenantType: 'orchestra',
      instruments: const [],
      categories: const [],
      additionalFields: const [],
      history: const [],
      readOnly: false,
    );
    final auth = MockGoTrueClient();
    setupMockUser(auth, userId: 'u1');
    final client = createMockSupabaseClient(auth: auth);
    const copy = RdSibeliusCheckout(
      path: r'C:\Users\x\Downloads/Attendix Noten/SO/1 Ouvertüre/Partitur.sib',
      tenantId: 7,
      songId: 1,
      userId: 'u1',
      url: 'https://x/partitur.sib',
      storageName: null,
      fileName: 'Partitur.sib',
      hash: 'h',
      modified: 1,
      openedAt: 1,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseClientProvider.overrideWithValue(client),
          songFileServiceProvider.overrideWithValue(SongFileService(client, 7)),
          rdSibeliusSyncProvider.overrideWith(() => _FixedSync(const RdSibeliusState(open: [copy]))),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                RdContinueEditingCard(data: data, files: const [score]),
                const RdSibeliusPluginHintRow(files: [score]),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('WEITERBEARBEITEN'), findsOneWidget);
    expect(find.text('Weiter in Sibelius'), findsOneWidget);
    expect(find.byIcon(Icons.extension_outlined), findsNothing);
    expect(rdOpensInSibelius(score), isTrue);
    // Reset before the framework checks the override at the end of the test.
    debugDefaultTargetPlatformOverride = null;
  });
}
