import 'dart:convert' show utf8;
import 'dart:io';

import 'package:attendix/core/services/downloads_folder.dart';
import 'package:attendix/core/services/native/document_opener.dart';
import 'package:attendix/core/services/zip_service.dart';
import 'package:attendix/core/services/zip_service_io.dart' as saver;
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
    });

    test('only a real extension is split off ("Mozart Op. 42" has none)', () {
      expect(downloadFileName('Mozart Op. 42', 1), 'Mozart Op. 42 (1)');
      expect(downloadFileName('Mozart Op.42', 1), 'Mozart Op.42 (1)');
      expect(downloadFileName('Mozart Op. 42.pdf', 1), 'Mozart Op. 42 (1).pdf');
      expect(downloadFileName('Lied.mp3', 3), 'Lied (3).mp3');
      expect(fileExtensionStart('Mozart Op. 42'), -1);
      expect(fileExtensionStart('noten.tar'), 5);
    });

    test('NUL, control and direction characters go (no extension spoofing)', () {
      expect(downloadFileName('test.command\x00.pdf', 0), 'test.command.pdf');
      expect(downloadFileName('a\tb\nc\x7f.pdf', 0), 'abc.pdf');
      // "rdp\u202Efdp.exe" would show as "rdpexe.pdf" in the Finder.
      expect(downloadFileName('rdp\u202Efdp.exe', 0), 'rdpfdp.exe');
      for (final mark in ['\u200E', '\u200F', '\u202A', '\u202D', '\u2066', '\u2069']) {
        expect(downloadFileName('No${mark}ten.pdf', 1), 'Noten (1).pdf');
      }
      for (final mark in ['\u061C', '\u200B', '\u2028', '\u2060', '\uFEFF', '\x85', '\x9f']) {
        expect(downloadFileName('Lied$mark.mp3', 0), 'Lied.mp3');
      }
      expect(downloadFileName('\x00', 0), 'datei');
    });

    test('leading dots go: no hidden files', () {
      expect(downloadFileName('.hidden', 0), 'hidden');
      expect(downloadFileName('...noten.pdf', 1), 'noten (1).pdf');
      expect(downloadFileName('.pdf', 0), 'pdf');
      expect(downloadFileName(' \u200E.zshrc', 0), 'zshrc');
      expect(downloadFileName('. .zshrc', 0), 'zshrc');
      expect(downloadFileName('.\u00A0.x', 0), 'x');
    });

    test('a long stem is cut to 200 UTF-8 bytes before the extension, never inside a character', () {
      final long = downloadFileName('${'ä' * 150}.pdf', 12);
      final stem = long.substring(0, long.length - ' (12).pdf'.length);
      expect(long, endsWith(' (12).pdf'));
      expect(utf8.encode(stem).length, lessThanOrEqualTo(maxFileStemBytes));
      expect(stem, 'ä' * 100);
      expect(utf8.encode(long).length, lessThan(255));
      // 4-byte characters (emoji) stay whole.
      final emoji = downloadFileName('${'🎻' * 60}.pdf', 0);
      expect(emoji, '${'🎻' * 50}.pdf');
      expect(truncateUtf8('aé', 2), 'a');
    });

    test('no folders in the name, never empty', () {
      expect(downloadFileName('a/b:c.pdf', 0), 'a_b_c.pdf');
      expect(downloadFileName('  ', 0), 'datei');
      expect(downloadFileName('..', 0), 'datei');
    });
  });

  group('ZipService.sanitizeFileName', () {
    test('no NUL, control or direction characters, no leading dots', () {
      expect(ZipService.sanitizeFileName('Ave\x00 Maria'), 'Ave_Maria');
      expect(ZipService.sanitizeFileName('\u202Eevil\u2066'), 'evil');
      expect(ZipService.sanitizeFileName('..Messe'), 'Messe');
      expect(ZipService.sanitizeFileName('a/b:c?'), 'a_b_c_');
      expect(ZipService.sanitizeFileName('\x00\x01'), 'songs');
    });

    test('at most 200 UTF-8 bytes', () {
      final name = ZipService.sanitizeFileName('ö' * 300);
      expect(utf8.encode(name).length, lessThanOrEqualTo(maxFileStemBytes));
      expect(name, 'ö' * 100);
    });
  });

  group('ZipService.uniqueArchiveName', () {
    test('entries are cleaned like files in Downloads (no zip slip, no spoofing)', () {
      final used = <String>{};
      expect(ZipService.uniqueArchiveName('../../etc/evil.pdf', used), '_.._etc_evil.pdf');
      expect(ZipService.uniqueArchiveName('/abs/x.pdf', used), '_abs_x.pdf');
      expect(ZipService.uniqueArchiveName('rdp\u202Efdp.exe', used), 'rdpfdp.exe');
      expect(ZipService.uniqueArchiveName('.hidden', used), 'hidden');
      expect(ZipService.uniqueArchiveName('a\x00b.pdf', used), 'ab.pdf');
    });

    test('only a real extension is split off', () {
      final used = <String>{};
      expect(ZipService.uniqueArchiveName('Mozart Op. 42', used), 'Mozart Op. 42');
      expect(ZipService.uniqueArchiveName('Mozart Op. 42', used), 'Mozart Op. 42 (2)');
      expect(ZipService.uniqueArchiveName('Noten.pdf', used), 'Noten.pdf');
      expect(ZipService.uniqueArchiveName('noten.PDF', used), 'noten (2).PDF');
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

    test('a NUL or a long name still lands as one visible file in Downloads', () async {
      final path = await saver.saveDownload(Uint8List.fromList([1]), '..test.command\x00${'x' * 300}.pdf');

      expect(path, endsWith('.pdf'));
      final name = path!.split(Platform.pathSeparator).last;
      expect(name, startsWith('test.command'));
      expect(utf8.encode(name).length, lessThan(255));
      expect(downloads.listSync().single.path, endsWith(name));
    });

    test('Downloads not writable: DownloadsFolderException', () async {
      saver.downloadsDirectoryLookup = () async => Directory('${downloads.path}/missing/deeper');

      await expectLater(
        saver.saveDownload(Uint8List.fromList([1]), 'violine.pdf'),
        throwsA(isA<DownloadsFolderException>()),
      );
    });
  });

  group('revealInFolder', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('de.attendix/open_document');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final originalLauncher = revealFallbackLauncher;
    final launched = <Uri>[];

    setUp(() {
      launched.clear();
      revealFallbackLauncher = (uri) async {
        launched.add(uri);
        return true;
      };
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      revealFallbackLauncher = originalLauncher;
      messenger.setMockMethodCallHandler(channel, null);
    });

    test('Mac app: asks the native side to select the file', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });

      expect(await revealInFolder('/Users/x/Downloads/violine.pdf'), isTrue);
      expect(calls.single.method, 'reveal');
      expect(calls.single.arguments, {'path': '/Users/x/Downloads/violine.pdf'});
      expect(launched, isEmpty);
    });

    test('native side refuses (outside Downloads, missing): false, no fallback', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      messenger.setMockMethodCallHandler(channel, (call) async => false);

      expect(await revealInFolder('/etc/passwd'), isFalse);
      expect(launched, isEmpty);
    });

    test('wrong arguments (FlutterError): false, no fallback', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      messenger.setMockMethodCallHandler(channel, (call) async => throw PlatformException(code: 'bad_arguments'));

      expect(await revealInFolder('/Users/x/Downloads/violine.pdf'), isFalse);
      expect(launched, isEmpty);
    });

    test('older Mac build without "reveal": opens the folder of the file', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      messenger.setMockMethodCallHandler(channel, null);

      expect(await revealInFolder('/Users/x/Downloads/violine.pdf'), isTrue);
      expect(launched.single, Uri.file('/Users/x/Downloads/'));
    });

    test('fallback that fails: false instead of an error', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      revealFallbackLauncher = (uri) async => throw Exception('no Finder');

      expect(await revealInFolder('/Users/x/Downloads/violine.pdf'), isFalse);
    });

    test('off the Mac and Windows it does nothing', () async {
      for (final platform in [TargetPlatform.iOS, TargetPlatform.android, TargetPlatform.linux]) {
        debugDefaultTargetPlatformOverride = platform;
        messenger.setMockMethodCallHandler(channel, (call) async => fail('no channel call on $platform'));
        expect(await revealInFolder('/Users/x/Downloads/violine.pdf'), isFalse);
      }
      expect(launched, isEmpty);
    });

    test('the native reveal only shows existing files inside Downloads', () {
      final swift = File('macos/Runner/MainFlutterWindow.swift').readAsStringSync();
      final reveal = swift.substring(swift.indexOf('static func revealDownload'));
      expect(swift.indexOf('switch call.method'), lessThan(swift.indexOf('call.arguments as?')));
      expect(swift, contains('FlutterError('));
      expect(reveal, contains('path.hasPrefix("/")'));
      expect(reveal, contains(r'!path.contains("\0")'));
      expect(reveal, contains('resolvingSymlinksInPath()'));
      expect(reveal, contains('.downloadsDirectory'));
      expect(reveal, contains('fileExists(atPath:'));
    });
  });

  group('web download', () {
    test('the object URL lives 60 s after the click', () {
      final web = readDartLibrary('lib/core/services/zip_service_web.dart');
      expect(web, contains('Duration(seconds: 60), () {\n    web.URL.revokeObjectURL(url);'));
    });
  });

  group('Werk downloads use the Downloads saver', () {
    test('single file and ZIP go through saveDownload, not the share sheet', () {
      final actions = readDartLibrary('lib/features/songs/presentation/widgets/work/work_file_actions.dart');
      final zip = readDartLibrary('lib/core/services/zip_service.dart');
      final publicPage = readDartLibrary('lib/features/songs/presentation/pages/work_page_public.dart');

      expect(actions, contains('file_saver.saveDownload('));
      expect(actions, isNot(contains('file_saver.saveZipFile(')));
      expect(zip, contains('platform.saveDownload('));
      expect(publicPage, isNot(contains('file_saver.saveZipFile(')));
    });

    test('other platforms keep their behaviour (share sheet off the Mac and Windows)', () {
      final io = readDartLibrary('lib/core/services/zip_service_io.dart');
      expect(io, contains('platform != TargetPlatform.macOS && platform != TargetPlatform.windows'));
    });
  });
}
