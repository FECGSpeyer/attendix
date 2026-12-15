import 'dart:io';

import 'package:attendix/core/services/native/document_opener.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('de.attendix/open_document');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('Mac app hands the file to the native opener (brings the app to the front)', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    MethodCall? sent;
    messenger.setMockMethodCallHandler(channel, (call) async {
      sent = call;
      return true;
    });

    final opened = await openDocumentInApp(Uri.file('/Users/x/Downloads/Attendix Noten/A/1 Werk/Partitur.sib'));

    expect(opened, isTrue);
    expect(sent?.method, 'open');
    expect(sent?.arguments, {'path': '/Users/x/Downloads/Attendix Noten/A/1 Werk/Partitur.sib'});
  });

  group('Windows app: "Im Ordner zeigen" (explorer /select,)', () {
    final starter = windowsProcessStarter;
    final exists = windowsFileExists;
    final downloads = windowsDownloadsDirectory;
    final started = <(String, List<String>)>[];
    final present = <String>{};

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      started.clear();
      present
        ..clear()
        ..add(r'C:\Users\x\Downloads\Attendix Noten\Chor\12 Werk\Partitur.sib');
      windowsProcessStarter = (exe, args) async => started.add((exe, args));
      windowsFileExists = (path) async => present.contains(path);
      windowsDownloadsDirectory = () async => Directory(r'C:\Users\x\Downloads');
      messenger.setMockMethodCallHandler(channel, (call) async => fail('no channel on Windows'));
    });

    tearDown(() {
      windowsProcessStarter = starter;
      windowsFileExists = exists;
      windowsDownloadsDirectory = downloads;
    });

    test('opens Explorer with the file selected ("/" become "\\")', () async {
      expect(await revealInFolder(r'C:\Users\x\Downloads/Attendix Noten/Chor/12 Werk/Partitur.sib'), isTrue);
      expect(started.single.$1, windowsExplorer());
      expect(windowsExplorer(), matches(RegExp(r'^[A-Za-z]:\\.*\\explorer\.exe$', caseSensitive: false)));
      expect(started.single.$2, ['/select,', r'C:\Users\x\Downloads\Attendix Noten\Chor\12 Werk\Partitur.sib']);
    });

    test('Downloads is compared without regard to case', () async {
      windowsDownloadsDirectory = () async => Directory(r'c:\users\X\downloads\');
      expect(await revealInFolder(r'C:\Users\x\Downloads\Attendix Noten\Chor\12 Werk\Partitur.sib'), isTrue);
    });

    test('only an existing file inside Downloads', () async {
      for (final path in [
        r'C:\Windows\System32\cmd.exe',
        r'C:\Users\x\Downloads\..\Desktop\a.sib',
        r'C:\Users\x\Downloads\.\a.sib',
        r'C:\Users\x\DownloadsX\a.sib',
        r'\\server\share\Downloads\a.sib',
        r'C:\Users\x\Downloads\a"b.sib',
        r'C:\Users\x\Downloads\.. \Desktop\a.sib',
        r'C:\Users\x\Downloads\Attendix Noten.\a.sib',
        r'Downloads\a.sib',
      ]) {
        present.add(path);
        expect(await revealInFolder(path), isFalse, reason: path);
      }
      expect(await revealInFolder(r'C:\Users\x\Downloads\Attendix Noten\Chor\12 Werk\Fehlt.sib'), isFalse);
      expect(started, isEmpty);
    });

    test('opening hands the plain path to Explorer (no file: URL, "ü" stays), only inside Downloads', () async {
      const path = r'C:\Users\x\Downloads\Attendix Noten\Chor\12 Ouvertüre\Partitur.sib';
      present.add(path);
      expect(await openDocumentInApp(Uri.file(path, windows: true)), isTrue);
      expect(started.single.$1, windowsExplorer());
      expect(started.single.$2, [path]);

      started.clear();
      present.add(r'C:\Windows\System32\calc.exe');
      expect(await openDocumentInApp(Uri.file(r'C:\Windows\System32\calc.exe', windows: true)), isFalse);
      expect(await openDocumentInApp(Uri.file(r'C:\Users\x\Downloads\Fehlt.sib', windows: true)), isFalse);
      expect(started, isEmpty);
    });

    test('opening hands only a score or a Word document to Explorer ("Im Ordner zeigen" shows any file)', () async {
      for (final name in ['Setup.exe', 'run.bat', 'run.cmd', 'Link.lnk', 'a.ps1', 'Stimmen.pdf', 'Partitur.sib.exe']) {
        final path = 'C:\\Users\\x\\Downloads\\Attendix Noten\\Chor\\12 Werk\\$name';
        present.add(path);
        expect(await openDocumentInApp(Uri.file(path, windows: true)), isFalse, reason: name);
      }
      expect(started, isEmpty);
      for (final name in ['Partitur.SIB', 'Programmheft.docx']) {
        final path = 'C:\\Users\\x\\Downloads\\Attendix Noten\\Chor\\12 Werk\\$name';
        present.add(path);
        expect(await openDocumentInApp(Uri.file(path, windows: true)), isTrue, reason: name);
      }
      expect(started, hasLength(2));
      present.add(r'C:\Users\x\Downloads\Attendix Noten\Stimmen.pdf');
      expect(await revealInFolder(r'C:\Users\x\Downloads\Attendix Noten\Stimmen.pdf'), isTrue);
      expect(windowsOpenableDocument('a.docx'), isTrue);
      expect(windowsOpenableDocument('a.docm'), isFalse);
    });

    test(r'Downloads at a drive root ("D:\") opens and shows its files', () async {
      windowsDownloadsDirectory = () async => Directory(r'D:\');
      const path = r'D:\Attendix Noten\Chor\12 Werk\Partitur.sib';
      present.add(path);
      expect(await openDocumentInApp(Uri.file(path, windows: true)), isTrue);
      expect(await revealInFolder('D:/Attendix Noten/Chor/12 Werk/Partitur.sib'), isTrue);
      // An empty segment ("D:\\…", a root joined with an extra "\") stays refused.
      present.add(r'D:\\Attendix Noten\Partitur.sib');
      expect(await revealInFolder(r'D:\\Attendix Noten\Partitur.sib'), isFalse);
    });

    test('a name Explorer would cut at a comma or expand (%VAR%): its folder opens instead', () async {
      for (final name in ['Violine_1,2.pdf', '%USERPROFILE%.pdf', 'Noten 50%.pdf']) {
        started.clear();
        final path = 'C:\\Users\\x\\Downloads\\$name';
        present.add(path);
        expect(await revealInFolder(path), isTrue, reason: name);
        expect(started.single.$1, windowsExplorer(), reason: name);
        expect(started.single.$2, [r'C:\Users\x\Downloads'], reason: name);
      }
      // With a space Dart quotes the argument: the comma stays inside it.
      started.clear();
      present.add(r'C:\Users\x\Downloads\Attendix Noten\a,b.sib');
      expect(await revealInFolder(r'C:\Users\x\Downloads\Attendix Noten\a,b.sib'), isTrue);
      expect(started.single.$2, ['/select,', r'C:\Users\x\Downloads\Attendix Noten\a,b.sib']);
    });

    test('a folder Explorer would read differently too: nothing starts, false', () async {
      windowsDownloadsDirectory = () async => Directory(r'C:\Users\%x%\Downloads');
      present.add(r'C:\Users\%x%\Downloads\a.pdf');
      expect(await revealInFolder(r'C:\Users\%x%\Downloads\a.pdf'), isFalse);
      expect(started, isEmpty);
      expect(windowsRevealFolder(r'D:\a,b.pdf'), r'D:\');
      expect(windowsRevealFolder(r'C:\Users\x\Downloads\a,b.pdf'), r'C:\Users\x\Downloads');
      expect(windowsRevealFolder(r'C:\Users\a,b\Downloads\c,d.pdf'), isNull);
    });

    test('opening never hands Explorer a name it would cut or expand', () async {
      for (final name in ['Partitur_1,2.sib', '%APPDATA%.docx']) {
        final path = 'C:\\Users\\x\\Downloads\\$name';
        present.add(path);
        expect(await openDocumentInApp(Uri.file(path, windows: true)), isFalse, reason: name);
      }
      expect(started, isEmpty);
      expect(windowsExplorerTakesPath(r'C:\a b\c,d.sib'), isTrue);
      expect(windowsExplorerTakesPath(r'C:\a\c,d.sib'), isFalse);
      expect(windowsExplorerTakesPath(r'C:\a b\%x%.sib'), isFalse);
    });

    test('no Downloads folder or Explorer failing to start: false instead of an error', () async {
      windowsDownloadsDirectory = () async => null;
      expect(await revealInFolder(r'C:\Users\x\Downloads\Attendix Noten\Chor\12 Werk\Partitur.sib'), isFalse);
      windowsDownloadsDirectory = () async => Directory(r'C:\Users\x\Downloads');
      windowsProcessStarter = (exe, args) async => throw const ProcessException('explorer.exe', []);
      expect(await revealInFolder(r'C:\Users\x\Downloads\Attendix Noten\Chor\12 Werk\Partitur.sib'), isFalse);
    });
  });
}
