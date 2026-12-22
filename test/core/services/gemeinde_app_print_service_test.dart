import 'dart:typed_data';

import 'package:attendix/core/services/gemeinde_app_chat_service.dart';
import 'package:attendix/core/services/gemeinde_app_print_service.dart';
import 'package:attendix/core/services/native/native_file_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _Church implements ChurchPrinting {
  _Church(this.handled);

  final bool handled;

  @override
  Future<bool> available() async => true;

  @override
  Future<bool> print(Uint8List pdf, String name) async => handled;
}

void main() {
  const office = GemeindeAppPrinter(id: 'a', name: 'Büro');
  const hall = GemeindeAppPrinter(id: 'b', name: 'Saal', favorite: true);

  test('the favourite is preselected, a single printer too, several are not', () {
    expect(preselectPrinter([office, hall])?.id, 'b');
    expect(preselectPrinter([office])?.id, 'a');
    expect(preselectPrinter([office, const GemeindeAppPrinter(id: 'c', name: 'C')]), isNull);
    expect(preselectPrinter([]), isNull);
  });

  test('A5 files go to a filled A5 tray, A4 stays automatic', () {
    const empty = GemeindeAppTray(source: 'tray-1', mediaSize: 'a5', level: 0);
    const filled = GemeindeAppTray(source: 'tray-2', mediaSize: 'a5', level: 40);
    expect(suggestTray('a5', [empty, filled]), 'tray-2');
    expect(suggestTray('a5', [empty]), isNull);
    expect(suggestTray('a4', [const GemeindeAppTray(source: 'tray-1', mediaSize: 'a4')]), isNull);
    expect(suggestTray(null, [filled]), isNull);
  });

  test('reads the answer of the Gemeinde App', () {
    final printer = GemeindeAppPrinter.fromJson(const {
      'id': 'x',
      'favorite': true,
      'name': 'Kopierer',
      'site': 'speyer',
      'location': 'Büro',
      'supports_duplex': true,
      'color_allowed': false,
      'online': true,
      'trays': [
        {'source': 'tray-1', 'name': null, 'level': 80, 'media_size': 'a4'},
      ],
      'anywhere': false,
      'wifi_ssid': 'Bethaus',
      'on_site_network': false,
    });
    expect(printer.favorite, isTrue);
    expect(printer.place, 'Speyer · Büro');
    expect(printer.mayPrintHere, isFalse);
    expect(printer.trays.single.level, 80);
  });

  test('connect: code and unknown account', () {
    expect(formatConnectCode('482917'), '482 917');
    expect(formatConnectCode(null), '');
    expect(const GemeindeAppChatException('x', code: 'no_account').noAccount, isTrue);
    expect(const GemeindeAppChatException('x').noAccount, isFalse);
    final offer = GemeindeAppConnection.fromAnswer(const {'linked': false, 'code': '1', 'url': 'https://x'});
    expect((offer.linked, offer.code, offer.url), (false, '1', 'https://x'));
    expect(GemeindeAppConnection.fromAnswer(null).linked, isFalse);
  });

  group('NativeFileService.printPdf', () {
    var system = 0;
    setUp(() {
      system = 0;
      NativeFileService.layoutPdf = (_, __) async {
        system++;
        return true;
      };
    });
    tearDown(NativeFileService.debugReset);

    test('church printers replace the system dialog', () async {
      NativeFileService.churchPrinting = _Church(true);
      expect(await NativeFileService.printPdf(Uint8List(1), 'a.pdf'), isTrue);
      expect(system, 0);
    });

    test('"other printer" and users without church printers get the system dialog', () async {
      NativeFileService.churchPrinting = _Church(false);
      await NativeFileService.printPdf(Uint8List(1), 'a.pdf');
      NativeFileService.churchPrinting = null;
      await NativeFileService.printPdf(Uint8List(1), 'a.pdf');
      expect(system, 2);
    });
  });
}
