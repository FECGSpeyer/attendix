import 'dart:io';

import 'package:attendix/core/services/downloads_folder.dart';
import 'package:attendix/core/services/zip_service.dart';
import 'package:attendix/core/services/zip_service_io.dart' as saver;
import 'package:flutter/foundation.dart';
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
      expect(childPath(r'C:\Users\a\Downloads', 'x.pdf', separator: r'\'), r'C:\Users\a\Downloads\x.pdf');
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
    var sharedCalls = 0;

    setUp(() {
      downloads = Directory.systemTemp.createTempSync('t13_downloads');
      saver.downloadsDirectoryLookup = () async => downloads;
      sharedCalls = 0;
      saver.shareFiles = (files, {text, sharePositionOrigin}) async => sharedCalls++;
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      saver.downloadsDirectoryLookup = original;
      saver.shareFiles = originalShare;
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
      final deep = Directory('${downloads.path}/${'d' * 100}/${'e' * 100}')..createSync(recursive: true);
      saver.downloadsDirectoryLookup = () async => deep;
      // Only a few characters are left for the name.
      if (deep.path.length + 1 + 'x (1).pdf'.length <= windowsMaxPath) {
        markTestSkipped('temporary folder too short for this case');
        return;
      }
      await expectLater(
        saver.saveDownload(Uint8List.fromList([1]), 'violine.pdf'),
        throwsA(isA<DownloadsFolderException>()),
      );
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
      expect(actions, contains('windows: defaultTargetPlatform == TargetPlatform.windows'));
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
      final desktop = sheet.indexOf('defaultTargetPlatform == TargetPlatform.windows');
      expect(desktop, greaterThan(0));
      expect(desktop, lessThan(sheet.indexOf('NativeFileService.openUrl(url')));
    });
  });
}
