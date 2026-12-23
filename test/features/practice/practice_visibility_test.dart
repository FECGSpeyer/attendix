import 'dart:io';

import 'package:attendix/data/repositories/practice_repository.dart';
import 'package:attendix/features/practice/data/practice_settings.dart';
import 'package:attendix/features/practice/data/practice_visibility.dart';
import 'package:flutter_test/flutter_test.dart';

OwnPracticeGroup _g(String type, String? name, {String? synonyms, bool leader = false}) => OwnPracticeGroup(
      tenantId: 1,
      tenantType: type,
      groupName: name,
      groupSynonyms: synonyms,
      isLeaderGroup: leader,
    );

void main() {
  group('Üben: Instrument der eigenen Gruppe', () {
    test('finds instruments by name, alias and part number', () {
      expect(catalogInstrumentForGroup('Violine')?.id, 'violin');
      expect(catalogInstrumentForGroup('1. Violinen')?.id, 'violin');
      expect(catalogInstrumentForGroup('Geige 2')?.id, 'violin');
      expect(catalogInstrumentForGroup('Trompete II')?.id, 'trumpet');
      expect(catalogInstrumentForGroup('Gitarre')?.id, 'guitar');
      expect(catalogInstrumentForGroup('Klavier')?.id, 'piano');
    });

    test('uses the synonyms of a renamed group', () {
      expect(catalogInstrumentForGroup('Saiten', synonyms: 'Kontrabass,Bass'), isNotNull);
    });

    test('voices and unknown names are no instrument', () {
      expect(catalogInstrumentForGroup('Sopran'), isNull);
      expect(catalogInstrumentForGroup('Alt'), isNull);
      expect(catalogInstrumentForGroup('Register 1'), isNull);
      expect(catalogInstrumentForGroup(null), isNull);
    });
  });

  group('Üben: sichtbar für die Person', () {
    test('an instrument in any group, also in a choir', () {
      expect(playsAnInstrument([_g('choir', 'Sopran'), _g('orchestra', '1. Violinen')]), isTrue);
      expect(playsAnInstrument([_g('choir', 'Klavier')]), isTrue);
      expect(playsAnInstrument([_g('general', 'Gitarre')]), isTrue);
    });

    test('members of an orchestra count even with own group names', () {
      expect(playsAnInstrument([_g('orchestra', 'Register 1')]), isTrue);
      expect(playsAnInstrument([_g('orchestra', null)]), isTrue);
    });

    test('singers and general groups without an instrument do not', () {
      expect(playsAnInstrument([_g('choir', 'Sopran'), _g('general', 'Team')]), isFalse);
      expect(playsAnInstrument(const []), isFalse);
      // Leaders of a choir are no instrumentalists.
      expect(playsAnInstrument([_g('choir', 'Dirigent', leader: true)]), isFalse);
    });

    test('the setting overrides the automatic choice', () {
      expect(practiceToolsVisible(PracticeToolsMode.auto, plays: true), isTrue);
      expect(practiceToolsVisible(PracticeToolsMode.auto, plays: false), isFalse);
      expect(practiceToolsVisible(PracticeToolsMode.show, plays: false), isTrue);
      expect(practiceToolsVisible(PracticeToolsMode.hide, plays: true), isFalse);
    });
  });

  group('Multi-Tenant Security: PracticeRepository', () {
    final source = File('lib/data/repositories/practice_repository.dart').readAsStringSync();

    test('only the own memberships, persons and groups are read', () {
      expect(source, contains(".from('tenantUsers')"));
      expect(source, contains(".eq('userId', userId)"));
      final player = source.substring(source.indexOf(".from('player')"));
      expect(player.substring(0, 200), contains(".eq('tenantId', tenantId)"));
      expect(player.substring(0, 200), contains(".eq('appId', userId)"));
      final groups = source.substring(source.indexOf(".from('instruments')"));
      expect(groups.substring(0, 200), contains(".eq('tenantId', tenantId)"));
    });

    test('it never writes', () {
      for (final verb in ['.insert(', '.update(', '.upsert(', '.delete(']) {
        expect(source, isNot(contains(verb)), reason: verb);
      }
    });
  });
}
