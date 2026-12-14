import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/services/gemeinde_app_chat_service.dart';
import 'package:attendix/data/models/organisation/organisation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const linked = Organisation(id: 1, name: 'FECG Speyer', fecgLinkEnabled: true);
  const unlinked = Organisation(id: 2, name: 'Andere');

  group('canSendToGemeindeApp', () {
    test('group leaders of a linked organisation may send', () {
      for (final role in [Role.admin, Role.helper, Role.responsible, Role.voiceLeader, Role.voiceLeaderHelper]) {
        expect(canSendToGemeindeApp(linked, role), isTrue, reason: '$role');
      }
    });

    test('players, viewers and parents may not', () {
      for (final role in [Role.player, Role.viewer, Role.parent, Role.applicant, Role.none]) {
        expect(canSendToGemeindeApp(linked, role), isFalse, reason: '$role');
      }
    });

    test('an unlinked or missing organisation hides the entry', () {
      expect(canSendToGemeindeApp(unlinked, Role.admin), isFalse);
      expect(canSendToGemeindeApp(null, Role.admin), isFalse);
    });
  });

  group('preselectGemeindeAppChat', () {
    const chats = [GemeindeAppChat(id: 'a', title: 'Alle'), GemeindeAppChat(id: 'v', title: 'Verantwortliche')];

    test('the last used chat when it is still offered', () {
      expect(preselectGemeindeAppChat(chats, 'v'), 'v');
    });

    test('otherwise the first chat', () {
      expect(preselectGemeindeAppChat(chats, 'weg'), 'a');
      expect(preselectGemeindeAppChat(chats, null), 'a');
    });

    test('no chat: nothing', () {
      expect(preselectGemeindeAppChat(const [], 'a'), isNull);
    });
  });

  group('formatGemeindeAppCode', () {
    test('six digits in two blocks', () {
      expect(formatGemeindeAppCode('482917'), '482 917');
      expect(formatGemeindeAppCode('482 917'), '482 917');
    });

    test('anything else unchanged (digits only)', () {
      expect(formatGemeindeAppCode('12345'), '12345');
      expect(formatGemeindeAppCode(null), '');
    });
  });

  group('GemeindeAppConnect.fromJson', () {
    test('reads code, link and expiry', () {
      final c = GemeindeAppConnect.fromJson({
        'linked': false,
        'code': '482917',
        'url': 'https://app.example/my-profile?attendix=t',
        'expiresAt': '2026-12-07T10:10:00Z',
      });
      expect(c.linked, isFalse);
      expect(c.code, '482917');
      expect(c.url, 'https://app.example/my-profile?attendix=t');
      expect(c.expiredAt(DateTime.utc(2026, 12, 7, 10, 5)), isFalse);
      expect(c.expiredAt(DateTime.utc(2026, 12, 7, 10, 11)), isTrue);
    });

    test('linked with name; tolerates a missing body', () {
      final c = GemeindeAppConnect.fromJson({'linked': true, 'name': 'Max Muster'});
      expect(c.linked, isTrue);
      expect(c.name, 'Max Muster');
      expect(c.expiredAt(DateTime.now()), isFalse);
      expect(GemeindeAppConnect.fromJson(null).linked, isFalse);
    });
  });

  test('no_account marks the exception', () {
    expect(const GemeindeAppChatException(null, code: 'no_account').noAccount, isTrue);
    expect(const GemeindeAppChatException('x', code: 'failed').noAccount, isFalse);
  });
}
