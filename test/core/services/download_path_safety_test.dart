import 'dart:io';

import 'package:attendix/core/services/downloads_folder.dart';
import 'package:attendix/core/services/zip_service.dart';
import 'package:attendix/core/services/zip_service_io.dart' as saver;
import 'package:attendix/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/source_reader.dart';

/// File names from the server are saved directly in their folder, with
/// names every platform allows; the Windows app saves Werk downloads
/// straight into "Downloads".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('downloadFileName keeps the file in its folder', () {
    test('"../" and "..\\\\" become part of the name', () {
      for (final name in ['../../etc/passwd', r'..\..\Windows\win.ini', '../', '..', '.', r'.\x']) {
        final clean = downloadFileName(name, 0);
        expect(clean, isNot(contains('/')), reason: name);
        expect(clean, isNot(contains(r'\')), reason: name);
        expect(clean, isNot(startsWith('.')), reason: name);
        expect(clean, isNot(anyOf('', '.', '..')), reason: name);
      }
      expect(downloadFileName('../../x.pdf', 0), '_.._x.pdf');
      expect(downloadFileName(r'..\..\x.pdf', 0), '_.._x.pdf');
    });

    test('absolute paths and drives become a plain name', () {
      expect(downloadFileName('/etc/passwd', 0), '_etc_passwd');
      expect(downloadFileName(r'C:\Windows\System32\evil.dll', 0), 'C__Windows_System32_evil.dll');
      expect(downloadFileName(r'\\server\share\x.pdf', 0), '__server_share_x.pdf');
      expect(downloadFileName('C:x.pdf', 0), 'C_x.pdf');
    });

    test('Windows: reserved device names get a "_", forbidden characters go', () {
      for (final name in ['CON', 'con.pdf', 'NUL.txt', 'Aux', 'COM1.sib', 'lpt9.mp3', 'PRN .pdf', 'COM¹']) {
        final clean = downloadFileName(name, 0, windows: true);
        expect(clean, startsWith('_'), reason: name);
      }
      expect(downloadFileName('CON.pdf', 0, windows: true), '_CON.pdf');
      expect(downloadFileName('CON.pdf', 1, windows: true), '_CON (1).pdf');
      expect(downloadFileName('a<b>c"d|e?f*g.pdf', 0, windows: true), 'a_b_c_d_e_f_g.pdf');
      expect(downloadFileName('Lied. . ', 0, windows: true), 'Lied');
      expect(downloadFileName('CONSOLE.pdf', 0, windows: true), 'CONSOLE.pdf');
      // The Mac keeps the name as it was.
      expect(downloadFileName('CON.pdf', 0), 'CON.pdf');
      expect(downloadFileName('Wer?.pdf', 0), 'Wer?.pdf');
    });

    test('Windows: the whole name fits into maxLength, the extension stays', () {
      final name = downloadFileName('${'x' * 300}.pdf', 12, windows: true, maxLength: 40);
      expect(name.length, lessThanOrEqualTo(40));
      expect(name, endsWith(' (12).pdf'));
      // No half emoji at the cut.
      final emoji = downloadFileName('${'🎻' * 50}.pdf', 0, windows: true, maxLength: 9);
      expect(emoji, '🎻🎻.pdf');
      // A cut that leaves a device name still fits with its "_".
      expect(downloadFileName('CONSOLE.pdf', 0, windows: true, maxLength: 8).length, lessThanOrEqualTo(8));
    });

    test('childPath refuses every name with a folder in it', () {
      for (final name in ['', '.', '..', '../x', r'..\x', '/x', r'C:\x', 'C:x', 'a\x00b']) {
        expect(() => childPath('/tmp', name, separator: '/'), throwsA(isA<DownloadsFolderException>()), reason: name);
      }
      expect(childPath('/tmp/', 'x.pdf', separator: '/'), '/tmp/x.pdf');
      expect(childPath(r'C:\Users\a\Downloads', 'x.pdf', separator: r'\'), r'C:\Users\a\Downloads\x.pdf');      // Control characters, and on Windows a name it would change or a device.
      for (final name in ['a\x01b.pdf', 'a\nb.pdf', 'a\x1f.pdf']) {
        expect(() => childPath('/tmp', name, separator: '/'), throwsA(isA<DownloadsFolderException>()), reason: name);
      }
      for (final name in ['x.', 'x ', '.. ', 'CON', 'nul.pdf', r'CONIN$', r'conout$.txt', r'CLOCK$']) {
        expect(() => childPath(r'C:\d', name, separator: r'\'), throwsA(isA<DownloadsFolderException>()), reason: name);
      }
      expect(childPath('/tmp', 'x.', separator: '/'), '/tmp/x.');
      // Only one separator between folder and name.
      expect(childPath('/tmp//', 'x.pdf', separator: '/'), '/tmp/x.pdf');
      expect(childPath(r'C:\d\\', 'x.pdf', separator: r'\'), r'C:\d\x.pdf');
    });

    test(r'Windows: CONIN$, CONOUT$ and CLOCK$ are device names too', () {
      expect(downloadFileName(r'CONIN$.pdf', 0, windows: true), r'_CONIN$.pdf');
      expect(downloadFileName(r'conout$', 0, windows: true), r'_conout$');
      expect(downloadFileName(r'CLOCK$.txt', 0, windows: true), r'_CLOCK$.txt');
      expect(downloadFileName(r'CONIN$.pdf', 0), r'CONIN$.pdf');
    });

    test('Windows: only file types Attendix uses go into Downloads', () {
      for (final name in [
        'a.pdf', 'b.SIB', 'c.docx', 'd.mp3', 'e.m4a', 'f.wav', 'g.musicxml', 'h.mxl', 'i.mid', 'j.zip', //
        'k.png', 'l.jpg', 'Mozart Op. 42', 'Lied', 'BWV 1.2 Satz', 'Op.42',
      ]) {
        expect(windowsAllowedDownloadType(name), isTrue, reason: name);
      }
      for (final name in [
        'x.exe', 'x.url', 'x.lnk', 'x.library-ms', 'x.search-ms', 'x.settingcontent-ms', 'x.bat', 'x.cmd', 'x.ps1', //
        'x.js', 'x.vbs', 'x.hta', 'x.scr', 'x.msi', 'x.pdf.exe', 'x.{20D04FE0-3AEA-1069-A2D8-08002B30309D}', 'x.docm', 'x.doc', 'x.xls',
      ]) {
        expect(windowsAllowedDownloadType(name), isFalse, reason: name);
      }
    });
  });

  group('ZIP entries', () {
    test('follow the Windows naming rules on every platform, equal names get " (2)"', () {
      expect(
        ZipService.archiveEntryNames(['Wer?.pdf', 'CON.pdf', 'Lied.', 'a<b>.pdf', '../x.pdf', 'Wer_.pdf', r'CONIN$.sib']),
        ['Wer_.pdf', '_CON.pdf', 'Lied', 'a_b_.pdf', '_x.pdf', 'Wer_ (2).pdf', r'_CONIN$.sib'],
      );
      final zip = readDartLibrary('lib/core/services/zip_service.dart');
      expect(zip, contains('final names = archiveEntryNames('));
    });

    test('maxLength bounds a shared name also with " (12)"', () {
      final used = <String>{};
      for (var i = 0; i < 15; i++) {
        final name = ZipService.uniqueArchiveName('${'x' * 300}.pdf', used, windows: true, maxLength: 40);
        expect(name.length, lessThanOrEqualTo(40));
        expect(name, endsWith('.pdf'));
      }
    });
  });

  group('saveZipFile (share sheet on the phone)', () {
    late Directory root;
    late Directory temp;
    final originalTemp = saver.temporaryDirectoryLookup;
    final originalShare = saver.shareFiles;
    late List<String> shared;

    setUp(() {
      root = Directory.systemTemp.createTempSync('t12_root');
      temp = Directory('${root.path}/tmp')..createSync();
      shared = [];
      saver.temporaryDirectoryLookup = () async => temp;
      saver.shareFiles = (files, {text, sharePositionOrigin}) async => shared.addAll(files.map((f) => f.path));
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      saver.temporaryDirectoryLookup = originalTemp;
      saver.shareFiles = originalShare;
      root.deleteSync(recursive: true);
    });

    for (final name in ['../escape.pdf', '../../escape.pdf', r'..\escape.pdf', '/escape.pdf', r'C:\escape.pdf', '..', '']) {
      test('"$name" is written into a folder of its own inside the temporary folder', () async {
        await saver.saveZipFile(Uint8List.fromList([1, 2]), name);

        expect(root.listSync().map((e) => e.path), [temp.path], reason: 'nothing next to the temporary folder');
        final folder = temp.listSync().single as Directory;
        final written = folder.listSync();
        expect(written.single, isA<File>());
        expect(shared, [written.single.path]);
      });
    }

    test('Windows: the shared name is short enough for the temporary folder', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      await saver.saveZipFile(Uint8List.fromList([1]), '${'x' * 300}.pdf');
      await saver.saveZipFile(Uint8List.fromList([1]), 'CON.pdf');

      final names = shared.map((p) => p.split(Platform.pathSeparator).last).toList();
      expect(names.first.length, lessThanOrEqualTo(windowsShareMaxLength));
      expect(names.first, endsWith('.pdf'));
      expect(names.last, '_CON.pdf');
      expect(shareFileName('${'y' * 300}.pdf').length, lessThanOrEqualTo(windowsShareMaxLength));
    });

    test('folders of earlier shares are removed, other folders stay', () async {
      final original = saver.shareFolderMaxAge;
      addTearDown(() => saver.shareFolderMaxAge = original);
      final old = Directory('${temp.path}/attendix_share_old')..createSync();
      File('${old.path}/a.pdf').writeAsBytesSync([1]);
      final other = Directory('${temp.path}/other')..createSync();

      // Kept while younger than the limit (the receiving app may still read it).
      await saver.saveZipFile(Uint8List.fromList([1]), 'a.pdf');
      expect(old.existsSync(), isTrue);

      saver.shareFolderMaxAge = Duration.zero;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await saver.saveZipFile(Uint8List.fromList([1]), 'b.pdf');
      expect(old.existsSync(), isFalse);
      expect(other.existsSync(), isTrue);
      // The file just shared is still there.
      expect(File(shared.last).existsSync(), isTrue);
    });

    test('saveDownload on the phone keeps the share sheet and returns null', () async {
      expect(await saver.saveDownload(Uint8List.fromList([1]), '../noten.pdf'), isNull);
      expect(File(shared.single).parent.parent.path, temp.path);
      expect(shared.single, endsWith('${Platform.pathSeparator}_noten.pdf'));
    });
  });

  group('saveDownload in the Windows app', () {
    late Directory downloads;
    final original = saver.downloadsDirectoryLookup;
    final originalShare = saver.shareFiles;
    final originalMark = saver.markOfTheWebWriter;
    var sharedCalls = 0;
    late List<String> marked;

    setUp(() {
      downloads = Directory.systemTemp.createTempSync('t13_downloads');
      marked = [];
      saver.markOfTheWebWriter = (path) async => marked.add(path);
      saver.downloadsDirectoryLookup = () async => downloads;
      sharedCalls = 0;
      saver.shareFiles = (files, {text, sharePositionOrigin}) async => sharedCalls++;
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      saver.downloadsDirectoryLookup = original;
      saver.shareFiles = originalShare;
      saver.markOfTheWebWriter = originalMark;
      downloads.deleteSync(recursive: true);
    });

    test('writes into Downloads without the share dialog and returns the path', () async {
      final path = await saver.saveDownload(Uint8List.fromList([1, 2, 3]), 'violine.pdf');

      expect(path, '${downloads.path}${Platform.pathSeparator}violine.pdf');
      expect(File(path!).readAsBytesSync(), [1, 2, 3]);
      expect(sharedCalls, 0);
    });

    test('an existing file stays: "violine (1).pdf"', () async {
      File('${downloads.path}/violine.pdf').writeAsBytesSync([9]);

      final path = await saver.saveDownload(Uint8List.fromList([1]), 'violine.pdf');

      expect(path, endsWith('violine (1).pdf'));
      expect(File('${downloads.path}/violine.pdf').readAsBytesSync(), [9]);
    });

    test('reserved names, forbidden characters and "../" stay inside Downloads', () async {
      final names = <String>[];
      for (final name in ['CON.pdf', 'Wer?.pdf', '../../x.pdf', r'..\..\y.pdf', 'Lied.']) {
        final path = await saver.saveDownload(Uint8List.fromList([1]), name);
        expect(File(path!).parent.path, downloads.path, reason: name);
        names.add(path.split(Platform.pathSeparator).last);
      }
      expect(names, ['_CON.pdf', 'Wer_.pdf', '_.._x.pdf', '_.._y.pdf', 'Lied']);
    });

    test('a long name is cut so the whole path stays below 260 characters', () async {
      final path = await saver.saveDownload(Uint8List.fromList([1]), '${'x' * 300}.pdf');

      expect(path!.length, lessThanOrEqualTo(windowsMaxPath));
      expect(path, endsWith('.pdf'));
    });

    test('a Downloads folder that leaves no room for a name: an understandable error', () async {
      // Deep enough on every machine (Linux CI too): folders of 100
      // characters until only a few are left for the name.
      var deep = downloads;
      while (deep.path.length + 1 + 'x (1).pdf'.length <= windowsMaxPath) {
        deep = Directory('${deep.path}/${'d' * 100}')..createSync();
      }
      saver.downloadsDirectoryLookup = () async => deep;
      expect(deep.path.length + 1 + 'x (1).pdf'.length, greaterThan(windowsMaxPath));
      await expectLater(
        saver.saveDownload(Uint8List.fromList([1]), 'violine.pdf'),
        throwsA(isA<DownloadsFolderException>()),
      );
      expect(deep.listSync(), isEmpty);
    });

    test('marks the file as downloaded from the internet (Mark of the Web)', () async {
      final path = await saver.saveDownload(Uint8List.fromList([1]), 'violine.pdf');
      expect(marked, [path]);
    });

    test('a file system without streams (FAT32): the file stays, unmarked', () async {
      saver.markOfTheWebWriter = (path) async => throw FileSystemException('no streams', path);
      final path = await saver.saveDownload(Uint8List.fromList([7]), 'violine.pdf');
      expect(File(path!).readAsBytesSync(), [7]);
    });

    test('a file type Explorer would run is not saved (short message), Attendix types are', () async {
      for (final name in ['setup.exe', 'Noten.url', 'Noten.lnk', 'x.library-ms', 'Noten.pdf.exe', 'a.{20D04FE0-3AEA-1069-A2D8-08002B30309D}']) {
        await expectLater(
          saver.saveDownload(Uint8List.fromList([1]), name),
          throwsA(isA<BlockedFileTypeException>()),
          reason: name,
        );
      }
      expect(downloads.listSync(), isEmpty);
      expect(marked, isEmpty);
      expect(const BlockedFileTypeException().message(lookupAppLocalizations(const Locale('de'))),
          'Diese Art von Datei speichert die App aus Sicherheitsgründen nicht in Downloads.');
      for (final name in ['Partitur.sib', 'Stimmen.zip', 'Aufnahme.m4a', 'Mozart Op. 42']) {
        expect(await saver.saveDownload(Uint8List.fromList([1]), name), isNotNull, reason: name);
      }
    });

    test('the Mac app does not write a Zone.Identifier and keeps any file type', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = await saver.saveDownload(Uint8List.fromList([1]), 'tool.exe');
      expect(path, endsWith('tool.exe'));
      expect(marked, isEmpty);
    });
  });

  group('every save path cleans the server name', () {
    test('sharing one file names it with downloadFileName (share_plus writes it into temp)', () {
      final actions = readDartLibrary('lib/shared/widgets/components/actions.dart');
      expect(actions, contains('final name = shareFileName(file.fileName);'));
    });

    test('the PDF and Word viewers share under a cleaned name', () {
      final pdf = readDartLibrary('lib/features/songs/presentation/widgets/pdf_viewer_page.dart');
      final docx = readDartLibrary('lib/features/songs/presentation/widgets/docx_viewer_page.dart');
      expect(pdf, contains('final name = shareFileName(_pdfFileName);'));
      expect(docx, contains('final name = shareFileName('));
    });

    test('several files shared one by one follow the Windows rules in the Windows app', () {
      final actions = readDartLibrary('lib/features/songs/presentation/widgets/work/work_file_actions.dart');
      expect(actions, contains('final windows = defaultTargetPlatform == TargetPlatform.windows;'));
      expect(actions, contains('maxLength: windows ? windowsShareMaxLength : null'));
      expect(ZipService.uniqueArchiveName('CON.pdf', {}, windows: true), '_CON.pdf');
      expect(ZipService.uniqueArchiveName('CON.pdf', {}), 'CON.pdf');
    });

    test('shareFileName cleans like a download', () {
      expect(shareFileName('../../x.pdf'), '_.._x.pdf');
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      expect(shareFileName('CON.pdf'), '_CON.pdf');
    });

    test('the audio cache only takes a real extension from the name', () {
      final audio = readDartLibrary('lib/core/services/audio_player/audio_player_service.dart');
      expect(audio, contains('final dot = fileExtensionStart(fileName);'));
      expect(audio, isNot(contains("fileName.lastIndexOf('.')")));
    });

    test('the song options sheet saves into Downloads in the desktop app, not via the browser', () {
      final sheet = readDartLibrary('lib/features/self_service/presentation/widgets/song_options_sheet.dart');
      expect(sheet, contains('file_saver.saveDownload(bytes, file.fileName)'));
      expect(sheet, contains('showSavedToDownloads(context, path)'));
      expect(sheet, contains('showSavedToDownloads(root, path)'));
      final desktop = sheet.indexOf('defaultTargetPlatform == TargetPlatform.windows');
      expect(desktop, greaterThan(0));
      expect(desktop, lessThan(sheet.indexOf('NativeFileService.openUrl(url')));
    });
  });
}
