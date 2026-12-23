import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/admin_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/demo_providers.dart';
import 'package:attendix/core/providers/role_permission_providers.dart' show canAccessFilesProvider;
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/organisation_providers.dart';
import 'package:attendix/core/providers/parent_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/shift_providers.dart';
import 'package:attendix/core/providers/teacher_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/providers/viewer_providers.dart';
import 'package:attendix/core/router/app_routes.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/parent/parent_model.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/features/settings/data/manage_logic.dart';
import 'package:attendix/features/settings/presentation/pages/manage_page.dart';
import 'package:attendix/shared/shell/destinations.dart';
import 'package:attendix/features/settings/presentation/widgets/manage/manage_entries.dart';
import 'package:attendix/shared/widgets/components/components.dart' show rdBack;
import 'package:attendix/shared/widgets/components/split_view.dart' show RdManageBackLink;
import 'package:attendix/features/settings/data/left_players_actions.dart'
    show leftPlayersProvider;
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../factories/test_factories.dart';
import '../../mocks/supabase_mocks.dart';

/// Bounded pumps: loading spinners never settle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

final _auth = () {
  final auth = MockGoTrueClient();
  when(() => auth.currentUser).thenReturn(null);
  when(() => auth.onAuthStateChange).thenAnswer((_) => const Stream.empty());
  return auth;
}();

class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(super.ref) {
    state = TestFactories.createTenant(id: 7, shortName: 'ATTX', longName: 'Attendix Test');
  }
}

/// A conductor of an orchestra (Vorkurs tenant, organisation linked).
const _admin = RdManageAccess(
  isAdmin: true,
  isSuperAdmin: true,
  canAccessFiles: true,
  hasOrganisation: true,
  isVorkurs: true,
);

Widget _app(
  RdManageAccess access, {
  String initial = RedesignRoutes.manage,
  List<Person> left = const [],
  GoRouter? router,
}) {
  router ??= GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: '/ich',
        builder: (_, __) => const Scaffold(body: Text('page me')),
        routes: [
          GoRoute(
            path: 'verwaltung',
            builder: (_, __) => const RdManagePage(),
            routes: [
              GoRoute(path: 'terminarten', builder: (_, __) => const Scaffold(body: Text('page beta types'))),
              GoRoute(path: 'freigaben', builder: (_, __) => const Scaffold(body: Text('page approvals'))),
              GoRoute(
                path: ':area',
                builder: (_, s) => RdManageAreaPage(area: RdManageArea.fromKey(s.pathParameters['area'])),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      supabaseAuthProvider.overrideWithValue(_auth),
      currentOrganisationProvider.overrideWith((ref) async => null),
      currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref)),
      rdManageAccessProvider.overrideWith((ref) => access),
      rdMissingAccountsProvider.overrideWith((ref) => const []),
      playersProvider.overrideWith((ref) async => TestFactories.createPersonList(42, tenantId: 7)),
      groupsProvider.overrideWith((ref) async => const []),
      attendanceTypesProvider.overrideWith((ref) async => const []),
      shiftsProvider.overrideWith((ref) async => const []),
      adminsProvider.overrideWith((ref) async => const []),
      parentsProvider.overrideWith((ref) async => const []),
      viewersProvider.overrideWith((ref) async => const []),
      leftPlayersProvider.overrideWith((ref) async => left),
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

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('who sees what', () {
    test('only Dirigent and Verantwortliche have a Verwaltung', () {
      expect(rdShowsManage(const RdManageAccess(isAdmin: true)), isTrue);
      expect(rdShowsManage(const RdManageAccess(canAccessFiles: true, showTeam: true)), isFalse);
      expect(rdManageSearchable(const RdManageAccess(canAccessFiles: true)), isEmpty);
    });

    test('five sections; moved entries only in the search', () {
      expect(rdManageAreas(_admin), RdManageArea.values);
      final rows = rdManageEntries(_admin);
      expect(rows, isNot(contains(RdManageEntry.workHistory)));
      expect(rows, isNot(contains(RdManageEntry.export)));
      expect(rdManageSearchable(_admin), containsAll([RdManageEntry.workHistory, RdManageEntry.certificates]));
      // Admins, Eltern and Beobachter are rows of Rollen und Rechte.
      expect(rdManageEntries(_admin, area: RdManageArea.access), [RdManageEntry.rolesPermissions]);
      expect(rdManageSearchable(_admin), contains(RdManageEntry.viewers));
      expect(rdManageHome(RdManageEntry.viewers, _admin), RdManageHome.roles);
    });

    test('tenant features and roles switch rows on', () {
      const a = RdManageAccess(isAdmin: true, hasParents: true, maintainTeachers: true, hasMissingAccounts: true);
      expect(rdManageEntries(a, area: RdManageArea.members), [
        RdManageEntry.groups,
        RdManageEntry.extraFields,
        RdManageEntry.registration,
        RdManageEntry.critical,
        RdManageEntry.teachers,
        RdManageEntry.missingAccounts,
        RdManageEntry.archive,
      ]);
      // Off: "Noch nicht genutzt" instead of a row, still found.
      const off = RdManageAccess(isAdmin: true, isOrchestra: true);
      expect(rdManageUnused(off), [RdManageEntry.teachers, RdManageEntry.parents, RdManageEntry.sharing]);
      expect(rdManageEntries(off), isNot(contains(RdManageEntry.parents)));
      expect(rdManageSearchable(off), containsAll([RdManageEntry.teachers, RdManageEntry.parents]));
      // Groups of type "Allgemein" have no Werke tab: sharing stays a row.
      const general = RdManageAccess(isAdmin: true, isGeneral: true);
      expect(rdManageUnused(general), [RdManageEntry.parents, RdManageEntry.sharing]);
      const shared = RdManageAccess(isAdmin: true, isGeneral: true, sharingEnabled: true);
      expect(rdManageEntries(shared, area: RdManageArea.group), contains(RdManageEntry.sharing));
      expect(rdManageEntries(const RdManageAccess(isAdmin: true, sharingEnabled: true)), isNot(contains(RdManageEntry.sharing)));
      // Admins only for super admins outside the demo.
      expect(rdManageVisible(RdManageEntry.admins, a), isFalse);
      expect(rdManageVisible(RdManageEntry.admins, const RdManageAccess(isAdmin: true, isSuperAdmin: true, isDemo: true)),
          isFalse);
      expect(rdManageVisible(RdManageEntry.parents, a), isTrue);
      // Eltern leave "Noch nicht genutzt" as soon as the group has one.
      expect(rdManageUnused(a), isNot(contains(RdManageEntry.parents)));
      expect(rdManageVisible(RdManageEntry.orgPlans, a), isFalse);
    });

    test('the Dateiablage lives in the Werke tab, without one under Ich', () {
      expect(rdManageHome(RdManageEntry.fileStorage, _admin), RdManageHome.works);
      const general = RdManageAccess(isAdmin: true, isGeneral: true, canAccessFiles: true);
      expect(rdManageHome(RdManageEntry.fileStorage, general), RdManageHome.me);
      expect(rdManageVisible(RdManageEntry.workHistory, general), isFalse);
      expect(rdMeShowsFiles(canAccessFiles: true, hasWorksTab: false), isTrue);
      expect(rdMeShowsFiles(canAccessFiles: true, hasWorksTab: true), isFalse);
    });

    test('Eltern count as used once the group has one (no switch)', () async {
      Future<RdManageAccess> accessWith(List<ParentModel> parents) async {
        final container = ProviderContainer(
          overrides: [
            supabaseAuthProvider.overrideWithValue(_auth),
            effectiveRoleProvider.overrideWithValue(Role.admin),
            currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref)),
            parentsProvider.overrideWith((ref) async => parents),
            isDemoProvider.overrideWithValue(false),
            canAccessFilesProvider.overrideWithValue(false),
            currentOrganisationProvider.overrideWith((ref) async => null),
            rdMissingAccountsProvider.overrideWith((ref) => const []),
            rdShowTeamProvider.overrideWith((ref) => false),
            teachersProvider.overrideWith((ref) async => const []),
          ],
        );
        addTearDown(container.dispose);
        final sub = container.listen(rdManageAccessProvider, (_, _) {});
        addTearDown(sub.close);
        await container.read(parentsProvider.future);
        return container.read(rdManageAccessProvider);
      }

      final none = await accessWith(const []);
      expect(none.hasParents, isFalse);
      expect(rdManageUnused(none), contains(RdManageEntry.parents));
      final some = await accessWith(const [
        ParentModel(id: 1, appId: 'a', email: 'eva@test.de', firstName: 'Eva', lastName: 'Muster'),
      ]);
      expect(some.hasParents, isTrue);
      expect(rdManageUnused(some), isNot(contains(RdManageEntry.parents)));
    });
  });

  group('routes', () {
    test('only leads open the Verwaltung; helpers keep the Werkhistorie', () {
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.manage, Role.responsible), isNull);
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.admins, Role.responsible), RedesignRoutes.manage);
      for (final role in [Role.helper, Role.player, Role.voiceLeader, Role.viewer, Role.parent, Role.applicant]) {
        expect(RedesignRoutes.roleRedirect(RedesignRoutes.manage, role), RedesignRoutes.me, reason: role.name);
        expect(RedesignRoutes.roleRedirect(RedesignRoutes.stats, role), RedesignRoutes.me, reason: role.name);
      }
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.workHistory, Role.helper), isNull);
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.workHistory, Role.player), RedesignRoutes.me);
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.teachers, Role.viewer), isNull);
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.teacherEdit(3), Role.viewer), RedesignRoutes.teachers);
    });

    test('Auswertung and Mitteilungen name the page they came from', () {
      expect(RedesignRoutes.statsFrom('verwaltung'), '/ich/verwaltung/auswertung?von=verwaltung');
      expect(RedesignRoutes.messagesFrom('verwaltung'), '/ich/verwaltung/mitteilungen?von=verwaltung');
      expect(Uri.parse(RedesignRoutes.statsFrom('verwaltung')).path, RedesignRoutes.stats);
    });

    test('Werkhistorie belongs to the Werke tab; Ich pages are not the Verwaltung', () {
      expect(rdTabForLocation(RedesignRoutes.workHistory), RdTab.works);
      expect(rdTabForLocation(RedesignRoutes.workCategories), RdTab.works);
      expect(rdIsManageLocation(RedesignRoutes.groups), isTrue);
      expect(rdIsManageLocation('/settings/general'), isTrue);
      expect(rdIsManageLocation('/export'), isTrue);
      expect(rdIsManageLocation('/settings/team-organization'), isFalse);
      expect(rdIsManageLocation(RedesignRoutes.workHistory), isFalse);
      expect(rdIsManageLocation(RedesignRoutes.me), isFalse);
    });
  });

  testWidgets('back from a page opened by its URL leads to its tab, not to the routes beneath', (tester) async {
    GoRouter router(String initial) => GoRouter(
          initialLocation: initial,
          routes: [
            ShellRoute(
              builder: (_, __, child) => child,
              routes: [
                GoRoute(path: RedesignRoutes.works, builder: (_, __) => const Text('works')),
                GoRoute(
                  path: RedesignRoutes.me,
                  builder: (_, __) => const Text('me'),
                  routes: [
                    GoRoute(
                      path: 'verwaltung',
                      builder: (_, __) => const Text('manage'),
                      routes: [
                        GoRoute(
                          path: 'werkhistorie',
                          builder: (context, __) => GestureDetector(
                            onTap: () => rdBack(context, RedesignRoutes.works),
                            child: const Text('back'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
    // Reload or link: Ich › Verwaltung is built beneath, back still leads
    // to the Werke tab.
    await tester.pumpWidget(MaterialApp.router(routerConfig: router(RedesignRoutes.workHistory)));
    await tester.tap(find.text('back'));
    await tester.pumpAndSettle();
    expect(find.text('works'), findsOneWidget);

    // Pushed (from the Werke tab's "•••"): back returns where it came from.
    final pushed = router(RedesignRoutes.me);
    await tester.pumpWidget(MaterialApp.router(key: UniqueKey(), routerConfig: pushed));
    pushed.push(RedesignRoutes.workHistory);
    await tester.pumpAndSettle();
    await tester.tap(find.text('back'));
    await tester.pumpAndSettle();
    expect(find.text('me'), findsOneWidget);
  });

  group('Verwaltung page', () {
    testWidgets('the group on top, then the sections with their rows', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(_admin, left: TestFactories.createPersonList(4, tenantId: 7)));
      await _settle(tester);

      expect(find.text('Attendix Test'), findsOneWidget);
      expect(find.text('Orchester · 42 Mitglieder · ATTX'), findsOneWidget);
      expect(find.text('MITGLIEDER'), findsOneWidget);
      expect(find.text('Instrumente'), findsOneWidget);
      expect(find.text('Archiv'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Anmeldung per Link'), findsOneWidget);
      // What moved is not a row any more.
      expect(find.text('Gespielte Werke'), findsNothing);
      expect(find.text('Alle Einstellungen (bisherige Ansicht)'), findsNothing);
      final page = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.text('Organisation'), 300, scrollable: page);
      expect(find.text('Terminarten'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Terminarten'));
      await tester.pump();
      await tester.tap(find.text('Terminarten'));
      await _settle(tester);
      expect(find.text('page beta types'), findsOneWidget);
    });

    testWidgets('search finds moved entries, old names and remembers them', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(_admin));
      await _settle(tester);

      await tester.enterText(find.byType(TextField), 'werkhistorie');
      await _settle(tester);
      expect(find.text('Gespielte Werke'), findsOneWidget);
      expect(find.text('Im Werke-Tab unter ••• · früher „Werkhistorie“'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'gruppen');
      await _settle(tester);
      expect(find.text('Instrumente'), findsOneWidget);

      // A switch of the old "Allgemein" leads to its new place.
      await tester.enterText(find.byType(TextField), 'saisonbeginn');
      await _settle(tester);
      expect(find.text('Auswertung und Mitteilungen · Saisonbeginn'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'allgemein');
      await _settle(tester);
      expect(find.text('Termine · früher „Allgemeine Einstellungen“'), findsNWidgets(2));
      expect(find.text('Auswertung und Mitteilungen · Schalter aus „Allgemeine Einstellungen“'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'urk');
      await _settle(tester);
      expect(find.text('Urkunden'), findsOneWidget);
      expect(find.text('In der Auswertung · früher „Urkunden generieren“'), findsNothing);

      // Freigaben moved to the Mitglieder tab; the search still opens it.
      await tester.enterText(find.byType(TextField), 'freigaben');
      await _settle(tester);
      expect(find.text('Im Mitglieder-Tab'), findsOneWidget);
      await tester.tap(find.text('Freigaben'));
      await _settle(tester);
      expect(find.text('page approvals'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(rdManageRecentStorageKey), ['approvals']);
    });

    testWidgets('wide screens: every entry on the left, its page on the right', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: RedesignRoutes.manage,
        routes: [
          GoRoute(
            path: '/ich',
            builder: (_, __) => const Scaffold(body: Text('page me')),
            routes: [
              GoRoute(
                path: 'verwaltung',
                builder: (_, __) => const RdManageSplit(),
                routes: [
                  GoRoute(
                    path: 'gruppen',
                    pageBuilder: (c, s) => rdManageRoutePage(c, s, RdManageEntry.groups, const Text('page groups')),
                  ),
                  GoRoute(
                    path: 'terminarten',
                    pageBuilder: (c, s) =>
                        rdManageRoutePage(c, s, RdManageEntry.attendanceTypes, const Text('page types')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(_app(_admin, router: router));
      await _settle(tester);
      // Nothing chosen: the group on the right, all entries on the left.
      expect(find.byKey(const Key('rd-manage-group-hero')), findsOneWidget);
      expect(find.text('Wähle links einen Eintrag, er öffnet sich hier.'), findsOneWidget);
      expect(find.descendant(of: find.byType(RdManagePage), matching: find.text('Terminarten')), findsOneWidget);
      expect(find.text('Rollen und Rechte'), findsOneWidget);

      // The first page keeps the search of the overview's list.
      await tester.enterText(find.byType(TextField), 'regist');
      await _settle(tester);
      await tester.tap(find.descendant(of: find.byType(RdManagePage), matching: find.text('Instrumente')));
      await _settle(tester);
      expect(find.text('page groups'), findsOneWidget);
      expect(find.byKey(const Key('rd-manage-group-hero')), findsNothing);
      expect(find.widgetWithText(TextField, 'regist'), findsOneWidget);

      // The next entry replaces the page on the right.
      await tester.enterText(find.byType(TextField), 'termin');
      await _settle(tester);
      await tester.tap(find.text('Terminarten'));
      await _settle(tester);
      expect(find.text('page types'), findsOneWidget);
      expect(find.text('page groups'), findsNothing);
      expect(find.widgetWithText(TextField, 'termin'), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, RedesignRoutes.attendanceTypes);

      // "Übersicht" on top of the list brings the overview back; the list
      // keeps its search.
      await tester.tap(find.byKey(const Key('rd-manage-overview-row')));
      await _settle(tester);
      expect(find.text('page types'), findsNothing);
      expect(find.byKey(const Key('rd-manage-group-hero')), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, RedesignRoutes.manage);
      expect(find.widgetWithText(TextField, 'termin'), findsOneWidget);

      // Pushed from elsewhere (a picker): "‹ Zurück" pops back there
      // instead of leaving it for "Mehr"; pages opened from a pushed list
      // are pushed too and the list below shows the same search.
      router.go('/ich');
      await _settle(tester);
      router.push(RedesignRoutes.groups);
      await _settle(tester);
      expect(find.text('page groups'), findsOneWidget);
      // No "Übersicht" row: "‹ Zurück" leads back to where it came from.
      expect(find.byKey(const Key('rd-manage-overview-row')), findsNothing);
      expect(find.text('Mehr'), findsNothing);
      await tester.enterText(find.byType(TextField), 'termin');
      await _settle(tester);
      await tester.tap(find.text('Terminarten'));
      await _settle(tester);
      expect(find.text('page types'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'lehrer');
      await _settle(tester);
      await tester.tap(find.text('Zurück'));
      await _settle(tester);
      expect(find.text('page groups'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'lehrer'), findsOneWidget);
      await tester.tap(find.text('Zurück'));
      await _settle(tester);
      expect(find.text('page me'), findsOneWidget);
      expect(find.text('page groups'), findsNothing);
    });

    for (final width in [393.0, 1024.0, 1440.0]) {
      testWidgets('sidebar destinations use the full page at width $width', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final router = GoRouter(
          initialLocation: RedesignRoutes.manage,
          routes: [
            GoRoute(path: '/detail', builder: (_, __) => const Scaffold(body: Text('page detail'))),
            GoRoute(
              path: RedesignRoutes.me,
              builder: (_, __) => const Scaffold(body: Text('page me')),
              routes: [
                GoRoute(
                  path: 'verwaltung',
                  builder: (c, _) => width >= 1024 ? const RdManageSplit() : const RdManagePage(),
                  routes: [
                    for (final route in [
                      ('auswertung', RdManageEntry.statistics),
                      ('mitteilungen', RdManageEntry.announcements),
                      ('gruppen', RdManageEntry.groups),
                    ])
                      GoRoute(
                        path: route.$1,
                        pageBuilder: (c, s) => rdManageRoutePage(
                          c,
                          s,
                          route.$2,
                          Scaffold(
                            key: ValueKey(route.$1),
                            body: Column(children: [
                              Text('page ${route.$1}'),
                              TextField(key: ValueKey('filter-${route.$1}')),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(_app(_admin, router: router));
        await _settle(tester);

        for (final route in [RedesignRoutes.stats, RedesignRoutes.messages]) {
          // A sidebar click replaces the current destination using go().
          router.go(route);
          await _settle(tester);
          expect(find.byType(RdManageSplit), findsNothing);
          expect(find.byType(RdManagePage), findsNothing);
          expect(tester.getSize(find.byKey(ValueKey(route.split('/').last))).width, width);
          final filter = find.byKey(ValueKey('filter-${route.split('/').last}'));
          await tester.enterText(filter, 'retain this selection');
          router.push('/detail');
          await _settle(tester);
          router.pop();
          await _settle(tester);
          expect(find.widgetWithText(TextField, 'retain this selection'), findsOneWidget);
        }

        // Actual settings still keep their navigation column on desktop.
        router.go(RedesignRoutes.groups);
        await _settle(tester);
        expect(find.byType(RdManageSplit), width >= 1024 ? findsOneWidget : findsNothing);
        expect(find.text('page gruppen'), findsOneWidget);

        // A pushed page retains its return path rather than acting as a
        // fresh sidebar destination.
        router.push(RedesignRoutes.stats);
        await _settle(tester);
        expect(find.byType(RdManageSplit), width >= 1024 ? findsOneWidget : findsNothing);
        expect(find.text('page auswertung'), findsOneWidget);
        router.pop();
        await _settle(tester);
        expect(find.text('page gruppen'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    for (final width in [390.0, 900.0, 1280.0]) {
      testWidgets('Auswertung and Mitteilungen from the Verwaltung lead back to it at width $width', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        // Like RdStatsPage: "‹ Mein Orchester" pops or goes to the Verwaltung.
        Widget page(String name) => Builder(
              builder: (c) => Scaffold(
                body: Column(children: [
                  RdManageBackLink(
                    label: 'Mein Orchester',
                    onTap: () => c.canPop() ? c.pop() : c.go(RedesignRoutes.manage),
                  ),
                  Text('page $name'),
                ]),
              ),
            );
        final router = GoRouter(
          initialLocation: RedesignRoutes.manage,
          routes: [
            GoRoute(
              path: RedesignRoutes.me,
              builder: (_, __) => const Scaffold(body: Text('page me')),
              routes: [
                GoRoute(
                  path: 'verwaltung',
                  builder: (c, _) => width >= 1024 ? const RdManageSplit() : const RdManagePage(),
                  routes: [
                    for (final route in [
                      ('auswertung', RdManageEntry.statistics),
                      ('mitteilungen', RdManageEntry.announcements),
                    ])
                      GoRoute(
                        path: route.$1,
                        pageBuilder: (c, s) => rdManageRoutePage(
                          c,
                          s,
                          route.$2,
                          page(route.$1),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(_app(_admin, router: router));
        await _settle(tester);

        for (final entry in [('Auswertung', 'auswertung'), ('Mitteilungen', 'mitteilungen')]) {
          await tester.enterText(find.byType(TextField), entry.$1);
          await _settle(tester);
          // The row, not the search field holding the same text.
          final row = find.byWidgetPredicate((w) => w is Text && w.data == entry.$1);
          await tester.tap(find.descendant(of: find.byType(RdManagePage), matching: row).first);
          await _settle(tester);
          expect(find.text('page ${entry.$2}'), findsOneWidget);
          // The full page, like from the sidebar (no Verwaltung column).
          expect(find.byType(RdManageSplit), findsNothing);
          // Named only where the page is reached by `go` (the split list).
          expect(router.state.uri.queryParameters['von'], width >= 1024 ? 'verwaltung' : isNull);
          // "‹ Mein Orchester" leads back to the Verwaltung.
          await tester.tap(find.text('Mein Orchester'));
          await _settle(tester);
          expect(find.text('page ${entry.$2}'), findsNothing);
          expect(find.byType(RdManagePage), findsOneWidget);
          expect(router.routerDelegate.currentConfiguration.uri.path, RedesignRoutes.manage);
        }

        // From the sidebar (no `?von=`) wide screens show no back link, also
        // when the same page was open from the Verwaltung just before.
        for (final route in [
          (RedesignRoutes.statsFrom('verwaltung'), RedesignRoutes.stats),
          (RedesignRoutes.messagesFrom('verwaltung'), RedesignRoutes.messages),
        ]) {
          router.go(route.$1);
          await _settle(tester);
          expect(find.text('Mein Orchester'), findsOneWidget);
          router.go(route.$2);
          await _settle(tester);
          expect(find.text('page ${route.$2.split('/').last}'), findsOneWidget);
          expect(find.text('Mein Orchester'), width >= 840 ? findsNothing : findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the back link follows a change of only `?von=` on the same page', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: RedesignRoutes.stats,
        routes: [
          GoRoute(path: '/detail', builder: (_, __) => const Scaffold(body: Text('page detail'))),
          GoRoute(
            path: RedesignRoutes.stats,
            // const like the real pages: the route rebuild alone skips it.
            builder: (_, __) => const _BackLinkProbe(),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(_app(_admin, router: router));
      await _settle(tester);
      expect(find.text('Mein Orchester'), findsNothing);
      router.go(RedesignRoutes.statsFrom('verwaltung'));
      await _settle(tester);
      expect(find.text('Mein Orchester'), findsOneWidget);
      router.go(RedesignRoutes.stats);
      await _settle(tester);
      expect(find.text('Mein Orchester'), findsNothing);

      // A page pushed over the sidebar entry leaves it without a back link.
      router.push('/detail');
      await _settle(tester);
      expect(find.text('page detail'), findsOneWidget);
      expect(find.text('Mein Orchester', skipOffstage: false), findsNothing);
      router.pop();
      await _settle(tester);
      expect(find.text('Mein Orchester'), findsNothing);

      // Only the Verwaltung is named for now: another `?von=` is no back link.
      router.go('${RedesignRoutes.stats}?von=heute');
      await _settle(tester);
      expect(find.text('Mein Orchester'), findsNothing);
    });

    testWidgets('a section page (old link)', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(_admin, initial: '/ich/verwaltung/zugaenge'));
      await _settle(tester);
      expect(find.text('Zugänge und Rechte'), findsOneWidget);
      expect(find.text('Rollen und Rechte'), findsOneWidget);
      // Admins are a row of Rollen und Rechte now.
      expect(find.text('Admins'), findsNothing);
      expect(find.text('Instrumente'), findsNothing);

      await tester.pumpWidget(_app(_admin, initial: '/ich/verwaltung/gibtsnicht'));
      await _settle(tester);
      expect(find.text('Keine Einstellung passt zur Suche.'), findsOneWidget);
    });
  });
}

/// A page that is const like RdStatsPage / RdMessagesPage.
class _BackLinkProbe extends StatelessWidget {
  const _BackLinkProbe();

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: RdManageBackLink(label: 'Mein Orchester', onTap: () {}));
}
