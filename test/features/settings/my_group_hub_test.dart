import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/account_switch_providers.dart';
import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/dashboard_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/message_providers.dart';
import 'package:attendix/core/providers/organisation_providers.dart';
import 'package:attendix/core/providers/player_absence_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/role_permission_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/shift_providers.dart';
import 'package:attendix/core/providers/signout_providers.dart';
import 'package:attendix/core/providers/team_org_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/router/app_routes.dart';
import 'package:attendix/core/services/account_switch/saved_account.dart';
import 'package:attendix/core/services/app_update_service.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/organisation/organisation.dart';
import 'package:attendix/data/models/tenant/tenant.dart';
import 'package:attendix/data/repositories/profile_repository.dart' show OwnProfile;
import 'package:attendix/core/providers/profile_providers.dart' show ownProfileProvider;
import 'package:attendix/features/profile/presentation/pages/me_page.dart';
import 'package:attendix/features/settings/data/left_players_actions.dart';
import 'package:attendix/features/settings/data/manage_logic.dart';
import 'package:attendix/features/settings/presentation/pages/manage_page.dart';
import 'package:attendix/features/settings/presentation/widgets/manage/manage_entries.dart';
import 'package:attendix/features/today/data/providers/today_providers.dart';
import 'package:attendix/shared/widgets/components/components.dart' show RdListRow;
import 'package:attendix/features/today/presentation/pages/today_page.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../factories/test_factories.dart';
import '../../mocks/supabase_mocks.dart';

final _auth = () {
  final auth = MockGoTrueClient();
  when(() => auth.currentUser).thenReturn(null);
  when(() => auth.onAuthStateChange).thenAnswer((_) => const Stream.empty());
  return auth;
}();

class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(super.ref, Tenant tenant) {
    state = tenant;
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Widget _app({
  required Widget page,
  required String path,
  required List<Override> overrides,
}) {
  final router = GoRouter(
    initialLocation: path,
    routes: [
      GoRoute(path: path, builder: (_, __) => page),
      GoRoute(path: '/:rest(.*)', builder: (_, state) => Scaffold(body: Text('route:${state.uri}'))),
    ],
  );
  return ProviderScope(
    overrides: [
      supabaseAuthProvider.overrideWithValue(_auth),
      initialRedesignSettingsProvider.overrideWithValue(const RedesignSettings()),
      savedAccountsProvider.overrideWith((ref) => Stream.value(const <SavedAccount>[])),
      appUpdateAvailableProvider.overrideWith((ref) => false),
      isSuperDeveloperProvider.overrideWithValue(false),
      currentOrganisationProvider.overrideWith((ref) async => null),
      userNotificationsRealtimeProvider.overrideWith((ref) => const Stream<void>.empty()),
      unreadNotificationCountProvider.overrideWith((ref) async => 0),
      myTasksProvider.overrideWith((ref) async => const []),
      ...overrides,
    ],
    child: MaterialApp.router(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
      routerConfig: router,
    ),
  );
}

List<Override> _baseOverrides({
  required Role role,
  required String tenantType,
  bool showTeam = false,
  List<Tenant> otherTenants = const [],
}) {
  final tenant = TestFactories.createTenant(
    id: 7,
    shortName: 'SO',
    longName: 'Stadtorchester',
    type: tenantType,
  );
  return [
    currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref, tenant)),
    userTenantsProvider.overrideWith((ref) async => [tenant, ...otherTenants]),
    effectiveRoleProvider.overrideWithValue(role),
    isApplicantProvider.overrideWithValue(false),
    currentSelfServicePlayerProvider.overrideWith(
      (ref) async => TestFactories.createPerson(id: 1, firstName: 'Anna', lastName: 'Berg', tenantId: 7),
    ),
    canSelfReportAbsenceProvider.overrideWithValue(true),
    canSelfPauseProvider.overrideWithValue(false),
    canAccessFilesProvider.overrideWithValue(false),
    rdManageAccessProvider.overrideWithValue(
      RdManageAccess(
        isAdmin: role.isAdmin || role.isResponsible,
        isSuperAdmin: role.isAdmin,
        isGeneral: tenantType == 'general',
        isOrchestra: tenantType == 'orchestra',
        showTeam: showTeam,
      ),
    ),
    playersProvider.overrideWith((ref) async => TestFactories.createPersonList(10, tenantId: 7)),
    groupsProvider.overrideWith((ref) async => [
      TestFactories.createGroup(id: 1, tenantId: 7, name: 'Violine', index: 0),
      TestFactories.createGroup(id: 2, tenantId: 7, name: 'Flöte', index: 1),
    ]),
    attendanceTypesProvider.overrideWith((ref) async => [
      TestFactories.createAttendanceType(id: '1', name: 'Probe'),
      TestFactories.createAttendanceType(id: '2', name: 'Konzert'),
    ]),
    leftPlayersProvider.overrideWith((ref) async => const []),
    shiftsProvider.overrideWith((ref) async => const []),
    realtimeAttendanceListProvider.overrideWith((ref) async => const []),
    realtimePlayersProvider.overrideWith((ref) => Stream.value(const [])),
    realtimePendingPlayersProvider.overrideWith((ref) => Stream.value(const [])),
    rdSignoutDataProvider.overrideWith((ref) async => const SignoutData()),
    signoutDataProvider.overrideWith((ref) async => const SignoutData()),
  ];
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  setUpAll(() async {
    await initializeDateFormatting('de_DE');
    await initializeDateFormatting('de');
  });

  group('Mein Orchester / Mein Chor / Meine Gruppe hub', () {
    for (final entry in <(String, String)>[
      ('orchestra', 'Mein Orchester'),
      ('choir', 'Mein Chor'),
      ('general', 'Meine Gruppe'),
    ]) {
      testWidgets('RdManagePage uses dynamic title "${entry.$2}" for ${entry.$1}', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _app(
            page: const RdManagePage(),
            path: '/ich/verwaltung',
            overrides: _baseOverrides(role: Role.admin, tenantType: entry.$1),
          ),
        );
        await _settle(tester);

        expect(find.text(entry.$2), findsOneWidget);
        expect(find.text('Terminarten'), findsOneWidget);
        expect(find.text('Auswertung'), findsOneWidget);
        expect(find.text('Mitteilungen'), findsOneWidget);
        // Data area is folded into quick-hub tiles on phone, no duplicate section.
        expect(find.text('AUSWERTUNG UND MITTEILUNGEN'), findsNothing);
      });
    }

    testWidgets('RdTodayPage shows 1-tap button on phone for admin, hides for player and desktop', (tester) async {
      // 1. Phone + Admin -> visible.
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdTodayPage(),
          path: '/heute',
          overrides: _baseOverrides(role: Role.admin, tenantType: 'orchestra'),
        ),
      );
      await _settle(tester);
      expect(find.byKey(const Key('rd-today-my-group')), findsOneWidget);

      // 2. Desktop + Admin -> hidden (sidebar already has the entry).
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpWidget(
        _app(
          page: const RdTodayPage(),
          path: '/heute',
          overrides: _baseOverrides(role: Role.admin, tenantType: 'orchestra'),
        ),
      );
      await _settle(tester);
      expect(find.byKey(const Key('rd-today-my-group')), findsNothing);

      // 3. Phone + Player -> hidden.
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        _app(
          page: const RdTodayPage(),
          path: '/heute',
          overrides: _baseOverrides(role: Role.player, tenantType: 'orchestra'),
        ),
      );
      await _settle(tester);
      expect(find.byKey(const Key('rd-today-my-group')), findsNothing);
    });

    testWidgets('RdMePage separates MEIN ORCHESTER from FÜR MICH by role', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Admin: sees MEIN ORCHESTER with hub row; Meine Gruppen stays under FÜR MICH.
      await tester.pumpWidget(
        _app(
          page: const RdMePage(),
          path: '/ich',
          overrides: _baseOverrides(role: Role.admin, tenantType: 'orchestra', showTeam: true),
        ),
      );
      await _settle(tester);
      expect(find.text('MEIN ORCHESTER'), findsOneWidget);
      expect(find.text('Mein Orchester'), findsOneWidget);
      expect(find.text('Team'), findsOneWidget);
      final forMeTop = tester.getTopLeft(find.text('FÜR MICH')).dy;
      final myGroupsTop = tester.getTopLeft(find.text('Meine Gruppen')).dy;
      expect(myGroupsTop, greaterThan(forMeTop));

      // Voice leader: sees MEIN ORCHESTER with Meine Stimme, no admin hub row.
      await tester.pumpWidget(
        _app(
          page: const RdMePage(),
          path: '/ich',
          overrides: _baseOverrides(role: Role.voiceLeader, tenantType: 'orchestra'),
        ),
      );
      await _settle(tester);
      expect(find.text('MEIN ORCHESTER'), findsOneWidget);
      expect(find.text('Meine Stimme'), findsOneWidget);
      expect(find.text('Mein Orchester'), findsNothing);

      // Normal player: no MEIN ORCHESTER section at all.
      await tester.pumpWidget(
        _app(
          page: const RdMePage(),
          path: '/ich',
          overrides: _baseOverrides(role: Role.player, tenantType: 'orchestra'),
        ),
      );
      await _settle(tester);
      expect(find.text('MEIN ORCHESTER'), findsNothing);
      expect(find.text('FÜR MICH'), findsOneWidget);
    });

    testWidgets('RdMePage folds the own rate of the other groups by default', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final other = TestFactories.createTenant(id: 8, shortName: 'JO', longName: 'Jugendorchester', type: 'orchestra')
          .copyWith(role: Role.player.value);
      final empty = TestFactories.createTenant(id: 9, shortName: 'GC', longName: 'Gemeindechor', type: 'choir')
          .copyWith(role: Role.helper.value);
      var loads = 0;
      await tester.pumpWidget(
        _app(
          page: const RdMePage(),
          path: '/ich',
          overrides: [
            ..._baseOverrides(role: Role.player, tenantType: 'orchestra', otherTenants: [other, empty]),
            ownProfileProvider.overrideWith(
              (ref) async => OwnProfile(person: TestFactories.createPerson(id: 1, tenantId: 7)),
            ),
            rdOwnSeasonRateProvider.overrideWith((ref) async => 87),
            rdOwnOtherGroupRatesProvider.overrideWith((ref) async {
              loads++;
              return [
                OwnGroupRate(tenant: other, attended: 9, counted: 14),
                OwnGroupRate(tenant: empty, attended: 0, counted: 0),
              ];
            }),
          ],
        ),
      );
      await _settle(tester);
      expect(find.text('87 %'), findsOneWidget);
      expect(find.text('Andere Gruppen anzeigen'), findsOneWidget);
      expect(find.text('Jugendorchester'), findsNothing);
      expect(loads, 0);

      await tester.tap(find.byKey(const Key('me-other-groups-toggle')));
      await _settle(tester);
      expect(find.text('Andere Gruppen ausblenden'), findsOneWidget);
      expect(find.text('Jugendorchester'), findsOneWidget);
      expect(find.text('64 %'), findsOneWidget);
      expect(find.text('9 von 14 Terminen'), findsOneWidget);
      expect(find.text('Gemeindechor'), findsOneWidget);
      expect(find.text('Noch keine Termine, die zählen'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('me-other-groups-toggle')));
      await _settle(tester);
      expect(find.text('Jugendorchester'), findsNothing);
    });

    testWidgets('RdMePage offers the other groups also without an own rate here, not for Leitung groups', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final member = TestFactories.createTenant(id: 8, shortName: 'JO', longName: 'Jugendorchester').copyWith(
        role: Role.player.value,
      );
      final lead = TestFactories.createTenant(id: 9, shortName: 'GC', longName: 'Gemeindechor').copyWith(
        role: Role.admin.value,
      );
      Future<void> pump(List<Tenant> others) async {
        // Fresh ProviderScope per case (an updated override keeps the old value).
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _app(
            page: const RdMePage(),
            path: '/ich',
            overrides: [
              ..._baseOverrides(role: Role.admin, tenantType: 'orchestra', otherTenants: others),
              rdOwnOtherGroupRatesProvider.overrideWith((ref) async => const []),
            ],
          ),
        );
        await _settle(tester);
      }

      // Admin here (no own rate), member in another group: toggle shows.
      await pump([member, lead]);
      expect(find.text('Deine Anwesenheit in anderen Gruppen'), findsOneWidget);
      // Only Leitung groups elsewhere: nothing new.
      await pump([lead]);
      expect(find.text('Deine Anwesenheit in anderen Gruppen'), findsNothing);
      expect(find.text('Andere Gruppen anzeigen'), findsNothing);
    });

    testWidgets('RdMePage says when the other groups failed to load', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final member = TestFactories.createTenant(id: 8, shortName: 'JO', longName: 'Jugendorchester').copyWith(
        role: Role.player.value,
      );
      await tester.pumpWidget(
        _app(
          page: const RdMePage(),
          path: '/ich',
          overrides: [
            ..._baseOverrides(role: Role.player, tenantType: 'orchestra', otherTenants: [member]),
            rdOwnOtherGroupRatesProvider.overrideWith((ref) async => throw Exception('offline')),
          ],
        ),
      );
      await _settle(tester);
      await tester.tap(find.byKey(const Key('me-other-groups-toggle')));
      await _settle(tester);
      expect(find.text('Die anderen Gruppen konnten nicht geladen werden.'), findsOneWidget);
    });

    testWidgets('group hero card opens Name und Kürzel and Organisation and omits duplicate section on phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManagePage(),
          path: '/ich/verwaltung',
          overrides: [
            ..._baseOverrides(role: Role.admin, tenantType: 'orchestra'),
            currentOrganisationProvider.overrideWith((ref) async => const Organisation(id: 1, name: 'FECG Speyer')),
          ],
        ),
      );
      await _settle(tester);

      // Hero card displays the linked organisation name right below the group.
      expect(find.byKey(const Key('rd-manage-group-hero')), findsOneWidget);
      expect(find.byKey(const Key('rd-manage-group-hero-org')), findsOneWidget);
      expect(find.text('FECG Speyer'), findsOneWidget);

      // Search still finds both "Name und Kürzel" and "Organisation".
      await tester.enterText(find.byType(TextField), 'Kürzel');
      await _settle(tester);
      expect(find.text('Name und Kürzel'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '');
      await _settle(tester);

      // Scroll to bottom: GRUPPE UND ORGANISATION section is gone on phone (no duplicate rows).
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.text('NOCH NICHT GENUTZT'), 300, scrollable: scrollable);
      expect(find.text('GRUPPE UND ORGANISATION'), findsNothing);
      expect(find.text('Name und Kürzel'), findsNothing);

      // Scroll back to top and tap top row -> navigates to RedesignRoutes.groupName.
      await tester.scrollUntilVisible(
        find.byKey(const Key('rd-manage-group-hero')),
        -300,
        scrollable: scrollable,
      );
      await tester.tap(find.byKey(const Key('rd-manage-group-hero')));
      await _settle(tester);
      expect(find.text('route:${RedesignRoutes.groupName}'), findsOneWidget);
    });

    testWidgets('group hero card shows Verknüpfen without an organisation and opens Organisation', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManagePage(),
          path: '/ich/verwaltung',
          overrides: _baseOverrides(role: Role.admin, tenantType: 'orchestra'),
        ),
      );
      await _settle(tester);
      expect(find.text('Verknüpfen'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rd-manage-group-hero-org')));
      await _settle(tester);
      expect(find.text('route:${RedesignRoutes.organisation}'), findsOneWidget);
    });

    testWidgets('wide screens: list leaves out the overview and sidebar entries, overview has no tiles', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManageSplit(),
          path: '/ich/verwaltung',
          overrides: [
            ..._baseOverrides(role: Role.admin, tenantType: 'orchestra'),
            currentOrganisationProvider.overrideWith((ref) async => const Organisation(id: 1, name: 'FECG Speyer')),
            rdManageRecentProvider.overrideWith(_Recent.new),
          ],
        ),
      );
      await _settle(tester);

      final list = find.byType(RdManagePage);
      final leftScroll = find.descendant(of: list, matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(
        find.descendant(of: list, matching: find.text('Ablaufplan ohne Termin')),
        300,
        scrollable: leftScroll,
      );
      // Name and organisation are the group card of the overview; Auswertung
      // and Mitteilungen are in the app sidebar.
      for (final text in [
        'Name und Kürzel',
        'Organisation',
        'Auswertung',
        'Mitteilungen',
        'GRUPPE UND ORGANISATION',
        'AUSWERTUNG UND MITTEILUNGEN',
      ]) {
        expect(find.descendant(of: list, matching: find.text(text)), findsNothing, reason: text);
      }

      // The overview: no quick tiles (the list shows the counts next to it).
      expect(find.text('Statistik & Export'), findsNothing);
      expect(find.text('Nachricht senden'), findsNothing);

      // "Zuletzt geöffnet" says what an entry is for, not its section.
      expect(find.text('Schreiben, Gesendetes, Automatik'), findsOneWidget);
      expect(find.text('Auswertung und Mitteilungen'), findsNothing);

      // The first row of the list stands for the overview and is highlighted.
      final overview = find.byKey(const Key('rd-manage-overview-row'));
      expect(find.descendant(of: overview, matching: find.text('Übersicht')), findsOneWidget);
      expect(tester.widget<RdListRow>(overview).selected, isTrue);

      // Tapping the overview hero card opens RedesignRoutes.groupName.
      await tester.tap(find.byKey(const Key('rd-manage-group-hero')));
      await _settle(tester);
      expect(find.text('route:${RedesignRoutes.groupName}'), findsOneWidget);
    });

    testWidgets('wide screens: "Übersicht" in the list leads back from a page to the overview', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManageSplit(entry: RdManageEntry.attendanceTypes, detail: Text('Terminarten-Seite')),
          path: RedesignRoutes.attendanceTypes,
          overrides: _baseOverrides(role: Role.admin, tenantType: 'orchestra'),
        ),
      );
      await _settle(tester);

      final overview = find.byKey(const Key('rd-manage-overview-row'));
      expect(tester.widget<RdListRow>(overview).selected, isFalse);
      await tester.tap(overview);
      await _settle(tester);
      expect(find.text('route:${RedesignRoutes.manage}'), findsOneWidget);
    });

    testWidgets('phone: "Zuletzt geöffnet" says what an entry is for, not its section', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManagePage(),
          path: '/ich/verwaltung',
          overrides: [
            ..._baseOverrides(role: Role.admin, tenantType: 'orchestra'),
            rdManageRecentProvider.overrideWith(_Recent.new),
          ],
        ),
      );
      await _settle(tester);

      await tester.tap(find.byType(TextField));
      await _settle(tester);
      expect(find.text('ZULETZT GEÖFFNET'), findsOneWidget);
      expect(find.text('Schreiben, Gesendetes, Automatik'), findsOneWidget);
      expect(find.text('Auswertung und Mitteilungen'), findsNothing);
    });

    testWidgets('wide screens: "Übersicht" also stands for Organisation and leads back from it', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManageSplit(entry: RdManageEntry.organisation, detail: Text('Org-Seite')),
          path: RedesignRoutes.organisation,
          overrides: [
            ..._baseOverrides(role: Role.admin, tenantType: 'orchestra'),
            rdManageRecentProvider.overrideWith(() => _Recent([RdManageEntry.organisation])),
          ],
        ),
      );
      await _settle(tester);

      final overview = find.byKey(const Key('rd-manage-overview-row'));
      expect(tester.widget<RdListRow>(overview).selected, isTrue);
      // Its row under "Zuletzt geöffnet" is not highlighted as well.
      await tester.tap(find.descendant(of: find.byType(RdManagePage), matching: find.byType(TextField)));
      await _settle(tester);
      final recentRow = find.ancestor(of: find.text('Organisation').first, matching: find.byType(RdListRow));
      expect(tester.widget<RdListRow>(recentRow.first).selected, isFalse);

      await tester.tap(overview);
      await _settle(tester);
      expect(find.text('route:${RedesignRoutes.manage}'), findsOneWidget);
    });

    testWidgets('wide screens: a Verwaltung pushed from elsewhere keeps every entry and has no "Übersicht" row', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManageSplit(entry: RdManageEntry.statistics, detail: Text('Auswertung-Seite'), pushed: true),
          path: RedesignRoutes.stats,
          overrides: _baseOverrides(role: Role.admin, tenantType: 'orchestra'),
        ),
      );
      await _settle(tester);

      expect(find.byKey(const Key('rd-manage-overview-row')), findsNothing);
      final list = find.byType(RdManagePage);
      final row = find.descendant(of: list, matching: find.text('Auswertung'));
      await tester.scrollUntilVisible(
        row,
        300,
        scrollable: find.descendant(of: list, matching: find.byType(Scrollable)).first,
      );
      expect(tester.widget<RdListRow>(find.ancestor(of: row, matching: find.byType(RdListRow))).selected, isTrue);
      await tester.scrollUntilVisible(
        find.descendant(of: list, matching: find.text('Name und Kürzel')),
        300,
        scrollable: find.descendant(of: list, matching: find.byType(Scrollable)).first,
      );
      expect(find.descendant(of: list, matching: find.text('Name und Kürzel')), findsOneWidget);
    });

    testWidgets('wide screens: search hits under "Noch nicht genutzt" say what they are for', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManageSplit(),
          path: '/ich/verwaltung',
          overrides: [
            ..._baseOverrides(role: Role.admin, tenantType: 'general'),
            rdManageAccessProvider.overrideWithValue(
              const RdManageAccess(isAdmin: true, isSuperAdmin: true, isGeneral: true),
            ),
            rdManageRecentProvider.overrideWith(() => _Recent([RdManageEntry.admins])),
          ],
        ),
      );
      await _settle(tester);

      final list = find.byType(RdManagePage);
      // A moved entry under "Zuletzt geöffnet" says where it is now.
      expect(find.text('In „Rollen und Rechte“'), findsOneWidget);

      await tester.enterText(find.descendant(of: list, matching: find.byType(TextField)), 'teilen');
      await _settle(tester);
      expect(find.descendant(of: list, matching: find.text('Werkliste per Link, ohne Anmeldung')), findsOneWidget);
      expect(find.descendant(of: list, matching: find.text('Gruppe und Organisation')), findsNothing);
    });

    testWidgets('wide screens: the search still finds the left-out entries and says what they are for', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManageSplit(),
          path: '/ich/verwaltung',
          overrides: _baseOverrides(role: Role.admin, tenantType: 'orchestra'),
        ),
      );
      await _settle(tester);

      final list = find.byType(RdManagePage);
      await tester.enterText(find.descendant(of: list, matching: find.byType(TextField)), 'mitteilungen');
      await _settle(tester);
      expect(find.descendant(of: list, matching: find.text('Mitteilungen')), findsOneWidget);
      expect(find.descendant(of: list, matching: find.text('Schreiben, Gesendetes, Automatik')), findsOneWidget);
      expect(find.descendant(of: list, matching: find.text('Auswertung und Mitteilungen')), findsNothing);

      await tester.enterText(find.descendant(of: list, matching: find.byType(TextField)), 'kürzel');
      await _settle(tester);
      expect(find.descendant(of: list, matching: find.text('Name und Kürzel')), findsOneWidget);
    });

    testWidgets('wide screens: a general group keeps "Werke öffentlich teilen" under Gruppe und Organisation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManageSplit(),
          path: '/ich/verwaltung',
          overrides: [
            ..._baseOverrides(role: Role.admin, tenantType: 'general'),
            rdManageAccessProvider.overrideWithValue(
              const RdManageAccess(isAdmin: true, isSuperAdmin: true, isGeneral: true, sharingEnabled: true),
            ),
          ],
        ),
      );
      await _settle(tester);

      final list = find.byType(RdManagePage);
      final leftScroll = find.descendant(of: list, matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(
        find.descendant(of: list, matching: find.text('Werke öffentlich teilen')),
        300,
        scrollable: leftScroll,
      );
      expect(find.descendant(of: list, matching: find.text('GRUPPE UND ORGANISATION')), findsOneWidget);
      expect(find.descendant(of: list, matching: find.text('Name und Kürzel')), findsNothing);
      expect(find.descendant(of: list, matching: find.text('Organisation')), findsNothing);
    });

    testWidgets('wide screens: "Übersicht" stays highlighted on the pages of the group card', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          page: const RdManageSplit(entry: RdManageEntry.general, detail: Text('Name-Seite')),
          path: RedesignRoutes.groupName,
          overrides: _baseOverrides(role: Role.admin, tenantType: 'orchestra'),
        ),
      );
      await _settle(tester);

      expect(tester.widget<RdListRow>(find.byKey(const Key('rd-manage-overview-row'))).selected, isTrue);
    });
  });

  group('Mein Orchester: Ich and the sidebar lead to the same page', () {
    /// `/ich` with the real `/ich/verwaltung` builder underneath, as in the
    /// app router.
    (Widget, GoRouter) routedApp() {
      final router = GoRouter(
        initialLocation: RedesignRoutes.me,
        routes: [
          GoRoute(
            path: RedesignRoutes.me,
            builder: (_, __) => const RdMePage(),
            routes: [GoRoute(path: 'verwaltung', builder: rdManageRouteBuilder)],
          ),
          GoRoute(path: '/:rest(.*)', builder: (_, state) => Scaffold(body: Text('route:${state.uri}'))),
        ],
      );
      addTearDown(router.dispose);
      final app = ProviderScope(
        overrides: [
          supabaseAuthProvider.overrideWithValue(_auth),
          initialRedesignSettingsProvider.overrideWithValue(const RedesignSettings()),
          savedAccountsProvider.overrideWith((ref) => Stream.value(const <SavedAccount>[])),
          appUpdateAvailableProvider.overrideWith((ref) => false),
          isSuperDeveloperProvider.overrideWithValue(false),
          currentOrganisationProvider.overrideWith((ref) async => null),
          userNotificationsRealtimeProvider.overrideWith((ref) => const Stream<void>.empty()),
          unreadNotificationCountProvider.overrideWith((ref) async => 0),
          myTasksProvider.overrideWith((ref) async => const []),
          ..._baseOverrides(role: Role.admin, tenantType: 'orchestra'),
        ],
        child: MaterialApp.router(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
          routerConfig: router,
        ),
      );
      return (app, router);
    }

    /// What the wide Verwaltung shows: the split with "Übersicht" on top,
    /// no "‹ Zurück", the sidebar entries left out of the list.
    void expectSidebarVariant(WidgetTester tester, GoRouter router) {
      expect(router.routerDelegate.currentConfiguration.uri.path, RedesignRoutes.manage);
      expect(tester.widget<RdManageSplit>(find.byType(RdManageSplit)).pushed, isFalse);
      expect(tester.widget<RdManagePage>(find.byType(RdManagePage)).pushed, isFalse);
      expect(find.byKey(const Key('rd-manage-overview-row')), findsOneWidget);
      expect(find.text('Zurück'), findsNothing);
      final list = find.byType(RdManagePage);
      expect(find.descendant(of: list, matching: find.text('Name und Kürzel')), findsNothing);
      expect(find.descendant(of: list, matching: find.text('Auswertung')), findsNothing);
    }

    testWidgets('wide screens: Ich › Mein Orchester shows the page the sidebar opens', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Sidebar: `RdShell.navigate` goes to the route.
      final (sidebarApp, sidebarRouter) = routedApp();
      await tester.pumpWidget(sidebarApp);
      await _settle(tester);
      sidebarRouter.go(RedesignRoutes.manage);
      await _settle(tester);
      expectSidebarVariant(tester, sidebarRouter);

      // Ich › Mein Orchester.
      final (meApp, meRouter) = routedApp();
      await tester.pumpWidget(meApp);
      await _settle(tester);
      await tester.tap(find.descendant(of: find.byType(RdMePage), matching: find.text('Mein Orchester')));
      await _settle(tester);
      expectSidebarVariant(tester, meRouter);
    });

    testWidgets('phone: back from Mein Orchester leads to Ich again', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final (app, router) = routedApp();
      await tester.pumpWidget(app);
      await _settle(tester);
      await tester.tap(find.text('Mein Orchester'));
      await _settle(tester);
      expect(router.routerDelegate.currentConfiguration.uri.path, RedesignRoutes.manage);
      expect(router.canPop(), isTrue);

      await tester.tap(find.text('Mehr'));
      await _settle(tester);
      expect(router.routerDelegate.currentConfiguration.uri.path, RedesignRoutes.me);
      expect(find.byType(RdMePage), findsOneWidget);
    });
  });
}

class _Recent extends RdManageRecentNotifier {
  _Recent([this.entries = const [RdManageEntry.announcements]]);

  final List<RdManageEntry> entries;

  @override
  List<RdManageEntry> build() => entries;
}
