import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/providers/connectivity_provider.dart';
import 'package:attendix/core/services/song_file_service.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_logic.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_sync.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import '../../helpers/source_reader.dart';
import '../../mocks/supabase_mocks.dart';

/// Bug: a .sib of a Werk opened again later came up as "Partitur (2).sib"
/// (Mac and Windows app) or, without the right to edit, as a new download
/// "Partitur (1).sib" each time. Now a score has one place per Werk and file.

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

    test('the same content or the same Attendix file is opened again', () {
      expect(rdExistingCopyChoice(localHash: server, serverHash: server), RdExistingCopy.reuse);
      expect(rdKnownCopyCurrent((url: 'u1', hash: _hash('v1')), 'u1'), isTrue);
      expect(rdKnownCopyCurrent((url: 'u1', hash: _hash('v1')), 'u2'), isFalse);
      expect(rdKnownCopyCurrent(null, 'u1'), isFalse);
    });

    test('unchanged here but newer in Attendix: replaced', () {
      expect(
        rdExistingCopyChoice(localHash: _hash('v1'), serverHash: server, known: (url: 'u1', hash: _hash('v1'))),
        RdExistingCopy.overwrite,
      );
    });

    test('changed here (or unknown, or not readable) and different in Attendix: never overwritten', () {
      final known = (url: 'u1', hash: _hash('v1'));
      expect(rdExistingCopyChoice(localHash: _hash('mine'), serverHash: server, known: known), RdExistingCopy.besides);
      expect(rdExistingCopyChoice(localHash: _hash('v1'), serverHash: server), RdExistingCopy.besides);
      expect(rdExistingCopyChoice(localHash: null, serverHash: server, known: known), RdExistingCopy.besides);
    });

    test('is remembered across a restart, the newest ones kept', () {
      final known = {for (var i = 0; i < rdKnownCopiesMax + 5; i++) '/p$i.sib': (url: 'u$i', hash: 'h$i')};
      final restored = rdKnownCopiesFromJson(rdKnownCopiesJson(known));
      expect(restored, hasLength(rdKnownCopiesMax));
      expect(restored.containsKey('/p0.sib'), isFalse);
      expect(restored['/p${rdKnownCopiesMax + 4}.sib'], (url: 'u${rdKnownCopiesMax + 4}', hash: 'h${rdKnownCopiesMax + 4}'));
      expect(rdKnownCopiesFromJson('not json'), isEmpty);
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
    Future<RdSibeliusSync> app() async {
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
      final sync = container.read(rdSibeliusSyncProvider.notifier);
      await sync.start();
      return sync;
    }

    SongFile file(String url) => SongFile(fileName: 'Partitur.sib', fileType: '', url: url, storageName: url.split('/').last);

    Future<RdSibeliusOpen> edit(RdSibeliusSync sync, String url) =>
        sync.edit(service: server, songId: 1, songName: 'Ouvertüre', groupName: 'Orchester', file: file(url));

    Future<RdSibeliusOpen> view(RdSibeliusSync sync, String url) =>
        sync.view(service: server, songId: 1, songName: 'Ouvertüre', groupName: 'Orchester', file: file(url));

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

    test('unchanged here, newer in Attendix: the new version replaces it in place', () async {
      final sync = await app();
      await edit(sync, 'https://x/partitur-1.sib');
      await sync.finish(opened.single);
      server.files['https://x/partitur-2.sib'] = 'v2';

      await edit(sync, 'https://x/partitur-2.sib');
      expect(scores(), [place]);
      expect(content(place), 'v2');
    });

    test('changed here and newer in Attendix: nothing is overwritten, the new version goes next to it', () async {
      final sync = await app();
      await edit(sync, 'https://x/partitur-1.sib');
      await sync.finish(opened.single);
      File(opened.single).writeAsStringSync('v1 + mine');
      server.files['https://x/partitur-2.sib'] = 'v2';

      await edit(sync, 'https://x/partitur-2.sib');
      expect(scores(), ['Attendix Noten/Orchester/Ouvertüre/Partitur (2).sib', place]);
      expect(content(place), 'v1 + mine');
      expect(content('Attendix Noten/Orchester/Ouvertüre/Partitur (2).sib'), 'v2');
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

      test('a newer version in Attendix replaces an unchanged file; a changed one stays', () async {
        final sync = await app();
        await view(sync, 'https://x/partitur-1.sib');
        server.files['https://x/partitur-2.sib'] = 'v2';
        await view(sync, 'https://x/partitur-2.sib');
        expect(scores(), [place]);
        expect(content(place), 'v2');

        File('${dir.path}/$place').writeAsStringSync('v2 + mine');
        server.files['https://x/partitur-3.sib'] = 'v3';
        await view(sync, 'https://x/partitur-3.sib');
        expect(content(place), 'v2 + mine');
        expect(content('Attendix Noten/Orchester/Ouvertüre/Partitur (2).sib'), 'v3');
      });

      test('is not kept in step (nothing is uploaded)', () async {
        final sync = await app();
        await view(sync, 'https://x/partitur-1.sib');
        expect(await sync.hasChangesNotUploaded(opened.single), isFalse);
      });
    });
  });

  test('a Sibelius score opens from its place also without the right to edit', () {
    final actions = readDartLibrary('lib/features/songs/presentation/widgets/work/work_file_actions.dart');
    expect(actions, contains('if (!public && await rdViewInSibelius(ref, song, file)) return;'));
  });
}
