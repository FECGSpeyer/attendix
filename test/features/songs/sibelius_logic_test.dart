import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/songs/data/work_files_logic.dart';
import 'package:attendix/features/songs/data/work_upload_logic.dart';
import 'package:attendix/features/songs/data/sibelius/sibelius_logic.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/source_reader.dart';

SongFile _file(String name, {String? storageName, String url = 'https://x/songs/1/2/a.pdf'}) =>
    SongFile(fileName: name, fileType: '', url: url, storageName: storageName);

void main() {
  test('Sibelius scores are recognised by name, storage name or URL', () {
    expect(rdIsSibeliusFile(_file('06 Ich weiß.SIB')), isTrue);
    expect(rdIsSibeliusFile(_file('Partitur', storageName: 'Partitur_123.sib')), isTrue);
    expect(rdIsSibeliusFile(_file('Partitur', url: 'https://x/songs/1/2/p_1.sib?t=1')), isTrue);
    expect(rdIsSibeliusFile(_file('06 Viola.pdf')), isFalse);
    expect(rdIsWordFile(_file('Ablauf.DOCX')), isTrue);
    expect(rdIsWordFile(_file('Ablauf.doc')), isFalse);
  });

  test('work folders are safe path segments', () {
    expect(rdSibeliusWorkFolder(number: 1, name: 'Ich weiß / an wen: ich glaube'), '1 Ich weiß - an wen- ich glaube');
    expect(rdSafePathSegment('..  '), 'Werk');
    expect(rdSafePathSegment('a' * 120).length, 80);
    expect(rdSibeliusCopyName('Lied.sib', '(aus Sibelius)'), 'Lied (aus Sibelius).sib');
    expect(rdSafePathSegment('${'a' * 100}.sib'), endsWith('.sib'));
    expect(rdSibeliusAttemptName('Ich weiß.sib', 5), 'Ich-wei_5.sib');
    expect(rdSibeliusAttemptName('Partitur', 5), 'Partitur_5.sib');
  });

  test('failed uploads are tried again soon, then every minute', () {
    expect([for (var n = 0; n <= 4; n++) rdSibeliusRetryDelay(n).inSeconds], [0, 15, 30, 60, 60]);
  });

  test('the real home is found from the sandbox container', () {
    expect(rdRealHome('/Users/leon/Library/Containers/io.stephanus.attendix/Data/Downloads'), '/Users/leon');
    expect(rdRealHome('/Users/leon/Downloads/Attendix'), '/Users/leon');
    expect(
      rdSibeliusPluginsFolder('/Users/leon'),
      '/Users/leon/Library/Application Support/Avid/Sibelius/Plugins',
    );
  });

  test('only part PDFs newer than the last ones taken are offered', () {
    final entries = {'/w/Stimmen/Viola.pdf': 200, '/w/Stimmen/Harfe.pdf': 300, '/w/Stimmen/alt.pdf': 100, '/w/Stimmen/x.txt': 400};
    expect(rdNewPartPdfs(entries, 150), ['/w/Stimmen/Harfe.pdf', '/w/Stimmen/Viola.pdf']);
  });

  test('stored copies survive a restart', () {
    const checkout = RdSibeliusCheckout(
      path: '/Users/leon/Downloads/Attendix/Sinfo/1 Lied/Lied.sib',
      tenantId: 42,
      songId: 7,
      userId: 'u1',
      url: 'https://x/songs/42/7/Lied_123.sib',
      storageName: 'Lied_123.sib',
      fileName: 'Lied.sib',
      note: 'Sibelius',
      hash: 'abc',
      modified: 1000,
      failedModified: 2000,
      failedAt: 3000,
      failCount: 2,
      attempts: ['Lied_9.sib'],
    );
    final restored = rdSibeliusStateFromJson(rdSibeliusStateJson([checkout], {'/f/Stimmen': 5}));
    expect(restored.checkouts.single.toJson(), checkout.toJson());
    expect(restored.partsSince, {'/f/Stimmen': 5});
    expect(rdSibeliusStateFromJson('kaputt').checkouts, isEmpty);
    expect(checkout.matches(42, 7, _file('Lied.sib', storageName: 'Lied_123.sib', url: 'https://other')), isTrue);
    expect(checkout.matches(43, 7, _file('Lied.sib', storageName: 'Lied_123.sib')), isFalse);
    // A try whose answer got lost is still the same file.
    expect(checkout.matches(42, 7, _file('Lied.sib', storageName: 'Lied_9.sib', url: 'https://new')), isTrue);
  });

  test('the plug-in is stored as UTF-16 BE and exports the score and the parts separately', () {
    final source = rdSibeliusPluginFor(rdAttendixAppPath('/Applications/Attendix.app/Contents/MacOS/Attendix'));
    final bytes = rdSibeliusPluginBytes(source);
    expect(bytes.sublist(0, 2), [0xFE, 0xFF]);
    final units = [for (var i = 2; i < bytes.length; i += 2) (bytes[i] << 8) | bytes[i + 1]];
    expect(String.fromCharCodes(units), source);
    // Brings this app to the front; a path that would break the string is not used.
    expect(source, contains('_App "/Applications/Attendix.app"'));
    expect(rdAttendixAppPath('/Users/a/Te"st/Attendix.app/Contents/MacOS/Attendix'), rdAttendixAppDefaultPath);
    expect(rdAttendixAppPath('/usr/bin/dart'), rdAttendixAppDefaultPath);
    // The full score as "Partitur.pdf" and one PDF per part, into the folder Attendix watches.
    expect(rdSibeliusPluginSource, contains('ExportScoreAsPDF(folder & Sibelius.PathSeparator & _ScoreFile)'));
    expect(rdSibeliusPluginSource, contains('_ScoreFile "$rdSibeliusScorePdf"'));
    expect(
      rdSibeliusPluginSource,
      contains("ExportPartsAsPDF(folder & Sibelius.PathSeparator & '%p.pdf', False, 0, False)"),
    );
    expect(rdSibeliusPluginSource, contains('_Subfolder "$rdSibeliusPartsFolder"'));
    // Marks the end of the export after the last part, before Attendix is started:
    // the running app then comes to the front itself.
    expect(rdSibeliusPluginSource, contains('_DoneFile "$rdSibeliusExportDone"'));
    final mark = rdSibeliusPluginSource.indexOf('CreateTextFile(folder & Sibelius.PathSeparator & _DoneFile)');
    expect(mark, greaterThan(rdSibeliusPluginSource.indexOf('ExportPartsAsPDF(')));
    expect(mark, lessThan(rdSibeliusPluginSource.indexOf('LaunchApplication(_App)')));
    // Asks first which parts (and whether the score) go to Attendix: check
    // boxes for up to 48 parts, a list beyond. Only the chosen ones are exported.
    expect(
      rdSibeliusPluginSource.indexOf('ShowChoice() = False'),
      lessThan(rdSibeliusPluginSource.indexOf('score.Save(')),
    );
    for (final dialog in ['Check4 "Dialog"', 'Check48 "Dialog"', 'Value "c47"', 'ChooseDialog "Dialog"']) {
      expect(rdSibeliusPluginSource, contains(dialog));
    }
    expect(
      rdSibeliusPluginSource,
      contains("ExportPartsAsPDF(folder & Sibelius.PathSeparator & '%p.pdf', False, chosen, False)"),
    );
    expect(rdSibeliusPluginSource, contains('if (withScore)\n{\n\tscore.ExportScoreAsPDF'));
    // Method bodies are double-quoted strings: no plain double quote inside.
    final bodies = RegExp(r'\t\w+ "\([^)]*\) \{(.*?)\}"\n', dotAll: true).allMatches(rdSibeliusPluginSource);
    expect(bodies.length, greaterThanOrEqualTo(8));
    for (final body in bodies) {
      expect(body.group(1)!.contains('"'), isFalse);
    }
  });

  test('each exported part replaces only its own PDF', () {
    SongFile pdf(String name, int? id) =>
        SongFile(fileName: name, fileType: 'application/pdf', url: 'u/$name', instrumentId: id);
    final v1 = pdf('05 Violine I.pdf', 7);
    final v2 = pdf('05korrigi Violine II.pdf', 7);
    final v3 = pdf('05korrigi Violine III.pdf', 7);
    final fl = pdf('05 Querflöte.pdf', 8);
    final kl = pdf('05 Klarinette 1.pdf', 9);
    final existing = [
      v1,
      v2,
      v3,
      fl,
      kl,
      SongFile(fileName: 'Violine.mp3', fileType: 'audio/mpeg', url: 'a', instrumentId: 7),
    ];
    expect(
      rdPartReplacements([
        (name: 'Violine III.pdf', instrumentId: 7, note: null),
        (name: 'Violine I.pdf', instrumentId: 7, note: null),
        (name: 'Violine II.pdf', instrumentId: 7, note: null),
        (name: 'Flöte.pdf', instrumentId: 8, note: null),
        (name: 'Klarinette in B.pdf', instrumentId: 9, note: null),
        (name: 'Violine IV.pdf', instrumentId: 7, note: null),
        (name: 'Pauken.pdf', instrumentId: null, note: null),
      ], existing),
      [v3, v1, v2, fl, kl, null, null],
    );
    // Own part first in the list of what it may replace.
    expect(rdPartReplaceOptions((name: 'Flöte.pdf', instrumentId: 8, note: null), existing).first, fl);
    // The exported full score is read as "Partitur" and replaces the score PDF.
    final score = SongFile(fileName: '05 Generalpartitur.pdf', fileType: 'application/pdf', url: 's', note: 'Partitur');
    final read = rdUploadRead(rdSibeliusScorePdf, instruments: const [], isChoir: false, workName: 'Werk');
    expect((read.file.guess.instrumentId, read.file.guess.note), (null, 'Partitur'));
    expect(
      rdPartReplacements([(name: rdSibeliusScorePdf, instrumentId: null, note: 'Partitur')], [...existing, score]),
      [score],
    );
  });

  test('replacing a file keeps the tenant filter on every query', () {
    final source = readDartLibrary('lib/core/services/song_file_service.dart');
    final start = source.indexOf('Future<SongFile?> _replaceFileContent(');
    final body = source.substring(start, source.indexOf('Future<void> _renameFile(', start));
    final queries = ".from('songs')".allMatches(body).length;
    expect(queries, 1);
    expect(RegExp(r"\.eq\('tenantId', tenantId\)").allMatches(body).length, queries);
    expect(body, contains("'songs/\$tenantId/\$songId/"));
    expect(body, contains('_selectSong(tenantId, songId'));
    expect(body, contains('_updateSong(tenantId, songId'));
    // The shared read and write of the song filter by tenant too.
    final helpers = source.substring(
      source.indexOf('Future<Map<String, dynamic>?> _selectSong('),
      source.indexOf('Future<void> _removeObjects('),
    );
    expect(".from('songs')".allMatches(helpers).length, 4);
    expect(RegExp(r"\.eq\('tenantId', tenantId\)").allMatches(helpers).length, 4);
  });
}
