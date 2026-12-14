import 'dart:io';

import 'package:attendix/core/services/downloads_folder.dart';
import 'package:attendix/core/services/zip_service_io.dart' as saver;
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/source_reader.dart';

/// Ticket #5: "Herunterladen" of a Werk file in the Mac app saves into
/// "Downloads" instead of opening the share sheet.
void main() {
  group('downloadFileName', () {
    test('keeps the name on the first try', () {
      expect(downloadFileName('Noten.pdf', 0), 'Noten.pdf');
    });

    test('numbers like the Finder: "Datei (1).pdf"', () {
      expect(downloadFileName('Noten.pdf', 1), 'Noten (1).pdf');
      expect(downloadFileName('Noten.v2.pdf', 2), 'Noten.v2 (2).pdf');
      expect(downloadFileName('Noten', 1), 'Noten (1)');
      expect(downloadFileName('.hidden', 1), '.hidden (1)');
    });

    test('no folders in the name, never empty', () {
      expect(downloadFileName('a/b:c.pdf', 0), 'a_b_c.pdf');
      expect(downloadFileName('  ', 0), 'datei');
      expect(downloadFileName('..', 0), 'datei');
    });
  });

  group('withoutSandboxContainer', () {
    test('the container Downloads becomes the real ~/Downloads', () {
      expect(
        withoutSandboxContainer('/Users/anna/Library/Containers/io.stephanus.attendix/Data/Downloads'),
        '/Users/anna/Downloads',
      );
    });

    test('a real path stays', () {
      expect(withoutSandboxContainer('/Users/anna/Downloads'), '/Users/anna/Downloads');
    });
  });

  group('saveDownload on macOS', () {
    late Directory downloads;
    final original = saver.downloadsDirectoryLookup;

    setUp(() {
      downloads = Directory.systemTemp.createTempSync('t5_downloads');
      saver.downloadsDirectoryLookup = () async => downloads;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      saver.downloadsDirectoryLookup = original;
      downloads.deleteSync(recursive: true);
    });

    test('writes the file into Downloads and returns its path', () async {
      final path = await saver.saveDownload(Uint8List.fromList([1, 2, 3]), 'violine.pdf');

      expect(path, '${downloads.resolveSymbolicLinksSync()}${Platform.pathSeparator}violine.pdf');
      expect(File(path!).readAsBytesSync(), [1, 2, 3]);
    });

    test('an existing file is not overwritten: "violine (1).pdf"', () async {
      File('${downloads.path}/violine.pdf').writeAsBytesSync([9]);

      final first = await saver.saveDownload(Uint8List.fromList([1]), 'violine.pdf');
      final second = await saver.saveDownload(Uint8List.fromList([2]), 'violine.pdf');

      expect(File('${downloads.path}/violine.pdf').readAsBytesSync(), [9]);
      expect(first, endsWith('violine (1).pdf'));
      expect(File(first!).readAsBytesSync(), [1]);
      expect(second, endsWith('violine (2).pdf'));
    });

    test('no Downloads folder: an understandable error, no crash', () async {
      saver.downloadsDirectoryLookup = () async => null;

      await expectLater(
        saver.saveDownload(Uint8List.fromList([1]), 'violine.pdf'),
        throwsA(isA<DownloadsFolderException>()),
      );
      expect(
        const DownloadsFolderException().message(lookupAppLocalizations(const Locale('de'))),
        'Die Datei konnte nicht in Downloads gespeichert werden.',
      );
    });

    test('Downloads not writable: DownloadsFolderException', () async {
      saver.downloadsDirectoryLookup = () async => Directory('${downloads.path}/missing/deeper');

      await expectLater(
        saver.saveDownload(Uint8List.fromList([1]), 'violine.pdf'),
        throwsA(isA<DownloadsFolderException>()),
      );
    });
  });

  group('Werk downloads use the Downloads saver', () {
    test('single file and ZIP go through saveDownload, not the share sheet', () {
      final actions = readDartLibrary('lib/features/songs/presentation/widgets/work/work_file_actions.dart');
      final zip = readDartLibrary('lib/core/services/zip_service.dart');
      final publicPage = readDartLibrary('lib/features/songs/presentation/pages/song_detail_page.dart');

      expect(actions, contains('file_saver.saveDownload('));
      expect(actions, isNot(contains('file_saver.saveZipFile(')));
      expect(zip, contains('platform.saveDownload('));
      expect(publicPage, isNot(contains('file_saver.saveZipFile(')));
    });

    test('other platforms keep their behaviour (share sheet off the Mac)', () {
      final io = readDartLibrary('lib/core/services/zip_service_io.dart');
      expect(io, contains('defaultTargetPlatform != TargetPlatform.macOS'));
    });
  });
}
