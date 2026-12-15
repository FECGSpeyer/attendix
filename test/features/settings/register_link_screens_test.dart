// Screens that show the registration link: Verwaltung › Registrierung and
// "Mitglieder einladen" take it from currentTenantRegisterIdProvider (the
// database hands it only to admins and Verantwortliche), not from the
// group row, which no longer carries it.
import 'dart:async';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/duty_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/features/people/presentation/widgets/members/invite_sheet.dart';
import 'package:attendix/features/settings/presentation/pages/general_settings_page.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../factories/test_factories.dart';
import '../../mocks/supabase_mocks.dart';

const _link = '11111111-1111-4111-8111-111111111111';

final _auth = () {
  final auth = MockGoTrueClient();
  when(() => auth.currentUser).thenReturn(null);
  when(() => auth.onAuthStateChange).thenAnswer((_) => const Stream.empty());
  return auth;
}();

class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(super.ref) {
    // An old cached row may still carry a link: it is not used any more.
    state = TestFactories.createTenant(id: 7, shortName: 'SC', longName: 'Stephanus Chor')
        .copyWith(registerId: '99999999-9999-4999-8999-999999999999');
  }
}

/// The group the test is in; switching it reloads the link like a group
/// switch in the app (a dependency of currentTenantRegisterIdProvider).
final _group = StateProvider<int>((ref) => 1);

Widget _app(Widget home, Future<String?> Function() registerId,
        {Role role = Role.admin, Future<String?> Function(int group)? registerIdOf}) =>
    ProviderScope(
      overrides: [
        supabaseAuthProvider.overrideWithValue(_auth),
        currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref)),
        currentTenantRegisterIdProvider.overrideWith((ref) {
          final group = ref.watch(_group);
          return registerIdOf != null ? registerIdOf(group) : registerId();
        }),
        groupsProvider.overrideWith((ref) async => [TestFactories.createGroup(id: 1, name: 'Sopran')]),
        attendanceTypesProvider.overrideWith((ref) async => const []),
        hasDutyTypesProvider.overrideWithValue(false),
        effectiveRoleProvider.overrideWithValue(Role.admin),
        currentRoleProvider.overrideWithValue(role),
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
        home: home,
      ),
    );

Widget _inviteButton() => Scaffold(
      body: Builder(
        builder: (context) => TextButton(onPressed: () => showRdInviteSheet(context), child: const Text('öffnen')),
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Multi-Tenant Security: screens with the registration link', () {
    testWidgets('Verwaltung › Registrierung: on with the link from the database', (tester) async {
      tester.view.physicalSize = const Size(390, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
          _app(const RdGeneralSettingsPage(section: RdTenantSettings.registration), () async => _link));
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);
      final toggle = tester.widget<Switch>(find.byType(Switch).first);
      expect(toggle.value, isTrue);
      expect(toggle.onChanged, isNotNull);
      expect(find.text('Anmelde-Link kopieren'), findsOneWidget);
    });

    testWidgets('Verwaltung › Registrierung: off without a link, the switch waits while loading', (tester) async {
      tester.view.physicalSize = const Size(390, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
          _app(const RdGeneralSettingsPage(section: RdTenantSettings.registration), () async => null));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
      expect(find.text('Anmelde-Link kopieren'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      final never = Future<String?>.delayed(const Duration(days: 1));
      await tester.pumpWidget(
          _app(const RdGeneralSettingsPage(section: RdTenantSettings.registration), () => never));
      await tester.pump(const Duration(milliseconds: 200));
      final waiting = tester.widget<Switch>(find.byType(Switch).first);
      expect(waiting.onChanged, isNull);
      expect(find.text('Anmelde-Link kopieren'), findsNothing);
      // Leave no timer behind.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(days: 1));
    });

    testWidgets('Verwaltung › Registrierung: other roles cannot switch it', (tester) async {
      tester.view.physicalSize = const Size(390, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(
          const RdGeneralSettingsPage(section: RdTenantSettings.registration), () async => null,
          role: Role.helper));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.widget<Switch>(find.byType(Switch).first).onChanged, isNull);
    });

    testWidgets('Verwaltung › Registrierung: a failed load says so and loads again', (tester) async {
      tester.view.physicalSize = const Size(390, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var calls = 0;
      await tester.pumpWidget(_app(const RdGeneralSettingsPage(section: RdTenantSettings.registration), () async {
        calls++;
        if (calls == 1) throw Exception('offline');
        return _link;
      }));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Fehler beim Laden'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch).first).onChanged, isNull);

      await tester.tap(find.text('Erneut versuchen'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(calls, 2);
      expect(find.text('Anmelde-Link kopieren'), findsOneWidget);
      expect(find.textContaining('Fehler beim Laden'), findsNothing);
    });

    testWidgets('Mitglieder einladen shows the link from the database', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(_inviteButton(), () async => _link));
      await tester.tap(find.text('öffnen'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('attendix.de/register/$_link'), findsOneWidget);
      expect(find.textContaining('99999999'), findsNothing);
    });

    testWidgets('Mitglieder einladen after a group switch shows no link of the previous group', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final second = Completer<String?>();
      await tester.pumpWidget(_app(_inviteButton(), () async => null,
          registerIdOf: (group) => group == 1 ? Future.value(_link) : second.future));
      await tester.tap(find.text('öffnen'));
      await tester.pumpAndSettle();
      expect(find.text('attendix.de/register/$_link'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);

      final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
      container.read(_group.notifier).state = 2;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Loading the new group's link: neither the old link nor its QR code.
      expect(find.textContaining(_link), findsNothing);
      expect(find.byType(QrImageView), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      second.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('Die Anmeldung per Link ist für diese Gruppe aus.'), findsOneWidget);
      expect(find.byType(QrImageView), findsNothing);
    });

    testWidgets('Mitglieder einladen: a failed load after a group switch shows the error, not the old link',
        (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(_inviteButton(), () async => null,
          registerIdOf: (group) async => group == 1 ? _link : throw Exception('offline')));
      await tester.tap(find.text('öffnen'));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsOneWidget);

      final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
      container.read(_group.notifier).state = 2;
      await tester.pumpAndSettle();
      expect(find.textContaining(_link), findsNothing);
      expect(find.byType(QrImageView), findsNothing);
      expect(find.textContaining('Fehler beim Laden'), findsOneWidget);
    });

    testWidgets('Verwaltung › Registrierung after a group switch: the switch waits for the new link', (tester) async {
      tester.view.physicalSize = const Size(390, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final second = Completer<String?>();
      await tester.pumpWidget(_app(const RdGeneralSettingsPage(section: RdTenantSettings.registration), () async => null,
          registerIdOf: (group) => group == 1 ? Future.value(_link) : second.future));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Anmelde-Link kopieren'), findsOneWidget);

      final container = ProviderScope.containerOf(tester.element(find.byType(Switch).first));
      container.read(_group.notifier).state = 2;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Anmelde-Link kopieren'), findsNothing);
      expect(tester.widget<Switch>(find.byType(Switch).first).onChanged, isNull);

      second.complete(null);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
      expect(tester.widget<Switch>(find.byType(Switch).first).onChanged, isNotNull);
    });

    testWidgets('Mitglieder einladen without a link: registration is off', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(_inviteButton(), () async => null));
      await tester.tap(find.text('öffnen'));
      await tester.pumpAndSettle();

      expect(find.text('Die Anmeldung per Link ist für diese Gruppe aus.'), findsOneWidget);
      expect(find.textContaining('attendix.de/register/'), findsNothing);
    });
  });
}
