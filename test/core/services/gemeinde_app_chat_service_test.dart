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
}
