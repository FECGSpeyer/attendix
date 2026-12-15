import 'dart:async';
import 'dart:io';

import 'package:attendix/core/services/song_file_service.dart';
import 'package:attendix/core/services/zip_service_io.dart' as saver;
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/songs/presentation/widgets/work/work_file_actions.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/source_reader.dart';

/// Ticket #5 (review): a second click on "Herunterladen" while the same file
/// is still loading saves nothing extra ("Noten (1).pdf").
void main() {
  testWidgets('double click on "Herunterladen" saves the file once', (tester) async {
    final downloads = Directory.systemTemp.createTempSync('t5_guard');
    addTearDown(() => downloads.deleteSync(recursive: true));
    final original = saver.downloadsDirectoryLookup;
    saver.downloadsDirectoryLookup = () async => downloads;
    addTearDown(() => saver.downloadsDirectoryLookup = original);
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final files = _GatedFiles();
    late BuildContext context;
    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [songFileServiceProvider.overrideWithValue(files)],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (c, r, _) {
                context = c;
                ref = r;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );

    const song = Song(name: 'Ouvertüre');
    const file = SongFile(fileName: 'violine.pdf', fileType: 'application/pdf', url: 'local://violine.pdf');
    final results = await tester.runAsync(() async {
      // Created here: a Completer from the fake-async zone of the test would
      // only finish on tester.pump.
      final gate = files.gate = Completer<void>();
      final first = rdDownloadWorkFiles(context, ref, song, [file]);
      final second = await rdDownloadWorkFiles(context, ref, song, [file]);
      gate.complete();
      return [await first, second];
    });

    expect(results, [true, false]);
    expect(files.downloads, ['local://violine.pdf']);
    expect(downloads.listSync().map((f) => f.uri.pathSegments.last), ['violine.pdf']);
    expect(rdDownloadsInFlight, isEmpty);
    // The public Werk page downloads through the same actions (no own
    // download code), so the same guard holds there.
    final publicPage = readDartLibrary('lib/features/songs/presentation/pages/work_page_public.dart');
    expect(publicPage, contains('rdShowWorkFileActions('));
    expect(publicPage, isNot(contains('downloadFileBytes(')));

    // After the first one finished, a new click downloads again.
    files.gate = null;
    final again = await tester.runAsync(() => rdDownloadWorkFiles(context, ref, song, [file]));
    expect(again, isTrue);
    expect(files.downloads, hasLength(2));
    // Reset before the test ends (flutter_test checks it), also kept in
    // tearDown for a failing expect.
    debugDefaultTargetPlatformOverride = null;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 7));
  });
}

class _GatedFiles implements SongFileService {
  /// Holds the download until completed (none: answers right away).
  Completer<void>? gate;
  final downloads = <String>[];

  @override
  Future<Uint8List?> downloadFileBytes(String url) async {
    downloads.add(url);
    await gate?.future;
    return Uint8List.fromList([1, 2, 3]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
