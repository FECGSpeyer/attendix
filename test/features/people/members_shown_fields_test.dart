import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/data/models/tenant/tenant.dart';
import 'package:attendix/features/people/data/members_shown_fields.dart';
import 'package:attendix/features/people/data/providers/members_view_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../factories/test_factories.dart';

const _fields = [
  ExtraField(id: 'helfer', name: 'Helfer', type: 'boolean'),
  ExtraField(id: 'chor', name: 'Chor', type: 'select', options: ['Nord', 'Süd']),
  ExtraField(id: 'jahre', name: 'Jahre', type: 'number'),
  ExtraField(id: 'gemeinde', name: 'Gemeinde', type: 'bfecg_church', displayMode: 'underneath'),
  ExtraField(id: 'notiz', name: 'Notiz', type: 'text', displayMode: 'underneath'),
  ExtraField(id: 'start', name: 'Start', type: 'date'),
];

void main() {
  group('rdMembersShowableField', () {
    test('like the old eye menu: no date fields', () {
      expect(_fields.where(rdMembersShowableField).map((f) => f.id), ['helfer', 'chor', 'jahre', 'gemeinde', 'notiz']);
    });
  });

  group('rdMemberFieldTexts', () {
    final person = TestFactories.createPerson(id: 1, tenantId: 7).copyWith(additionalFields: {
      'helfer': true,
      'chor': 'Nord',
      'jahre': 3,
      'gemeinde': 'c1',
      'notiz': 'Fährt mit',
      'start': '2026-01-01',
    });
    final all = {for (final f in _fields) f.id};

    test('nothing chosen: nothing shown', () {
      expect(rdMemberFieldTexts(person, _fields, const {}), isEmpty);
    });

    test('chips and lines in the order of the fields', () {
      expect(rdMemberFieldTexts(person, _fields, all, churchNames: const {'c1': 'Speyer'}), const [
        RdMemberFieldText('Helfer', underneath: false),
        RdMemberFieldText('Nord', underneath: false),
        RdMemberFieldText('Jahre 3', underneath: false),
        RdMemberFieldText('Gemeinde: Speyer', underneath: true),
        RdMemberFieldText('Notiz: Fährt mit', underneath: true),
      ]);
    });

    test('only the chosen fields', () {
      expect(rdMemberFieldTexts(person, _fields, const {'chor'}), const [RdMemberFieldText('Nord', underneath: false)]);
    });

    test('empty values, no and zero are left out (old list)', () {
      final empty = person.copyWith(additionalFields: {'helfer': false, 'chor': '', 'jahre': 0, 'notiz': '  '});
      expect(rdMemberFieldTexts(empty, _fields, all), isEmpty);
      final none = person.copyWith(additionalFields: null);
      expect(rdMemberFieldTexts(none, _fields, all), isEmpty);
    });

    test('an unknown church shows its id', () {
      expect(rdMemberFieldTexts(person, _fields, const {'gemeinde'}),
          const [RdMemberFieldText('Gemeinde: c1', underneath: true)]);
    });
  });

  group('rdMembersShowOptions', () {
    test('like the old eye menu: choir, teacher and VoS details only there', () {
      expect(rdMembersShowOptions(choir: false, teachers: false, vos: false), [
        RdMembersShowOption.birthday,
        RdMembersShowOption.otherDuties,
        RdMembersShowOption.notes,
        RdMembersShowOption.photo,
        RdMembersShowOption.critical,
      ]);
      final all = rdMembersShowOptions(choir: true, teachers: true, vos: true);
      expect(all.toSet(), RdMembersShowOption.values.toSet());
    });

    test('chosen options among the stored ids, apart from extra fields', () {
      final options = rdMembersShowOptions(choir: false, teachers: false, vos: false);
      expect(
        rdMembersShownOptions({'@notes', 'notes', '@teacher', 'chor'}, options),
        {RdMembersShowOption.notes},
      );
    });
  });

  group('rdMembersShownFieldsProvider', () {
    ProviderContainer container(int tenantId) {
      final c = ProviderContainer(overrides: [
        currentTenantIdProvider.overrideWithValue(tenantId),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    test('toggles and remembers per group on this device', () async {
      SharedPreferences.setMockInitialValues({});
      final c = container(7);
      expect(c.read(rdMembersShownFieldsProvider), isEmpty);
      await c.read(rdMembersShownFieldsProvider.notifier).toggle('chor');
      await c.read(rdMembersShownFieldsProvider.notifier).toggle('jahre');
      expect(c.read(rdMembersShownFieldsProvider), {'chor', 'jahre'});
      await c.read(rdMembersShownFieldsProvider.notifier).toggle('jahre');
      expect(c.read(rdMembersShownFieldsProvider), {'chor'});

      // Same group later: still shown.
      final again = container(7);
      again.read(rdMembersShownFieldsProvider);
      await Future<void>.delayed(Duration.zero);
      expect(again.read(rdMembersShownFieldsProvider), {'chor'});

      // Another group: its own choice.
      final other = container(8);
      other.read(rdMembersShownFieldsProvider);
      await Future<void>.delayed(Duration.zero);
      expect(other.read(rdMembersShownFieldsProvider), isEmpty);
    });

    test('clear hides everything and forgets the choice', () async {
      SharedPreferences.setMockInitialValues({'rdMembersShownFields_7': ['chor']});
      final c = container(7);
      c.read(rdMembersShownFieldsProvider);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(rdMembersShownFieldsProvider), {'chor'});
      await c.read(rdMembersShownFieldsProvider.notifier).clear();
      expect(c.read(rdMembersShownFieldsProvider), isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('rdMembersShownFields_7'), isNull);
    });
  });
}
