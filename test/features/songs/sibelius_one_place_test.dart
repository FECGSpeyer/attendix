import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/providers/connectivity_provider.dart';
import 'package:attendix/core/services/song_file_service.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_logic.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_sync.dart';
import 'package:attendix/features/songs/presentation/widgets/work/sibelius_actions.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import '../../helpers/source_reader.dart';
import '../../mocks/supabase_mocks.dart';

/// Bug: a .sib of a Werk opened again later came up as "Partitur (2).sib"
/// (Mac and Windows app) or, without the right to edit, as a new download
/// "Partitur (1).sib" each time. Now a score has one file per Werk and file;
/// when it holds changes and Attendix has another version, Attendix asks.

/// Hands out the content of each Attendix file (no network) and counts the
/// downloads.
class _Server extends Fake implements SongFileService {
  final Map<String, String> files = {};
  int downloads = 0;

  @override
  int? get tenantId => 7;

  @override
  Future<Uint8List?> downloadFileBytes(String url) async {
    downloads++;
    final content = files[url];
    return content == null ? null : Uint8List.fromList(utf8.encode(content));
  }
}

String _hash(String s) => sha256.convert(utf8.encode(s)).toString();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('what happens with a file already at the place', () {
    final server = _hash('v2');
    RdKnownCopy known(String url, String content, {String? userId = 'u1', bool edited = true, int songId = 1}) => (
      url: url,
      name: 'Partitur.sib',
      hash: _hash(content),
      tenantId: 7,
      songId: songId,
      userId: userId,
      edited: edited,
    );

    test('the same Attendix file of the same account is opened again', () {
      expect(rdExistingCopyChoice(localHash: server, serverHash: server), RdExistingCopy.reuse);
      expect(rdKnownCopyCurrent(known('u1', 'v1'), 'u1', userId: 'u1'), isTrue);
      expect(rdKnownCopyCurrent(known('u1', 'v1'), 'u2', userId: 'u1'), isFalse);
      expect(rdKnownCopyCurrent(null, 'u1', userId: 'u1'), isFalse);
      // Another account's file (and its changes) is never taken as is.
      expect(rdKnownCopyCurrent(known('u1', 'v1'), 'u1', userId: 'u2'), isFalse);
    });

    test('for editing only a file the account kept in step: changes of a file only opened are not uploaded', () {
      expect(rdKnownCopyCurrent(known('u1', 'v1'), 'u1', userId: 'u1', forEditing: true), isTrue);
      expect(rdKnownCopyCurrent(known('u1', 'v1', edited: false), 'u1', userId: 'u1', forEditing: true), isFalse);
      expect(rdKnownCopyCurrent(known('u1', 'v1', edited: false), 'u1', userId: 'u1'), isTrue);
    });

    test('a file of another Werk in the same folder counts as unknown', () {
      expect(rdKnownCopyOf(known('u1', 'v1', songId: 2), 7, 1), isNull);
      expect(rdKnownCopyOf(known('u1', 'v1'), 8, 1), isNull);
      expect(rdKnownCopyOf(known('u1', 'v1'), 7, 1), isNotNull);
    });

    test('unchanged here but newer in Attendix: replaced', () {
      expect(
        rdExistingCopyChoice(localHash: _hash('v1'), serverHash: server, known: known('u1', 'v1')),
        RdExistingCopy.overwrite,
      );
    });

    test('a place only reserved (changes given up) is never opened as it is or replaced', () {
      final blocked = (url: '', hash: '', tenantId: 7, songId: 1, userId: 'u1', edited: false, name: 'Partitur.sib');
      expect(rdKnownCopyCurrent(blocked, '', userId: 'u1'), isFalse);
      expect(rdExistingCopyChoice(localHash: '', serverHash: server, known: blocked), RdExistingCopy.besides);
    });

    test('changed here (or unknown, or not readable) and different in Attendix: never overwritten', () {
      final k = known('u1', 'v1');
      expect(rdExistingCopyChoice(localHash: _hash('mine'), serverHash: server, known: k), RdExistingCopy.besides);
      expect(rdExistingCopyChoice(localHash: _hash('v1'), serverHash: server), RdExistingCopy.besides);
      expect(rdExistingCopyChoice(localHash: null, serverHash: server, known: k), RdExistingCopy.besides);
    });

    test('numbered copies of a file are recognised, on Windows in any case', () {
      expect(rdIsCopyOf('/d/Partitur (2).sib', '/d', 'Partitur.sib', windows: false), isTrue);
      expect(rdIsCopyOf('/d/Partitur.sib', '/d', 'Partitur.sib', windows: false), isTrue);
      expect(rdIsCopyOf('/d/Partitur (alt).sib', '/d', 'Partitur.sib', windows: false), isFalse);
      expect(rdIsCopyOf('/e/Partitur (2).sib', '/d', 'Partitur.sib', windows: false), isFalse);
      expect(rdIsCopyOf('/d/partitur (2).SIB', '/d', 'Partitur.sib', windows: false), isFalse);
      expect(rdIsCopyOf(r'C:\d\partitur (2).SIB', 'C:/d', 'Partitur.sib', windows: true), isTrue);
      // Not "(1)" or a year: files of their own.
      expect(rdIsCopyOf('/d/Partitur (1).sib', '/d', 'Partitur.sib', windows: false), isFalse);
      expect(rdIsCopyOf('/d/Partitur (2024).sib', '/d', 'Partitur.sib', windows: false), isFalse);
    });

    test('is remembered across a restart, the newest ones kept', () {
      final all = {for (var i = 0; i < rdKnownCopiesMax + 5; i++) '/p$i.sib': known('u$i', 'h$i')};
      final restored = rdKnownCopiesFromJson(rdKnownCopiesJson(all));
      expect(restored, hasLength(rdKnownCopiesMax));
      expect(restored.containsKey('/p0.sib'), isFalse);
      final last = rdKnownCopiesMax + 4;
      expect(restored['/p$last.sib'], known('u$last', 'h$last'));
      expect(
        rdKnownCopiesFromJson(rdKnownCopiesJson({'/x.sib': known('u', 'v', userId: null, edited: false)}))['/x.sib'],
        known('u', 'v', userId: null, edited: false),
      );
      expect(rdKnownCopiesFromJson('not json'), isEmpty);
      expect(rdKnownCopiesFromJson('{"/a.sib": {"url": "u"}}'), isEmpty);
      expect(rdKnownCopiesFromJson(null), isEmpty);
    });
  });

  group('one place per Werk and file (Mac app)', () {
    late Directory dir;
    late _Server server;
    final openFile = RdSibeliusSync.openFile;
    final downloads = RdSibeliusSync.downloadsDirectory;
    final opened = <String>[];

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      // Real path (macOS: /tmp is /private/tmp), as the app hands it on.
      dir = Directory(Directory.systemTemp.createTempSync('sib_one_place').resolveSymbolicLinksSync());
      server = _Server()..files['https://x/partitur-1.sib'] = 'v1';
      opened.clear();
      RdSibeliusSync.downloadsDirectory = () async => dir;
      RdSibeliusSync.openFile = (uri) async {
        opened.add(uri.toFilePath());
        return true;
      };
      SharedPreferences.setMockInitialValues({});
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      RdSibeliusSync.openFile = openFile;
      RdSibeliusSync.downloadsDirectory = downloads;
      dir.deleteSync(recursive: true);
    });

    /// A fresh app start (stored state is read again).
    Future<RdSibeliusSync> app({String userId = 'u1'}) async {
      final auth = MockGoTrueClient();
      setupMockUser(auth, userId: userId);
      final container = ProviderContainer(
        overrides: [
          supabaseClientProvider.overrideWithValue(createMockSupabaseClient(auth: auth)),
          authStateProvider.overrideWith((ref) => const Stream<AuthState>.empty()),
          connectivityProvider.overrideWith((ref) => const Stream<bool>.empty()),
        ],
      );
      addTearDown(container.dispose);
      final sync = container.read(rdSibeliusSyncProvider.notifier);
      await sync.start();
      return sync;
    }

    SongFile file(String url) =>
        SongFile(fileName: 'Partitur.sib', fileType: '', url: url, storageName: url.split('/').last);

    Future<RdSibeliusOpen> edit(RdSibeliusSync sync, String url, {RdNewerChoice? newer}) => sync.edit(
      service: server,
      songId: 1,
      songName: 'Ouvertüre',
      groupName: 'Orchester',
      file: file(url),
      newer: newer,
    );

    Future<RdSibeliusOpen> view(RdSibeliusSync sync, String url, {int songId = 1, RdNewerChoice? newer}) => sync.view(
      service: server,
      songId: songId,
      songName: 'Ouvertüre',
      groupName: 'Orchester',
      file: file(url),
      newer: newer,
    );

    List<String> scores() => [
      for (final f in dir.listSync(recursive: true).whereType<File>())
        if (f.path.endsWith('.sib')) f.path.substring(dir.path.length + 1),
    ]..sort();

    const place = 'Attendix Noten/Orchester/Ouvertüre/Partitur.sib';
    String content(String relative) => File('${dir.path}/$relative').readAsStringSync();

    test('"Bearbeitung abschließen", then open again: the same file, no "Partitur (2).sib"', () async {
      var sync = await app();
      expect(await edit(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.opened);
      await sync.finish(opened.single);

      // Also after a restart of the app.
      sync = await app();
      expect(await edit(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.opened);
      expect(scores(), [place]);
      expect(opened, ['${dir.path}/$place', '${dir.path}/$place']);
    });

    test('changes made after finishing stay and are opened again', () async {
      final sync = await app();
      await edit(sync, 'https://x/partitur-1.sib');
      await sync.finish(opened.single);
      File(opened.single).writeAsStringSync('v1 + mine');

      await edit(sync, 'https://x/partitur-1.sib');
      expect(scores(), [place]);
      expect(content(place), 'v1 + mine');
      // Kept in step again: they count as not uploaded yet, the next save goes up.
      expect(await sync.hasChangesNotUploaded('${dir.path}/$place'), isTrue);
    });

    test('finished with changes not uploaded ("Trotzdem abschließen"): asked before they come back', () async {
      final sync = await app();
      await edit(sync, 'https://x/partitur-1.sib');
      File(opened.single).writeAsStringSync('v1 + dropped');
      await sync.finish(opened.single);

      expect(await edit(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.newerInAttendix);
      expect(content(place), 'v1 + dropped');
      expect(opened, hasLength(1));
      // "Fassung aus Attendix laden": the same file, with the version of Attendix.
      expect(await edit(sync, 'https://x/partitur-1.sib', newer: RdNewerChoice.load), RdSibeliusOpen.opened);
      expect(scores(), [place]);
      expect(content(place), 'v1');
      expect(await sync.hasChangesNotUploaded('${dir.path}/$place'), isFalse);
    });

    test('a numbered copy of another file is never taken for this one', () async {
      final sync = await app();
      server.files['https://x/partitur-2-satz.sib'] = 'satz 2';
      // Another file of the Werk named "Partitur (2).sib", opened first.
      await sync.view(
        service: server,
        songId: 1,
        songName: 'Ouvertüre',
        groupName: 'Orchester',
        file: const SongFile(fileName: 'Partitur (2).sib', fileType: '', url: 'https://x/partitur-2-satz.sib'),
      );
      Directory('${dir.path}/Attendix Noten/Orchester/Ouvertüre').createSync(recursive: true);
      File('${dir.path}/$place').writeAsStringSync('v0 + mine');
      // Not taken: the own file is asked about, nothing is written.
      expect(await edit(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.newerInAttendix);
      expect(content('Attendix Noten/Orchester/Ouvertüre/Partitur (2).sib'), 'satz 2');
      expect(content(place), 'v0 + mine');
      expect(scores(), hasLength(2));
    });

    test('a file only opened before that does not open in Sibelius stays only opened', () async {
      var sync = await app();
      await view(sync, 'https://x/partitur-1.sib');
      RdSibeliusSync.openFile = (_) async => false;
      expect(await edit(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.notOpened);
      expect(scores(), [place]);
      // Changes made there later are never uploaded by an editing opening.
      File('${dir.path}/$place').writeAsStringSync('v1 + notes');
      RdSibeliusSync.openFile = (uri) async => true;
      sync = await app();
      expect(await edit(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.newerInAttendix);
      expect(content(place), 'v1 + notes');
    });

    test('unchanged here, newer in Attendix: the new version replaces it in place', () async {
      final sync = await app();
      await edit(sync, 'https://x/partitur-1.sib');
      await sync.finish(opened.single);
      server.files['https://x/partitur-2.sib'] = 'v2';

      await edit(sync, 'https://x/partitur-2.sib');
      expect(scores(), [place]);
      expect(content(place), 'v2');
    });

    group('changed here and newer in Attendix: asked, always the same file', () {
      Future<RdSibeliusSync> changed() async {
        final sync = await app();
        await edit(sync, 'https://x/partitur-1.sib');
        await sync.finish(opened.single);
        File(opened.single).writeAsStringSync('v1 + mine');
        server.files['https://x/partitur-2.sib'] = 'v2';
        // Asked first (the answer holds for the file as it was asked about).
        expect(await edit(sync, 'https://x/partitur-2.sib'), RdSibeliusOpen.newerInAttendix);
        return sync;
      }

      test('nothing is written or opened before the answer', () async {
        await changed();
        expect(scores(), [place]);
        expect(content(place), 'v1 + mine');
        expect(opened, hasLength(1));
      });

      test('"Meine Datei öffnen": it opens as it is and the next save goes up', () async {
        final sync = await changed();
        expect(await edit(sync, 'https://x/partitur-2.sib', newer: RdNewerChoice.mine), RdSibeliusOpen.opened);
        expect(scores(), [place]);
        expect(content(place), 'v1 + mine');
        expect(await sync.hasChangesNotUploaded('${dir.path}/$place'), isTrue);
        // Kept in step: opening again brings it back without asking.
        expect(await edit(sync, 'https://x/partitur-2.sib'), RdSibeliusOpen.opened);
      });

      test('"Fassung aus Attendix laden": the same file gets the new version', () async {
        final sync = await changed();
        expect(await edit(sync, 'https://x/partitur-2.sib', newer: RdNewerChoice.load), RdSibeliusOpen.opened);
        expect(scores(), [place]);
        expect(content(place), 'v2');
        expect(await sync.hasChangesNotUploaded('${dir.path}/$place'), isFalse);
      });
    });

    test('a file of the same content left there (before this fix) is opened again', () async {
      Directory('${dir.path}/Attendix Noten/Orchester/Ouvertüre').createSync(recursive: true);
      File('${dir.path}/$place').writeAsStringSync('v1');
      final sync = await app();
      expect(await edit(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.opened);
      expect(scores(), [place]);
    });

    test('a file left there that does not open is not deleted', () async {
      Directory('${dir.path}/Attendix Noten/Orchester/Ouvertüre').createSync(recursive: true);
      File('${dir.path}/$place').writeAsStringSync('v1');
      RdSibeliusSync.openFile = (_) async => false;
      final sync = await app();
      expect(await edit(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.notOpened);
      expect(scores(), [place]);
    });

    group('without the right to edit', () {
      test('opening three times opens the same file, no "(1)", "(2)"', () async {
        final sync = await app();
        for (var i = 0; i < 3; i++) {
          expect(await view(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.opened);
        }
        expect(scores(), [place]);
        expect(opened.toSet(), {'${dir.path}/$place'});
        // Loaded once: the file there is still the one in Attendix.
        expect(server.downloads, 1);
      });

      test('changes made in Sibelius stay when it is opened again, also after a restart', () async {
        var sync = await app();
        await view(sync, 'https://x/partitur-1.sib');
        File(opened.single).writeAsStringSync('v1 + mine');

        sync = await app();
        await view(sync, 'https://x/partitur-1.sib');
        expect(scores(), [place]);
        expect(content(place), 'v1 + mine');
      });

      test('a newer version in Attendix replaces an unchanged file; for a changed one it asks', () async {
        final sync = await app();
        await view(sync, 'https://x/partitur-1.sib');
        server.files['https://x/partitur-2.sib'] = 'v2';
        await view(sync, 'https://x/partitur-2.sib');
        expect(scores(), [place]);
        expect(content(place), 'v2');

        File('${dir.path}/$place').writeAsStringSync('v2 + mine');
        server.files['https://x/partitur-3.sib'] = 'v3';
        expect(await view(sync, 'https://x/partitur-3.sib'), RdSibeliusOpen.newerInAttendix);
        expect(content(place), 'v2 + mine');
        expect(await view(sync, 'https://x/partitur-3.sib', newer: RdNewerChoice.load), RdSibeliusOpen.opened);
        expect(scores(), [place]);
        expect(content(place), 'v3');
      });

      test('is not kept in step (nothing is uploaded)', () async {
        final sync = await app();
        await view(sync, 'https://x/partitur-1.sib');
        expect(await sync.hasChangesNotUploaded(opened.single), isFalse);
      });

      test('"Meine Datei öffnen" once: that version is not asked about again, the file stays one', () async {
        final sync = await app();
        await view(sync, 'https://x/partitur-1.sib');
        File('${dir.path}/$place').writeAsStringSync('v1 + mine');
        server.files['https://x/partitur-2.sib'] = 'v2';
        expect(await view(sync, 'https://x/partitur-2.sib'), RdSibeliusOpen.newerInAttendix);
        expect(await view(sync, 'https://x/partitur-2.sib', newer: RdNewerChoice.mine), RdSibeliusOpen.opened);
        for (var i = 0; i < 3; i++) {
          expect(await view(sync, 'https://x/partitur-2.sib'), RdSibeliusOpen.opened);
        }
        expect(scores(), [place]);
        expect(content(place), 'v1 + mine');
      });

      test('a copy the account keeps in step opens as it is (no second copy)', () async {
        final sync = await app();
        await edit(sync, 'https://x/partitur-1.sib');
        File('${dir.path}/$place').writeAsStringSync('v1 + saving');
        expect(await view(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.opened);
        expect(scores(), [place]);
        expect(content(place), 'v1 + saving');
      });

      test('Sibelius missing: the file written new goes again', () async {
        RdSibeliusSync.openFile = (_) async => false;
        final sync = await app();
        expect(await view(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.notOpened);
        expect(scores(), isEmpty);
      });

      test('offline: the file there opens as it is', () async {
        final sync = await app();
        await view(sync, 'https://x/partitur-1.sib');
        // Attendix has a newer version, but it cannot be loaded.
        server.files.clear();
        expect(await view(sync, 'https://x/partitur-2.sib'), RdSibeliusOpen.opened);
        expect(scores(), [place]);
      });

      test('another Werk with the same folder name gets its own folder', () async {
        final sync = await app();
        await view(sync, 'https://x/partitur-1.sib');
        server.files['https://x/other.sib'] = 'other';
        await view(sync, 'https://x/other.sib', songId: 2);
        expect(content(place), 'v1');
        expect(content('Attendix Noten/Orchester/Ouvertüre (2)/Partitur.sib'), 'other');
      });
    });

    test('changes another account made here are never uploaded by the next one', () async {
      var sync = await app(userId: 'u2');
      await view(sync, 'https://x/partitur-1.sib');
      File('${dir.path}/$place').writeAsStringSync('v1 + notes of u2');

      sync = await app();
      // Not offered as "Deine Datei" and never replaced: only here the
      // version of Attendix goes next to it.
      expect(await edit(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.opened);
      expect(content(place), 'v1 + notes of u2');
      const next = 'Attendix Noten/Orchester/Ouvertüre/Partitur (2).sib';
      expect(content(next), 'v1');
      expect(await sync.hasChangesNotUploaded('${dir.path}/$next'), isFalse);
    });

    group('the answer to the question', () {
      Future<RdSibeliusSync> asked() async {
        final sync = await app();
        await edit(sync, 'https://x/partitur-1.sib');
        await sync.finish(opened.single);
        File(opened.single).writeAsStringSync('v1 + mine');
        server.files['https://x/partitur-2.sib'] = 'v2';
        expect(await edit(sync, 'https://x/partitur-2.sib'), RdSibeliusOpen.newerInAttendix);
        return sync;
      }

      test('saved again while asked: asked again, nothing replaced', () async {
        final sync = await asked();
        File('${dir.path}/$place').writeAsStringSync('v1 + mine + more');
        expect(await edit(sync, 'https://x/partitur-2.sib', newer: RdNewerChoice.load), RdSibeliusOpen.newerInAttendix);
        expect(content(place), 'v1 + mine + more');
      });

      test('needs no second download (offline meanwhile)', () async {
        final sync = await asked();
        server.files.clear();
        expect(await edit(sync, 'https://x/partitur-2.sib', newer: RdNewerChoice.load), RdSibeliusOpen.opened);
        expect(content(place), 'v2');
      });

      test('offline without a question before: the old file is not opened in place of the chosen one', () async {
        final sync = await app();
        await view(sync, 'https://x/partitur-1.sib');
        server.files.clear();
        expect(await view(sync, 'https://x/partitur-2.sib', newer: RdNewerChoice.load), RdSibeliusOpen.notOpened);
      });
    });

    test('a file that cannot be read (open in Word) is neither asked about nor replaced', () async {
      final readFile = RdSibeliusSync.readFile;
      addTearDown(() => RdSibeliusSync.readFile = readFile);
      Directory('${dir.path}/Attendix Noten/Orchester/Ouvertüre').createSync(recursive: true);
      File('${dir.path}/$place').writeAsStringSync('v0 + mine');
      RdSibeliusSync.readFile =
          (f) async => f.path.endsWith('Partitur.sib') ? throw FileSystemException('locked', f.path) : f.readAsBytes();
      final sync = await app();
      expect(await edit(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.busy);
      expect(await view(sync, 'https://x/partitur-1.sib'), RdSibeliusOpen.busy);
      expect(content(place), 'v0 + mine');
      expect(scores(), [place]);
    });

    test('kept in step and replaced in Attendix meanwhile: the same copy takes the new version', () async {
      final sync = await app();
      await edit(sync, 'https://x/partitur-1.sib');
      // Someone else replaced the file: new address and storage name.
      server.files['https://x/partitur-2.sib'] = 'v2';
      expect(await edit(sync, 'https://x/partitur-2.sib'), RdSibeliusOpen.opened);
      expect(scores(), [place]);
      expect(content(place), 'v2');
    });
  });

  group('"Deine Datei wurde geändert"', () {
    Future<RdNewerChoice?> ask(WidgetTester tester, {required bool editing, required String tap}) async {
      RdNewerChoice? answer;
      var answered = false;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder:
                (context) => TextButton(
                  onPressed: () async {
                    answer = await rdAskNewerVersion(context, 'Partitur.sib', editing: editing);
                    answered = true;
                  },
                  child: const Text('open'),
                ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Deine Datei wurde geändert'), findsOneWidget);
      expect(find.textContaining('Dateien wiederherstellen'), editing ? findsOneWidget : findsNothing);
      await tester.tap(find.text(tap));
      await tester.pumpAndSettle();
      expect(answered, isTrue);
      return answer;
    }

    testWidgets('offers "Meine Datei öffnen" and "Fassung aus Attendix laden"', (tester) async {
      expect(await ask(tester, editing: true, tap: 'Meine Datei öffnen'), RdNewerChoice.mine);
      expect(await ask(tester, editing: false, tap: 'Fassung aus Attendix laden'), RdNewerChoice.load);
      expect(await ask(tester, editing: true, tap: 'Abbrechen'), isNull);
    });
  });

  test('a Sibelius score opens from its place also without the right to edit, a removed version does not', () {
    final removed = readDartLibrary('lib/features/songs/presentation/widgets/work/removed_files_sheet.dart');
    expect(removed, contains('rdOpenWorkFile(button, ref, data.song, entry.songFile, removed: true)'));
    final actions = readDartLibrary('lib/features/songs/presentation/widgets/work/work_file_actions.dart');
    expect(actions, contains('if (!public && !removed && await rdViewInSibelius(context, ref, song, file)) return;'));
  });
}
