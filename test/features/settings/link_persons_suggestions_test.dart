import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/features/settings/data/link_persons_logic.dart';
import 'package:flutter_test/flutter_test.dart';

Person _p(
  int id,
  int tenantId,
  String first,
  String last, {
  String? birthday,
  String? appId,
  String? email,
  String? globalId,
}) =>
    Person(
      id: id,
      tenantId: tenantId,
      firstName: first,
      lastName: last,
      birthday: birthday,
      appId: appId,
      email: email,
      globalPersonId: globalId,
    );

List<List<int>> _ids(List<PersonLinkGroup> groups) => [
      for (final g in groups) [g.representative.id!, for (final m in g.matches) m.match.candidate.id!],
    ];

void main() {
  group('link persons suggestions', () {
    test('same name in three groups is one suggestion with one person per group', () {
      final groups = buildPersonLinkGroups([
        _p(1, 10, 'Anna', 'Müller'),
        _p(2, 11, 'Anna', 'Mueller'),
        _p(3, 12, 'anna', 'müller'),
      ], {});
      expect(_ids(groups), [
        [1, 2, 3],
      ]);
    });

    test('people with an account are suggested too', () {
      final groups = buildPersonLinkGroups([
        _p(1, 10, 'Ben', 'Adler', appId: 'u1'),
        _p(2, 11, 'Ben', 'Adler'),
      ], {});
      expect(_ids(groups), [
        [1, 2],
      ]);
    });

    test('same account is suggested even with different names', () {
      final groups = buildPersonLinkGroups([
        _p(1, 10, 'Benjamin', 'Adler', appId: 'u1'),
        _p(2, 11, 'Benni', 'Adler-Schmidt', appId: 'u1'),
      ], {});
      expect(_ids(groups), [
        [1, 2],
      ]);
    });

    test('same name with a different birthday is still suggested, ranked lower', () {
      final groups = buildPersonLinkGroups([
        _p(1, 10, 'Carl', 'Mertens', birthday: '1990-05-01'),
        _p(2, 11, 'Carl', 'Mertens', birthday: '2004-02-11'),
      ], {});
      expect(_ids(groups), [
        [1, 2],
      ]);
      expect(groups.single.matches.single.match.score, lessThan(0.9));
    });

    test('an existing link grows into groups it does not cover yet', () {
      final groups = buildPersonLinkGroups([
        _p(1, 10, 'Dora', 'Kühn', globalId: 'g1'),
        _p(2, 11, 'Dora', 'Kühn', globalId: 'g1'),
        _p(3, 12, 'Dora', 'Kuehn'),
        _p(4, 11, 'Dora', 'Kühn'),
      ], {});
      expect(_ids(groups), [
        [1, 3],
      ]);
    });

    test('fully linked people and two different links are left alone', () {
      final groups = buildPersonLinkGroups([
        _p(1, 10, 'Eva', 'Roth', globalId: 'g1'),
        _p(2, 11, 'Eva', 'Roth', globalId: 'g1'),
        _p(3, 12, 'Eva', 'Roth', globalId: 'g2'),
      ], {});
      expect(groups, isEmpty);
    });

    test('different people and people in the same group are not suggested', () {
      final groups = buildPersonLinkGroups([
        _p(1, 10, 'Frank', 'Ott'),
        _p(2, 10, 'Frank', 'Ott'),
        _p(3, 11, 'Greta', 'Ott'),
      ], {});
      expect(groups, isEmpty);
    });

    test('ignored pairs stay hidden', () {
      final groups = buildPersonLinkGroups([
        _p(1, 10, 'Hans', 'Berg'),
        _p(2, 11, 'Hans', 'Berg'),
      ], {linkGroupKey(1, 2)});
      expect(groups, isEmpty);
    });
  });
}
