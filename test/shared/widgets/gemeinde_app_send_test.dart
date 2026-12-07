import 'dart:typed_data';

import 'package:attendix/core/services/gemeinde_app_chat_service.dart';
import 'package:attendix/shared/widgets/gemeinde_app_send.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Records what the send sheet asks the service to send.
class _FakeService extends GemeindeAppChatService {
  _FakeService() : super(SupabaseClient('https://example.invalid', 'anon'));

  final calls = <String>[];

  @override
  Future<void> sendCard(int tenantId, String chatId, int attendanceId, {String? text}) async =>
      calls.add('card $tenantId $chatId $attendanceId ${text ?? ''}');

  @override
  Future<void> sendText(int tenantId, String chatId, String text) async => calls.add('text $chatId $text');

  @override
  Future<void> sendUrl(
    int tenantId,
    String chatId,
    String url, {
    required String name,
    String? contentType,
    String? text,
  }) async => calls.add('url $chatId $url $name ${contentType ?? ''} ${text ?? ''}');

  @override
  Future<void> sendBytes(
    int tenantId,
    String chatId,
    Uint8List bytes, {
    required String name,
    required String extension,
    required String contentType,
    String? text,
  }) async => calls.add('bytes $chatId ${bytes.length} $name$extension $contentType ${text ?? ''}');
}

void main() {
  test('the message goes above the link of a text option', () {
    expect(gemeindeAppTextMessage('  Bitte anhören ', '🎼 Werk\nhttps://x'), 'Bitte anhören\n🎼 Werk\nhttps://x');
    expect(gemeindeAppTextMessage('', 'https://x'), 'https://x');
  });

  test('a plan file is a PDF or a PNG', () {
    final pdf = GemeindeAppFile.plan(Uint8List(3), 'Gottesdienst', asImage: false);
    expect([pdf.extension, pdf.contentType], ['.pdf', 'application/pdf']);
    final png = GemeindeAppFile.plan(Uint8List(3), 'Gottesdienst', asImage: true);
    expect([png.extension, png.contentType], ['.png', 'image/png']);
  });

  group('sendGemeindeAppOption', () {
    test('card, text, url and file reach the right call', () async {
      final service = _FakeService();
      await sendGemeindeAppOption(
        service,
        7,
        'a',
        const GemeindeAppCardOption('card', 'Karte', attendanceId: 42),
        'Hallo',
      );
      await sendGemeindeAppOption(
        service,
        7,
        'a',
        const GemeindeAppTextOption('link', 'Link', text: 'https://x'),
        'Neu',
      );
      await sendGemeindeAppOption(
        service,
        7,
        'v',
        GemeindeAppUrlOption(
          'file',
          'Datei',
          url: () async => 'https://f',
          name: 'noten.pdf',
          contentType: 'application/pdf',
        ),
        '',
      );
      await sendGemeindeAppOption(
        service,
        7,
        'v',
        GemeindeAppFileOption(
          'pdf',
          'PDF',
          build: () async => GemeindeAppFile.plan(Uint8List(5), 'Plan', asImage: false),
        ),
        '',
      );
      expect(service.calls, [
        'card 7 a 42 Hallo',
        'text a Neu\nhttps://x',
        'url v https://f noten.pdf application/pdf ',
        'bytes v 5 Plan.pdf application/pdf ',
      ]);
    });

    test('a file that cannot be built is reported as failed', () async {
      expect(
        () => sendGemeindeAppOption(
          _FakeService(),
          7,
          'a',
          GemeindeAppFileOption('pdf', 'PDF', build: () async => null),
          '',
        ),
        throwsA(isA<GemeindeAppChatException>()),
      );
    });
  });
}
