// Benachrichtigungen je Gruppe (M-26): with several groups the switches of
// "Für mich" and "Als Leitung" apply to the chosen group only
// (`notifications.tenant_settings`); the general columns stay the default
// for groups without an own value and for older app versions.
import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/notification_settings_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/services/telegram_service.dart';
import 'package:attendix/data/models/tenant/tenant.dart';
import 'package:attendix/features/profile/presentation/pages/notifications_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../factories/test_factories.dart';
import '../../golden/support/golden_backend.dart';
import '../../golden/support/golden_harness.dart';

class _RecordingTelegram extends TelegramService {
  _RecordingTelegram(super.supabase, this.row);
  final Map<String, dynamic> row;
  final saved = <NotificationConfig>[];

  @override
  Future<NotificationConfig> getNotificationConfig(String userId) async => NotificationConfig.fromJson(row);

  @override
  Future<void> updateNotificationConfig(NotificationConfig config) async => saved.add(config);
}

List<Tenant>? tenantsOverride;

void main() {
  group('NotificationConfig per group', () {
    test('a group without own value follows the general switch', () {
      final c = NotificationConfig(id: 'u', birthdays: false, tenantSettings: const {});
      expect(c.topicFor(NotificationTopic.birthdays, 1), isFalse);
      expect(c.topicFor(NotificationTopic.reminders, 1), isTrue);
      expect(c.topicFor(NotificationTopic.duties, 1), isTrue, reason: 'Dienste: null counts as on');
    });

    test('setTopicFor changes only that group', () {
      final c = NotificationConfig(id: 'u', tenantSettings: const {})
          .setTopicFor(NotificationTopic.messages, 2, false);
      expect(c.messages, isTrue);
      expect(c.topicFor(NotificationTopic.messages, 2), isFalse);
      expect(c.topicFor(NotificationTopic.messages, 3), isTrue);
      expect(c.toJson()['tenant_settings'], {
        '2': {'messages': false},
      });
    });

    test('without the column the general switch changes and nothing new is written', () {
      final c = NotificationConfig.fromJson(const {'id': 'u'});
      expect(c.supportsTenantSettings, isFalse);
      final next = c.setTopicFor(NotificationTopic.messages, 2, false);
      expect(next.messages, isFalse);
      expect(next.toJson().containsKey('tenant_settings'), isFalse);
    });

    test('parses ids stored as strings and skips unknown entries', () {
      final c = NotificationConfig.fromJson(const {
        'id': 'u',
        'tenant_settings': {
          '5': {'reminders': false, 'unknown': false, 'tasks': 'x'},
          'abc': {'reminders': false},
        },
      });
      expect(c.tenantSettings, {
        5: {'reminders': false},
      });
    });

    test('clearTopicFor removes the own value and empty groups', () {
      final c = NotificationConfig(id: 'u', tenantSettings: const {
        1: {'birthdays': false},
      }).clearTopicFor(NotificationTopic.birthdays, 1);
      expect(c.tenantSettings, isEmpty);
      expect(c.topicFor(NotificationTopic.birthdays, 1), isTrue);
    });
  });

  group('RdNotificationsPage per group', () {
    final tenants = [
      TestFactories.createTenant(id: 1, shortName: 'SO', longName: 'Stadtorchester').copyWith(role: Role.admin.value),
      TestFactories.createTenant(id: 2, shortName: 'KC', longName: 'Kammerchor', type: 'choir')
          .copyWith(role: Role.player.value),
    ];

    Future<_RecordingTelegram> pumpPage(WidgetTester tester, Map<String, dynamic> row) async {
      late _RecordingTelegram fake;
      await pumpGolden(
        tester,
        const RdNotificationsPage(),
        look: GoldenLook.beta,
        path: '/ich/benachrichtigungen',
        size: const Size(390, 2400),
        overrides: [
          telegramServiceProvider.overrideWith((ref) => fake = _RecordingTelegram(ref.watch(supabaseClientProvider), row)),
          userTenantsProvider.overrideWith((ref) async => tenantsOverride ?? tenants),
          currentTenantIdProvider.overrideWithValue(1),
          tenantHasDutyTypesProvider.overrideWith((ref) async => false),
          tenantHasDutyTypesByIdProvider.overrideWith((ref, id) async => false),
        ],
      );
      return fake;
    }

    final base = <String, dynamic>{
      'id': goldenUserId,
      'telegram_chat_id': '',
      'enabled': true,
      'enabled_tenants': [1, 2],
    };

    testWidgets('a switch changes only the chosen group', (tester) async {
      final fake = await pumpPage(tester, {...base, 'tenant_settings': <String, dynamic>{}});
      expect(find.text('EINSTELLUNGEN FÜR'), findsOneWidget);
      expect(find.text('Die Schalter unten gelten nur für Stadtorchester.'), findsOneWidget);
      expect(find.text('ALS LEITUNG'), findsOneWidget);

      await tester.tap(find.text('Geburtstage'));
      await settle(tester);
      final saved = fake.saved.single;
      expect(saved.birthdays, isTrue);
      expect(saved.tenantSettings, {
        1: {'birthdays': false},
      });

      // Kammerchor: own switches, no "Als Leitung" (member there).
      await tester.tap(find.byKey(const Key('rd-notif-group-2')));
      await settle(tester);
      expect(find.text('Die Schalter unten gelten nur für Kammerchor.'), findsOneWidget);
      expect(find.text('ALS LEITUNG'), findsNothing);
    });

    testWidgets('a muted group hides its switches', (tester) async {
      await pumpPage(tester, {
        ...base,
        'enabled_tenants': [1],
        'tenant_settings': <String, dynamic>{},
      });
      await tester.tap(find.byKey(const Key('rd-notif-group-2')));
      await settle(tester);
      expect(find.text('Aus Kammerchor bekommst du keine Benachrichtigungen.'), findsOneWidget);
      expect(find.text('FÜR MICH'), findsNothing);
    });

    testWidgets('enabled_tenants null counts as every group; muting one keeps the others', (tester) async {
      final fake = await pumpPage(tester, {...base, 'enabled_tenants': null, 'tenant_settings': <String, dynamic>{}});
      expect(find.text('FÜR MICH'), findsOneWidget);
      await tester.tap(find.text('Benachrichtigungen aus dieser Gruppe'));
      await settle(tester);
      expect(fake.saved.single.enabledTenants, [2]);
    });

    testWidgets('one group: the general switch changes and a leftover group value goes', (tester) async {
      tenantsOverride = [tenants.first];
      addTearDown(() => tenantsOverride = null);
      final fake = await pumpPage(tester, {
        ...base,
        'tenant_settings': {
          '1': {'birthdays': false},
        },
      });
      expect(find.byKey(const Key('rd-notif-group-picker')), findsNothing);
      await tester.tap(find.text('Geburtstage'));
      await settle(tester);
      final saved = fake.saved.single;
      expect(saved.birthdays, isTrue);
      expect(saved.tenantSettings, isEmpty);
    });

    testWidgets('without the column the page keeps the old group list', (tester) async {
      await pumpPage(tester, base);
      expect(find.byKey(const Key('rd-notif-group-picker')), findsNothing);
      expect(find.text('Jede Gruppe lässt sich einzeln stummschalten.'), findsOneWidget);
    });
  });
}
