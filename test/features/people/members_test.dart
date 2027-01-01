import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_providers.dart';
import 'package:attendix/core/providers/attendance_rate_filter_providers.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/data/models/attendance/attendance.dart' show AttendanceType;
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/organisation_providers.dart';
import 'package:attendix/core/providers/player_absence_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/providers/profile_providers.dart'
    show personListExtraFieldsProvider, sharedPersonFieldValuesProvider;
import 'package:attendix/core/router/app_routes.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/instrument/instrument.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/data/models/player_absence/player_absence.dart';
import 'package:attendix/data/models/tenant/tenant.dart';
import 'package:attendix/features/people/data/providers/members_view_providers.dart';
import 'package:attendix/core/providers/person_detail_providers.dart'
    show personProvider, personAttendanceStatsProvider, personHistoryProvider;
import 'package:attendix/features/people/data/members_list_filter.dart';
import 'package:attendix/features/people/data/members_logic.dart';
import 'package:attendix/features/people/presentation/pages/members_page.dart';
import 'package:attendix/features/people/presentation/pages/person_page.dart';
import 'package:attendix/shared/widgets/components/split_view.dart';
import 'package:attendix/shared/widgets/components/components.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../factories/test_factories.dart';
import '../../mocks/repository_mocks.dart';
import '../../helpers/source_reader.dart';

class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(super.ref) {
    state = TestFactories.createTenant(id: 7, shortName: 'SO', longName: 'Stadtorchester');
  }
}

String _day(int offset) {
  final d = DateTime.now().add(Duration(days: offset));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

String _birthdayToday() {
  final d = DateTime.now();
  return '1990-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// Default birthday half a year away, so it is never "today" (1990-01-01 was, on New Year's Day).
String _birthdayFarAway() {
  final d = DateTime.now().add(const Duration(days: 180));
  return '1992-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// Score order (sort_order) puts Violine before Flöte.
final _groups = [
  TestFactories.createGroup(id: 1, name: 'Violine', index: 0).copyWith(sortOrder: 1),
  TestFactories.createGroup(id: 2, name: 'Flöte', index: 1).copyWith(sortOrder: 2),
];

Person _person(int id, String first, String last, int group,
        {bool leader = false, bool paused = false, String? pausedUntil, String? birthday, bool pending = false}) =>
    TestFactories.createPerson(
      id: id,
      firstName: first,
      lastName: last,
      tenantId: 7,
      instrument: group,
      isLeader: leader,
      paused: paused,
      pausedUntil: pausedUntil,
      birthday: birthday ?? _birthdayFarAway(),
      pending: pending,
      email: '${first.toLowerCase()}@example.org',
    ).copyWith(groupName: group == 1 ? 'Violine' : 'Flöte', correctBirthday: true);

final _anna = _person(1, 'Anna', 'Berg', 1, leader: true, birthday: _birthdayToday());
final _ben = _person(2, 'Ben', 'Clas', 1);
final _clara = _person(3, 'Clara', 'Dorn', 2);
final _dora = _person(4, 'Dora', 'Ernst', 2, paused: true, pausedUntil: _day(10));
final _emil = _person(5, 'Emil', 'Funk', 2, pending: true);

/// Bounded pumps: loading spinners never settle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Scrolls [finder] into the viewport (finders also see the cache extent)
/// and taps it.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

/// Scrolls the open filter sheet until [finder] is built and visible.
Future<void> _sheetScrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 150, scrollable: find.byType(Scrollable).last);
  await tester.pump();
}

MaterialApp _material(GoRouter router) => MaterialApp.router(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
      routerConfig: router,
    );

List<Override> _common(Role role, MockPlayerRepository repo) => [
      initialRedesignSettingsProvider.overrideWithValue(
        const RedesignSettings(world: RdFarbwelt.petrol),
      ),
      effectiveRoleProvider.overrideWithValue(role),
      currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref)),
      playerRepositoryWithTenantProvider.overrideWithValue(repo),
      attendanceTypesProvider.overrideWith((ref) async => const [
            AttendanceType(id: 't-probe', name: 'Probe'),
            AttendanceType(id: 't-vortrag', name: 'Vortrag'),
          ]),
    ];

Widget _membersApp(
  Role role,
  MockPlayerRepository repo, {
  List<Person>? people,
  bool criticalOnly = false,
  List<Tenant> linkedTenants = const [],
  void Function(Object? extra)? onHandoverPush,
  List<ExtraField>? extraFields,
  List<Group>? groups,
}) {
  final router = GoRouter(
    initialLocation: '/mitglieder',
    routes: [
      GoRoute(
        path: '/mitglieder',
        builder: (_, __) => const RdMembersPage(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) => Scaffold(body: Text('page person ${state.pathParameters['id']}')),
          ),
        ],
      ),
      GoRoute(
        path: '/people/:id',
        builder: (_, state) => Scaffold(body: Text('page old ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/mitglieder/anfrage/:id',
        builder: (_, state) => Scaffold(body: Text('page review ${state.pathParameters['id']}')),
      ),
      GoRoute(path: '/statistics', builder: (_, __) => const Scaffold(body: Text('page stats'))),
      GoRoute(
        path: '/settings/handover',
        builder: (_, state) {
          onHandoverPush?.call(state.extra);
          return Scaffold(body: Text('page handover ${state.uri.queryParameters['from']} ${state.extra}'));
        },
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      ..._common(role, repo),
      rdMembersCriticalOnlyProvider.overrideWith((ref) => criticalOnly),
      if (extraFields != null) ...[
        personListExtraFieldsProvider.overrideWithValue(extraFields),
        sharedPersonFieldValuesProvider.overrideWith((ref) async => const {}),
      ],
      linkedTenantsProvider.overrideWith((ref) async => linkedTenants),
      // Registration is off (the link comes from the database).
      currentTenantRegisterIdProvider.overrideWith((ref) async => null),
      realtimePlayersProvider.overrideWith((ref) => Stream.value(people ?? [_anna, _ben, _clara, _dora])),
      realtimePendingPlayersProvider.overrideWith((ref) => Stream.value([_emil])),
      playerAttendancePercentagesProvider.overrideWith((ref) async => const {1: 90, 2: 40, 3: 80, 4: 70}),
      // "Anwesenheit zählen": another period gives other numbers.
      listAttendancePercentagesProvider.overrideWith((ref) async => ref.watch(attendanceRateFilterProvider).isDefault
          ? const {1: 90, 2: 40, 3: 80, 4: 70}
          : const {1: 55, 2: 40, 3: 80}),
      groupsProvider.overrideWith((ref) async => groups ?? _groups),
      playerAbsencesProvider.overrideWith((ref) async => [
            PlayerAbsence(personId: 3, fromDate: _day(-1), untilDate: _day(3), reason: 'Urlaub'),
          ]),
    ],
    child: _material(router),
  );
}

Widget _personApp(
  Role role,
  MockPlayerRepository repo, {
  Person? person,
  int id = 1,
  bool split = false,
  List<Map<String, dynamic>> ownHistory = const [],
}) {
  final router = GoRouter(
    initialLocation: '/mitglieder/$id',
    routes: [
      GoRoute(
        path: '/mitglieder',
        builder: (_, __) => const Scaffold(body: Text('page members')),
        routes: [
          GoRoute(
            path: ':id/bearbeiten',
            builder: (_, state) => Scaffold(body: Text('page edit ${state.pathParameters['id']}')),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) {
              final page = RdPersonPage(personId: int.parse(state.pathParameters['id']!));
              return split ? RdSplitScope(isDetail: true, selectedId: id, child: page) : page;
            },
          ),
        ],
      ),
      GoRoute(
        path: '/people/:id',
        builder: (_, state) => Scaffold(body: Text('page old ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/mitglieder/anfrage/:id',
        builder: (_, state) => Scaffold(body: Text('page review ${state.pathParameters['id']}')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      ..._common(role, repo),
      personProvider(id).overrideWith((ref) async => person),
      personAttendanceStatsProvider(id).overrideWith(
        (ref) async => {'total': 10, 'attended': 8, 'percentage': 80, 'lateCount': 1, 'lateStatuses': const []},
      ),
      personHistoryProvider(id).overrideWith((ref) async => [
            {'date': _day(-1), 'status': AttendanceStatus.present.value, 'meetingName': 'Probe'},
            {'date': _day(-8), 'status': AttendanceStatus.excused.value, 'meetingName': 'Probe'},
            {'date': _day(-15), 'status': AttendanceStatus.late.value, 'meetingName': 'Probe'},
            ...ownHistory,
          ]),
      playerAbsencesByPersonIdProvider(id).overrideWith((ref) async => const <PlayerAbsence>[]),
      realtimePlayersProvider.overrideWith((ref) => Stream.value(const <Person>[])),
      playerAttendancePercentagesProvider.overrideWith((ref) async => const <int, int>{}),
    ],
    child: _material(router),
  );
}

MockPlayerRepository _repo({bool hasTenant = true}) {
  final repo = MockPlayerRepository();
  when(() => repo.hasTenantId).thenReturn(hasTenant);
  when(() => repo.checkAndUnpausePlayers()).thenAnswer((_) async {});
  when(() => repo.unpausePlayer(any(), historyText: any(named: 'historyText'))).thenAnswer((_) async {});
  when(() => repo.archivePlayer(any(), any(), any())).thenAnswer((_) async {});
  return repo;
}

/// REDESIGN: tab "Mitglieder" and the person page (canvas "Menschen",
/// "PersonDetail").
/// Like the router on wide screens: one page for list and detail.
Widget _splitApp(MockPlayerRepository repo) {
  Widget split(int? id) => RdSplitView(
        list: const RdMembersPage(),
        detail: id == null ? null : Scaffold(body: Center(child: Text('detail $id'))),
        selectedId: id,
        emptyText: 'Wähle links eine Person aus.',
      );
  final router = GoRouter(
    initialLocation: '/mitglieder',
    routes: [
      GoRoute(
        path: '/mitglieder',
        builder: (_, __) => split(null),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: const ValueKey('split'),
              child: split(int.parse(state.pathParameters['id']!)),
            ),
          ),
        ],
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      ..._common(Role.admin, repo),
      realtimePlayersProvider.overrideWith((ref) => Stream.value([_anna, _ben, _clara, _dora])),
      realtimePendingPlayersProvider.overrideWith((ref) => Stream.value(const <Person>[])),
      playerAttendancePercentagesProvider.overrideWith((ref) async => const {1: 90, 2: 40, 3: 80, 4: 70}),
      groupsProvider.overrideWith((ref) async => _groups),
      playerAbsencesProvider.overrideWith((ref) async => const <PlayerAbsence>[]),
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
  setUpAll(() async {
    registerFallbackValue(TestFactories.createPerson());
    await initializeDateFormatting('de_DE');
    await initializeDateFormatting('de');
  });

  group('rdMemberSections', () {
    test('groups in group order, leaders first, Ø per section', () {
      final sections = rdMemberSections(
        [_ben, _clara, _anna],
        groups: _groups,
        percentages: const {1: 90, 2: 40, 3: 80},
        noGroupLabel: 'Ohne',
      );
      expect(sections.map((s) => s.title), ['Violine', 'Flöte']);
      expect(sections.first.people.map((p) => p.id), [1, 2]);
      expect(sections.first.average, 65);
      expect(sections.first.isRegister, isFalse);
      expect(sections.last.average, 80);
    });

    test('group categories become registers', () {
      const strings = GroupCategory(id: 9, name: 'Streicher');
      final groups = [
        _groups[0].copyWith(categoryData: strings),
        _groups[1].copyWith(categoryData: const GroupCategory(id: 8, name: 'Holz')),
      ];
      final sections = rdMemberSections(
        [_anna, _ben, _clara],
        groups: groups,
        percentages: const {},
        byCategory: true,
        noGroupLabel: 'Ohne',
      );
      expect(sections.map((s) => s.title), ['Streicher', 'Holz']);
      expect(sections.first.isRegister, isTrue);
      expect(sections.first.average, isNull);
    });

    test('register: groups stay together, leaders first within their group', () {
      const strings = GroupCategory(id: 9, name: 'Streicher');
      final groups = [
        _groups[0].copyWith(categoryData: strings),
        _groups[1].copyWith(categoryData: strings),
      ];
      final fluteLeader = _person(6, 'Fritz', 'Zander', 2, leader: true);
      final sections = rdMemberSections(
        [_ben, _clara, fluteLeader, _anna],
        groups: groups,
        percentages: const {},
        byCategory: true,
        noGroupLabel: 'Ohne',
      );
      expect(sections, hasLength(1));
      // Violine: Anna (leader), Ben; then Flöte: Fritz (leader), Clara.
      expect(sections.first.people.map((p) => p.id), [1, 2, 6, 3]);
    });

    test('default: one section per group despite categories', () {
      const other = GroupCategory(id: 9, name: 'Sonstiges');
      final groups = [for (final g in _groups) g.copyWith(categoryData: other)];
      final sections = rdMemberSections(
        [_anna, _ben, _clara],
        groups: groups,
        percentages: const {},
        noGroupLabel: 'Ohne',
      );
      expect(sections.map((s) => s.title), ['Violine', 'Flöte']);
      expect(sections.first.isRegister, isFalse);
    });
  });

  group('Gliedern nach', () {
    const strings = GroupCategory(id: 9, name: 'Streicher');
    final groups = [
      TestFactories.createGroup(id: 1, name: 'Violine 1', index: 0).copyWith(sortOrder: 1, categoryData: strings),
      TestFactories.createGroup(id: 2, name: 'Violine 2', index: 1).copyWith(sortOrder: 2, categoryData: strings),
    ];
    final people = [
      _anna.copyWith(groupName: 'Violine 1'),
      _clara.copyWith(groupName: 'Violine 2'),
    ];

    testWidgets('by instrument from the start, by Register when chosen', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo(), people: people, groups: groups));
      await _settle(tester);
      expect(find.textContaining('VIOLINE 1'), findsOneWidget);
      expect(find.textContaining('VIOLINE 2'), findsOneWidget);
      expect(find.textContaining('STREICHER'), findsNothing);
      expect(find.byKey(const Key('rd-members-by-category-chip')), findsNothing);

      await tester.tap(find.byKey(const Key('rd-members-filter')));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('rd-members-split')));
      await _settle(tester);
      await tester.tap(find.text('Register').last);
      await _settle(tester);
      await _sheetScrollTo(tester, find.byKey(const Key('rd-members-filter-show')));
      await tester.tap(find.byKey(const Key('rd-members-filter-show')));
      await _settle(tester);
      expect(find.textContaining('STREICHER'), findsOneWidget);
      expect(find.textContaining('VIOLINE 2'), findsNothing);

      // The chip leads back to the instruments.
      final chip = tester.widget<RdRemovableChip>(find.byKey(const Key('rd-members-by-category-chip')));
      chip.onRemove();
      await _settle(tester);
      expect(find.textContaining('VIOLINE 2'), findsOneWidget);
    });

    testWidgets('read-only list: by instrument, the search still finds the Register', (tester) async {
      await tester.pumpWidget(_membersApp(Role.player, _repo(), people: people, groups: groups));
      await _settle(tester);
      expect(find.textContaining('VIOLINE 2'), findsOneWidget);
      expect(find.textContaining('STREICHER'), findsNothing);
      await tester.enterText(find.byType(TextField), 'streich');
      await _settle(tester);
      expect(find.text('Anna Berg'), findsOneWidget);
      expect(find.text('Clara Dorn'), findsOneWidget);
    });
  });

  group('helpers', () {
    test('rdShownRate: 0 % of somebody who joined after the last counted Termin is "neu"', () {
      final last = DateTime(2026, 11, 10);
      final fresh = _person(1, 'Neu', 'Hier', 1).copyWith(joined: '2026-11-12');
      final old = _person(2, 'Lange', 'Dabei', 1).copyWith(joined: '2026-01-05');
      expect(rdShownRate(fresh, 0, lastCounted: last, seasonRate: true), (percent: null, isNew: true));
      expect(rdShownRate(old, 0, lastCounted: last, seasonRate: true), (percent: 0, isNew: false));
      // A real rate and an own period stay as they are.
      expect(rdShownRate(fresh, 50, lastCounted: last, seasonRate: true), (percent: 50, isNew: false));
      expect(rdShownRate(fresh, 0, lastCounted: last, seasonRate: false), (percent: 0, isNew: false));
    });

    test('search matches name parts, group and register', () {
      expect(rdPersonMatches(_clara, 'clara d'), isTrue);
      expect(rdPersonMatches(_clara, 'flö'), isTrue);
      expect(rdPersonMatches(_clara, 'holz', register: 'Holz'), isTrue);
      expect(rdPersonMatches(_clara, 'anna'), isFalse);
      expect(rdPersonMatches(_clara, '  '), isTrue);
    });

    test('days to the next birthday', () {
      final now = DateTime(2026, 10, 29);
      expect(rdDaysToBirthday('1990-10-29', now: now), 0);
      expect(rdDaysToBirthday('2001-10-30', now: now), 1);
      expect(rdDaysToBirthday('2001-10-28', now: now), 364);
      expect(rdDaysToBirthday(null, now: now), isNull);
    });

    test('current absence: running first, else the next within a week', () {
      final now = DateTime(2026, 10, 29);
      const running = PlayerAbsence(personId: 1, fromDate: '2026-10-27', untilDate: '2026-10-30');
      const soon = PlayerAbsence(personId: 1, fromDate: '2026-11-02', untilDate: '2026-11-04');
      const later = PlayerAbsence(personId: 1, fromDate: '2026-12-01', untilDate: '2026-12-04');
      const other = PlayerAbsence(personId: 2, fromDate: '2026-10-27', untilDate: '2026-10-30');
      expect(rdCurrentAbsence([soon, running], 1, now: now), running);
      expect(rdCurrentAbsence([later, soon], 1, now: now), soon);
      expect(rdCurrentAbsence([later, other], 1, now: now), isNull);
    });

    test('last statuses oldest first, rows without status skipped', () {
      final statuses = rdLastStatuses([
        {'status': 1},
        {'status': null},
        {'status': 2},
        {'status': 4},
      ], count: 2);
      expect(statuses, [AttendanceStatus.excused, AttendanceStatus.present]);
    });
  });

  group('RedesignRoutes Mitglieder', () {
    test('only roles with the old people tab', () {
      for (final role in [Role.admin, Role.responsible, Role.viewer]) {
        expect(RedesignRoutes.roleRedirect('/mitglieder', role), isNull, reason: role.name);
        expect(RedesignRoutes.roleRedirect('/mitglieder/3', role), isNull, reason: role.name);
      }
      for (final role in Role.values.where((r) => !r.canSeePeopleTab)) {
        expect(RedesignRoutes.roleRedirect('/mitglieder', role), '/heute', reason: role.name);
        expect(RedesignRoutes.roleRedirect('/mitglieder/3', role), '/heute', reason: role.name);
      }
      expect(RedesignRoutes.person(3), '/mitglieder/3');
      expect(RedesignRoutes.isRedesignRoute('/mitglieder/3'), isTrue);
    });

    test('"Neue Person" and "Person bearbeiten" only for Admins and Verantwortliche', () {
      for (final role in [Role.admin, Role.responsible]) {
        expect(RedesignRoutes.roleRedirect(RedesignRoutes.personNew, role), isNull, reason: role.name);
        expect(RedesignRoutes.roleRedirect(RedesignRoutes.personEdit(3), role), isNull, reason: role.name);
      }
      for (final role in Role.values.where((r) => r.canSeePeopleTab && !r.isAdmin && !r.isResponsible)) {
        expect(RedesignRoutes.roleRedirect(RedesignRoutes.personNew, role), '/mitglieder', reason: role.name);
        expect(RedesignRoutes.roleRedirect(RedesignRoutes.personEdit(3), role), '/mitglieder/3', reason: role.name);
        expect(RedesignRoutes.roleRedirect(RedesignRoutes.personHistory(3), role), isNull, reason: role.name);
        // Archiv and "Anfrage prüfen" under Mitglieder: leads only.
        expect(RedesignRoutes.roleRedirect(RedesignRoutes.membersArchive, role), '/mitglieder', reason: role.name);
        expect(RedesignRoutes.roleRedirect(RedesignRoutes.membersReview(3), role), '/mitglieder', reason: role.name);
      }
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.membersArchive, Role.admin), isNull);
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.membersReview(3), Role.responsible), isNull);
    });
  });

  group('RdMembersPage', () {
    testWidgets('Aktiv: sections with Ø, leader, birthday, absence, low percent', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);

      expect(find.text('Aktiv · 3'), findsOneWidget);
      expect(find.text('Pausiert · 1'), findsOneWidget);
      expect(find.text('Wartet · 1'), findsOneWidget);
      expect(find.text('VIOLINE · 2'), findsOneWidget);
      expect(find.text('Ø 65 %'), findsOneWidget);
      expect(find.text('FLÖTE · 1'), findsOneWidget);
      expect(find.text('SF'), findsOneWidget);
      expect(find.byTooltip('Stimmführung'), findsOneWidget);
      expect(find.text('Geburtstag heute'), findsOneWidget);
      expect(find.textContaining('abwesend bis'), findsOneWidget);
      expect(find.text('40 %'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.text('Dora Ernst'), findsNothing);
      // Leader first in the section.
      expect(tester.getTopLeft(find.text('Anna Berg')).dy, lessThan(tester.getTopLeft(find.text('Ben Clas')).dy));
    });

    testWidgets('"Problemfälle" narrows Aktiv to the critical members (UX D3)', (tester) async {
      await tester.pumpWidget(_membersApp(
        Role.admin,
        _repo(),
        people: [_anna, _ben.copyWith(isCritical: true), _clara, _dora],
      ));
      await _settle(tester);
      expect(find.text('Problemfälle · 1'), findsOneWidget);
      expect(find.text('Anna Berg'), findsOneWidget);

      await tester.tap(find.text('Problemfälle · 1'));
      await _settle(tester);
      expect(find.text('Ben Clas'), findsOneWidget);
      expect(find.text('Anna Berg'), findsNothing);
      expect(find.text('Clara Dorn'), findsNothing);
      expect(find.text('Filter · 1'), findsOneWidget);

      // The active filter chip removes it again.
      await tester.tap(find.text('Problemfälle'));
      await _settle(tester);
      expect(find.text('Anna Berg'), findsOneWidget);
    });

    testWidgets('narrow phone: the chips stay in their own space beside "Filter"', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_membersApp(
        Role.admin,
        _repo(),
        people: [_ben.copyWith(isCritical: true), _clara],
      ));
      await _settle(tester);
      // A sort chip plus "Problemfälle · 1" is wider than the row.
      ProviderScope.containerOf(tester.element(find.byType(RdMembersPage)))
          .read(rdMembersListFilterProvider.notifier)
          .state = const RdMembersListFilter(sort: RdMembersSort.nextBirthday);
      await _settle(tester);

      final chip = find.text('Problemfälle · 1');
      final scroller = find.ancestor(of: chip, matching: find.byType(RdChipScroller));
      final view = tester.widget<SingleChildScrollView>(
        find.descendant(of: scroller, matching: find.byType(SingleChildScrollView)),
      );
      expect(view.clipBehavior, isNot(Clip.none));
      final filterLeft = tester.getRect(find.byKey(const Key('rd-members-filter'))).left;
      expect(tester.getRect(chip).right, greaterThan(filterLeft), reason: 'the chips do not fit');
      expect(tester.getRect(scroller).right, lessThanOrEqualTo(filterLeft));
    });

    testWidgets('"Problemfälle" from Heute stays on even when nobody active is critical', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo(), criticalOnly: true));
      await _settle(tester);
      expect(find.text('Problemfälle'), findsOneWidget);
      expect(find.text('Anna Berg'), findsNothing);
      await tester.tap(find.text('Problemfälle'));
      await _settle(tester);
      expect(find.text('Anna Berg'), findsOneWidget);
      expect(find.textContaining('Problemfälle'), findsNothing);
    });

    testWidgets('Anwesenheit zählen: period changes the percentages, chip resets it', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      expect(find.text('90 %'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rd-members-filter')));
      await _settle(tester);
      await _sheetScrollTo(tester, find.byKey(const Key('rd-members-rate-type')));
      expect(find.text('ANWESENHEIT ZÄHLEN'), findsOneWidget);
      expect(find.text('Alle, die zählen'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rd-members-rate-thisYear')));
      await _settle(tester);
      await _sheetScrollTo(tester, find.byKey(const Key('rd-members-filter-show')));
      await tester.tap(find.byKey(const Key('rd-members-filter-show')));
      await _settle(tester);

      expect(find.text('Quote: Dieses Jahr'), findsOneWidget);
      expect(find.text('55 %'), findsOneWidget);
      expect(find.text('90 %'), findsNothing);
      // No Termine in the period: no number instead of 0 %.
      expect(find.text('70 %'), findsNothing);
      // It is not a filter of persons: the count stays.
      expect(find.text('Filter'), findsOneWidget);

      await tester.tap(find.text('Quote: Dieses Jahr'));
      await _settle(tester);
      expect(find.text('Quote: Dieses Jahr'), findsNothing);
      expect(find.text('90 %'), findsOneWidget);
    });

    testWidgets('Filter: by group and sorted by first name, chips remove them', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('rd-members-filter')));
      await _settle(tester);
      expect(find.text('Sortieren & Filtern'), findsOneWidget);
      await _sheetScrollTo(tester, find.widgetWithText(RdChoiceChip, 'Violine'));
      await tester.tap(find.widgetWithText(RdChoiceChip, 'Violine'));
      await _settle(tester);
      await _sheetScrollTo(tester, find.byKey(const Key('rd-members-filter-show')));
      expect(find.text('2 Personen anzeigen'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rd-members-filter-show')));
      await _settle(tester);

      expect(find.text('Filter · 1'), findsOneWidget);
      expect(find.text('Clara Dorn'), findsNothing);
      expect(find.text('Anna Berg'), findsOneWidget);
      expect(find.text('Aktiv · 2'), findsOneWidget);

      // Sorted by first name: one list without register headers.
      final container = ProviderScope.containerOf(tester.element(find.byType(RdMembersPage)));
      container.read(rdMembersListFilterProvider.notifier).state =
          const RdMembersListFilter(sort: RdMembersSort.firstName);
      await _settle(tester);
      expect(find.text('VIOLINE · 2'), findsNothing);
      expect(find.text('Clara Dorn'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Ben Clas')).dy, lessThan(tester.getTopLeft(find.text('Clara Dorn')).dy));

      await tester.tap(find.text('Vorname'));
      await _settle(tester);
      expect(find.text('VIOLINE · 2'), findsOneWidget);
    });

    testWidgets('"In der Liste anzeigen" shows chosen extra fields in the rows', (tester) async {
      await tester.pumpWidget(_membersApp(
        Role.admin,
        _repo(),
        people: [
          _anna,
          _ben.copyWith(additionalFields: {'chor': 'Nord', 'notiz': 'Fährt mit'}),
          _clara.copyWith(additionalFields: {'chor': 'Süd'}),
        ],
        extraFields: const [
          ExtraField(id: 'chor', name: 'Chor', type: 'select', options: ['Nord', 'Süd']),
          ExtraField(id: 'notiz', name: 'Notiz', type: 'text', displayMode: 'underneath'),
          ExtraField(id: 'start', name: 'Start', type: 'date'),
        ],
      ));
      await _settle(tester);
      // Nothing shown until chosen.
      expect(find.widgetWithText(RdPill, 'Nord'), findsNothing);
      expect(find.text('Notiz: Fährt mit'), findsNothing);

      await tester.tap(find.byKey(const Key('rd-members-filter')));
      await _settle(tester);
      final shownChips = find.byKey(const Key('rd-members-shown-fields'));
      await _sheetScrollTo(tester, find.text('IN DER LISTE ANZEIGEN'));
      await _sheetScrollTo(tester, shownChips);
      // No date fields (old list).
      expect(find.descendant(of: shownChips, matching: find.text('Start')), findsNothing);
      await _tapVisible(tester, find.descendant(of: shownChips, matching: find.text('Chor')));
      await _settle(tester);
      await _tapVisible(tester, find.descendant(of: shownChips, matching: find.text('Notiz')));
      await _settle(tester);
      await _sheetScrollTo(tester, find.byKey(const Key('rd-members-filter-show')));
      await tester.tap(find.byKey(const Key('rd-members-filter-show')));
      await _settle(tester);

      // Showing is no filter: everybody stays.
      expect(find.text('Filter'), findsOneWidget);
      expect(find.text('Aktiv · 3'), findsOneWidget);
      // Chips below the name, "Unter dem Namen" as an own line.
      expect(find.widgetWithText(RdPill, 'Nord'), findsOneWidget);
      expect(find.widgetWithText(RdPill, 'Süd'), findsOneWidget);
      expect(find.text('Notiz: Fährt mit'), findsOneWidget);
      expect(
        tester.getTopLeft(find.widgetWithText(RdPill, 'Nord')).dy,
        greaterThan(tester.getTopLeft(find.text('Ben Clas')).dy),
      );

      // "Zurücksetzen" hides them again.
      await tester.tap(find.byKey(const Key('rd-members-filter')));
      await _settle(tester);
      await tester.tap(find.text('Zurücksetzen'));
      await _settle(tester);
      await _sheetScrollTo(tester, find.byKey(const Key('rd-members-filter-show')));
      await tester.tap(find.byKey(const Key('rd-members-filter-show')));
      await _settle(tester);
      expect(find.widgetWithText(RdPill, 'Nord'), findsNothing);
      expect(find.text('Notiz: Fährt mit'), findsNothing);
    });

    testWidgets('"In der Liste anzeigen" also shows details of the old eye menu', (tester) async {
      await tester.pumpWidget(_membersApp(
        Role.admin,
        _repo(),
        people: [
          _anna,
          _ben.copyWith(notes: 'Kommt mit dem Bus', isCritical: true, birthday: '1990-05-17'),
          _clara,
        ],
      ));
      await _settle(tester);
      expect(find.text('Kommt mit dem Bus'), findsNothing);
      expect(find.widgetWithText(RdPill, 'Problemfall'), findsNothing);

      await tester.tap(find.byKey(const Key('rd-members-filter')));
      await _settle(tester);
      final shownChips = find.byKey(const Key('rd-members-shown-fields'));
      await _sheetScrollTo(tester, shownChips);
      // Choir, teacher and VoS details only where the group has them.
      expect(find.descendant(of: shownChips, matching: find.text('Instrumente')), findsNothing);
      expect(find.descendant(of: shownChips, matching: find.text('Lehrer')), findsNothing);
      expect(find.descendant(of: shownChips, matching: find.text('Prüfling')), findsNothing);
      for (final label in ['Geburtsdatum', 'Notizen', 'Problemfälle']) {
        await _tapVisible(tester, find.descendant(of: shownChips, matching: find.text(label)));
        await _settle(tester);
      }
      await _sheetScrollTo(tester, find.byKey(const Key('rd-members-filter-show')));
      await tester.tap(find.byKey(const Key('rd-members-filter-show')));
      await _settle(tester);

      expect(find.text('Filter'), findsOneWidget);
      expect(find.text('Kommt mit dem Bus'), findsOneWidget);
      expect(find.widgetWithText(RdPill, 'Problemfall'), findsOneWidget);
      expect(find.textContaining('17.05.1990 ('), findsOneWidget);
    });

    testWidgets('"+" offers Einladen; off without a sign-up link (UX D1)', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      // One "+" for anlegen and einladen, no second button in the header.
      expect(find.text('Einladen'), findsNothing);
      await tester.tap(find.byKey(const Key('rd-members-fab')));
      await _settle(tester);
      await tester.tap(find.text('Einladen'));
      await _settle(tester);
      expect(find.text('Mitglieder einladen'), findsOneWidget);
      expect(find.text('Die Anmeldung per Link ist für diese Gruppe aus.'), findsOneWidget);
      expect(find.text('In den Einstellungen einschalten'), findsOneWidget);
    });

    testWidgets('Beobachter cannot invite', (tester) async {
      await tester.pumpWidget(_membersApp(Role.viewer, _repo()));
      await _settle(tester);
      expect(find.byKey(const Key('rd-members-fab')), findsNothing);
    });

    testWidgets('no "Problemfälle" chip without critical members', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      expect(find.textContaining('Problemfälle'), findsNothing);
    });

    testWidgets('Pausiert lists paused persons with their end date', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      await tester.tap(find.text('Pausiert · 1'));
      await _settle(tester);
      expect(find.text('Dora Ernst'), findsOneWidget);
      expect(find.textContaining('pausiert bis'), findsOneWidget);
      expect(find.text('Anna Berg'), findsNothing);
    });

    testWidgets('swiping the list switches Aktiv and Pausiert', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      await tester.timedDrag(find.text('Ben Clas'), const Offset(-250, 0), const Duration(milliseconds: 600));
      await _settle(tester);
      expect(find.text('Dora Ernst'), findsOneWidget);
      expect(find.text('Ben Clas'), findsNothing);
      await tester.timedDrag(find.text('Dora Ernst'), const Offset(250, 0), const Duration(milliseconds: 600));
      await _settle(tester);
      expect(find.text('Ben Clas'), findsOneWidget);
    });

    testWidgets('search filters by group and shows a hint without match', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      await tester.enterText(find.byType(TextField), 'flö');
      await _settle(tester);
      expect(find.text('Clara Dorn'), findsOneWidget);
      expect(find.text('Anna Berg'), findsNothing);
      await tester.enterText(find.byType(TextField), 'zzz');
      await _settle(tester);
      expect(find.text('Niemand passt zur Suche.'), findsOneWidget);
    });

    testWidgets('a row opens the new person page', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      await tester.tap(find.text('Ben Clas'));
      await _settle(tester);
      expect(find.text('page person 2'), findsOneWidget);
    });

    testWidgets('Wartet opens the old page to review and approve', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      await tester.tap(find.text('Wartet · 1'));
      await _settle(tester);
      expect(find.text('Tippe auf eine Person, um sie zu prüfen und freizugeben.'), findsOneWidget);
      expect(find.textContaining('emil@example.org'), findsOneWidget);
      await tester.tap(find.text('Emil Funk'));
      await _settle(tester);
      expect(find.text('page review 5'), findsOneWidget);
    });

    testWidgets('Aktiv names the waiting request and opens Wartet', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      expect(find.text('1 neue Anmeldung'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rd-members-pending-row')));
      await _settle(tester);
      expect(find.text('Emil Funk'), findsOneWidget);
      expect(find.text('1 neue Anmeldung'), findsNothing);
    });

    testWidgets('admin lifts expired pauses on open and may add persons', (tester) async {
      final repo = _repo();
      await tester.pumpWidget(_membersApp(Role.admin, repo));
      await _settle(tester);
      verify(() => repo.checkAndUnpausePlayers()).called(1);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      // Auswertung and the other member tools sit behind "•••" (no "Mehrere auswählen": long-press starts selection).
      await tester.tap(find.byKey(const Key('rd-members-more')));
      await _settle(tester);
      for (final label in ['Auswertung', 'Instrumente', 'Problemfälle', 'Archiv', 'Export']) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(find.text('Mehrere auswählen'), findsNothing);
    });

    testWidgets('long-press starts multiselect with section checkboxes and light bottom bar', (tester) async {
      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);
      await tester.longPress(find.text('Anna Berg'));
      await _settle(tester);
      // One action at a time: no "+", no Wartet while selecting.
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('Wartet · 1'), findsNothing);
      expect(find.byKey(const Key('rd-members-bulk-bar')), findsOneWidget);
      expect(find.text('1 gewählt'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      // No org -> Archivieren carries label and Übertragen is hidden.
      expect(find.text('Archivieren'), findsOneWidget);
      expect(find.byKey(const Key('rd-members-bulk-transfer')), findsNothing);

      // Section checkbox toggles all members in Violine.
      await tester.tap(find.byKey(const Key('rd-members-section-check-Violine')));
      await tester.pump();
      expect(find.text('2 gewählt'), findsOneWidget);
      expect(find.text('2/2'), findsOneWidget);

      // Overflow menu offers Instrument ändern & Feld setzen (no Pausieren).
      await tester.tap(find.byKey(const Key('rd-members-bulk-more')));
      await _settle(tester);
      expect(find.text('Instrument ändern'), findsOneWidget);
      expect(find.text('Feld setzen'), findsOneWidget);
      expect(find.text('Pausieren'), findsNothing);
      // Dismiss action sheet by tapping barrier.
      await tester.tapAt(const Offset(10, 10));
      await _settle(tester);

      // Unticking the last selected section automatically exits selection mode.
      await tester.tap(find.byKey(const Key('rd-members-section-check-Violine')));
      await _settle(tester);
      expect(find.byKey(const Key('rd-members-bulk-bar')), findsNothing);
      expect(find.byKey(const Key('rd-members-select-done')), findsNothing);
      expect(find.byType(FloatingActionButton), findsOneWidget);

      // Re-enter via long-press, then untick single row -> auto-exits too.
      await tester.longPress(find.text('Anna Berg'));
      await _settle(tester);
      expect(find.byKey(const Key('rd-members-bulk-bar')), findsOneWidget);
      await tester.tap(find.text('Anna Berg'));
      await _settle(tester);
      expect(find.byKey(const Key('rd-members-bulk-bar')), findsNothing);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('multiselect enter/exit causes zero horizontal or vertical layout shift', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_membersApp(Role.admin, _repo()));
      await _settle(tester);

      final violineBefore = tester.getRect(find.text('VIOLINE · 2'));
      final floeteBefore = tester.getRect(find.text('FLÖTE · 1'));
      final annaBefore = tester.getRect(find.text('Anna Berg'));
      final benBefore = tester.getRect(find.text('Ben Clas'));
      final claraBefore = tester.getRect(find.text('Clara Dorn'));

      await tester.longPress(find.text('Anna Berg'));
      await _settle(tester);

      expect(tester.getRect(find.text('VIOLINE · 2')).top, violineBefore.top);
      expect(tester.getRect(find.text('FLÖTE · 1')).top, floeteBefore.top);
      expect(tester.getRect(find.text('Anna Berg')), annaBefore);
      expect(tester.getRect(find.text('Ben Clas')), benBefore);
      expect(tester.getRect(find.text('Clara Dorn')), claraBefore);

      // Unticking the last selected person auto-exits with zero shift.
      await tester.tap(find.text('Anna Berg'));
      await _settle(tester);

      expect(tester.getRect(find.text('VIOLINE · 2')), violineBefore);
      expect(tester.getRect(find.text('FLÖTE · 1')), floeteBefore);
      expect(tester.getRect(find.text('Anna Berg')), annaBefore);
      expect(tester.getRect(find.text('Ben Clas')), benBefore);
      expect(tester.getRect(find.text('Clara Dorn')), claraBefore);
    });

    testWidgets('multiselect Übertragen navigates to handover with selected member IDs', (tester) async {
      Object? pushedExtra;
      await tester.pumpWidget(
        _membersApp(
          Role.admin,
          _repo(),
          linkedTenants: [TestFactories.createTenant(id: 99, shortName: 'JO', longName: 'Jugendorchester')],
          onHandoverPush: (extra) => pushedExtra = extra,
        ),
      );
      await _settle(tester);
      await tester.longPress(find.text('Anna Berg'));
      await _settle(tester);

      expect(find.byKey(const Key('rd-members-bulk-transfer')), findsOneWidget);
      expect(find.text('Übertragen'), findsOneWidget);

      await tester.tap(find.byKey(const Key('rd-members-bulk-transfer')));
      await _settle(tester);

      expect(find.textContaining('page handover mitglieder'), findsOneWidget);
      expect(pushedExtra, [1]);
    });

    testWidgets('Beobachter reads only: no add, no Auswertung, no Wartet', (tester) async {
      final repo = _repo();
      await tester.pumpWidget(_membersApp(Role.viewer, repo));
      await _settle(tester);
      verifyNever(() => repo.checkAndUnpausePlayers());
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byKey(const Key('rd-members-more')), findsNothing);
      expect(find.text('Wartet · 1'), findsNothing);
      expect(find.text('Anna Berg'), findsOneWidget);
    });
  });

  group('RdPersonPage', () {
    final anna = _anna.copyWith(phone: '+49 151 2345678', notes: 'Spielt auch Bratsche');

    testWidgets('attendance, last Termine, contact and info', (tester) async {
      await tester.pumpWidget(_personApp(Role.admin, _repo(), person: anna));
      await _settle(tester);

      expect(find.text('Anna Berg'), findsOneWidget);
      expect(find.text('Violine · Stimmführung · seit 2020'), findsOneWidget);
      expect(find.text('Anrufen'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('E-Mail'), findsOneWidget);
      expect(find.text('80 %'), findsOneWidget);
      expect(find.text('8 von 10 Terminen'), findsOneWidget);
      expect(find.text('Letzte 3 Termine, neuester rechts'), findsOneWidget);
      // Newest right: late (oldest) left of present (newest).
      final late = tester.getCenter(find.byTooltip(AttendanceStatus.late.label));
      final present = tester.getCenter(find.byTooltip(AttendanceStatus.present.label));
      expect(late.dx, lessThan(present.dx));
      expect(find.text('Gesamt'), findsOneWidget);

      await tester.ensureVisible(find.text('Spielt auch Bratsche'));
      expect(find.text('Geburtstag'), findsOneWidget);
      expect(find.textContaining('heute'), findsWidgets);
      expect(find.text('Dabei seit'), findsOneWidget);
      expect(find.text('Notiz'), findsOneWidget);
    });

    testWidgets('Historie shows the own entries without Termine, the rest behind a toggle', (tester) async {
      final own = [
        for (var i = 1; i <= 7; i++) {'date': _day(-i * 10), 'type': PlayerHistoryType.paused.value, 'text': 'Grund $i'},
      ];
      await tester.pumpWidget(_personApp(Role.admin, _repo(), person: anna, ownHistory: own));
      await _settle(tester);
      await tester.ensureVisible(find.byKey(const Key('rd-person-history')));
      expect(find.text('HISTORIE'), findsOneWidget);
      // Newest first, five at first; the Termine stay in the Verlauf.
      expect(find.text('Pausiert: Grund 1'), findsOneWidget);
      expect(find.text('Pausiert: Grund 5'), findsOneWidget);
      expect(find.text('Pausiert: Grund 6'), findsNothing);
      expect(find.text('Probe'), findsNothing);
      await _tapVisible(tester, find.text('Alle 7 Einträge zeigen'));
      await _settle(tester);
      expect(find.text('Pausiert: Grund 7'), findsOneWidget);
      expect(find.text('Weniger zeigen'), findsOneWidget);
    });

    testWidgets('Historie without own entries says so', (tester) async {
      await tester.pumpWidget(_personApp(Role.admin, _repo(), person: anna));
      await _settle(tester);
      await tester.ensureVisible(find.byKey(const Key('rd-person-history')));
      expect(find.text('HISTORIE'), findsOneWidget);
      expect(find.text('Noch keine Einträge.'), findsOneWidget);
    });

    testWidgets('admin: ••• holds Pausieren and Austritt, Bearbeiten opens the edit page', (tester) async {
      await tester.pumpWidget(_personApp(Role.admin, _repo(), person: anna));
      await _settle(tester);
      // No buttons at the end of the page any more.
      expect(find.text('Pausieren'), findsNothing);
      await tester.tap(find.byKey(const Key('rd-person-menu')));
      await _settle(tester);
      expect(find.text('Pausieren'), findsOneWidget);
      expect(find.text('Austritt eintragen'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await _settle(tester);
      await _tapVisible(tester, find.text('Bearbeiten'));
      await _settle(tester);
      expect(find.text('page edit 1'), findsOneWidget);
    });

    testWidgets('Beobachter sees no edit actions', (tester) async {
      await tester.pumpWidget(_personApp(Role.viewer, _repo(), person: anna));
      await _settle(tester);
      expect(find.text('Bearbeiten'), findsNothing);
      // The internal note stays with Admins and Verantwortliche.
      expect(find.text('Notiz'), findsNothing);
      expect(find.text('Spielt auch Bratsche'), findsNothing);
      expect(find.byKey(const Key('rd-person-menu')), findsNothing);
    });

    testWidgets('paused person: Wieder aktiv unpauses via the tenant repository', (tester) async {
      final repo = _repo();
      final paused = _dora.copyWith(id: 1);
      await tester.pumpWidget(_personApp(Role.admin, repo, person: paused));
      await _settle(tester);
      expect(find.text('Pausiert'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rd-person-menu')));
      await _settle(tester);
      await tester.tap(find.text('Wieder aktiv'));
      await _settle(tester);
      verify(() => repo.unpausePlayer(paused, historyText: any(named: 'historyText'))).called(1);
    });

    testWidgets('Austritt eintragen asks for date and reason, then archives and goes back', (tester) async {
      final repo = _repo();
      when(() => repo.getPlayerById(any())).thenAnswer((_) async => anna);
      await tester.pumpWidget(_personApp(Role.admin, repo, person: anna));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('rd-person-menu')));
      await _settle(tester);
      await tester.tap(find.text('Austritt eintragen'));
      await _settle(tester);
      expect(find.text('Austritt von Anna Berg eintragen'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('rd-archive-reason')), 'Umzug');
      await tester.tap(find.byKey(const Key('rd-archive-submit')));
      await _settle(tester);
      final captured = verify(() => repo.archivePlayer(anna, captureAny(), 'Umzug')).captured;
      expect((captured.single as String).substring(0, 10), _day(0));
      expect(find.text('page members'), findsOneWidget);
    });

    testWidgets('archived person: Ausgetreten on top, Wiederherstellen as main action, Angaben to read', (tester) async {
      final left = anna.copyWith(
        left: '2026-11-08T00:00:00.000',
        history: const [PlayerHistoryEntry(date: '2026-11-08', text: 'Umzug', type: 8)],
      );
      await tester.pumpWidget(_personApp(Role.admin, _repo(), person: left));
      await _settle(tester);
      expect(find.byKey(const Key('rd-person-left')), findsOneWidget);
      expect(find.text('Umzug'), findsOneWidget);
      expect(find.byKey(const Key('rd-person-restore')), findsOneWidget);
      expect(find.text('8 von 10 Terminen'), findsOneWidget);
      await tester.ensureVisible(find.text('Spielt auch Bratsche'));
      expect(find.text('ANGABEN'), findsOneWidget);
      expect(find.text('Bearbeiten'), findsNothing);
      expect(find.text('Pausieren'), findsNothing);
      expect(find.text('Archivieren'), findsNothing);
    });

    testWidgets('archived person: Beobachter sees no reason and no Wiederherstellen', (tester) async {
      final left = anna.copyWith(
        left: '2026-11-08T00:00:00.000',
        history: const [PlayerHistoryEntry(date: '2026-11-08', text: 'Umzug', type: 8)],
      );
      await tester.pumpWidget(_personApp(Role.viewer, _repo(), person: left));
      await _settle(tester);
      expect(find.byKey(const Key('rd-person-left')), findsOneWidget);
      expect(find.text('Umzug'), findsNothing);
      expect(find.byKey(const Key('rd-person-restore')), findsNothing);
    });

    testWidgets('pending person: review on the old page, no attendance', (tester) async {
      await tester.pumpWidget(_personApp(Role.admin, _repo(), person: _emil.copyWith(id: 1)));
      await _settle(tester);
      expect(find.text('Wartet auf Freigabe.'), findsOneWidget);
      expect(find.text('8 von 10 Terminen'), findsNothing);
      expect(find.text('Pausieren'), findsNothing);
      await tester.tap(find.text('Prüfen und freigeben'));
      await _settle(tester);
      expect(find.text('page review 1'), findsOneWidget);
    });

    testWidgets('unknown person shows a hint', (tester) async {
      await tester.pumpWidget(_personApp(Role.admin, _repo(), person: null, id: 99));
      await _settle(tester);
      expect(find.text('Diese Person gibt es hier nicht mehr.'), findsOneWidget);
    });
  });

  group('split view (tablet, desktop)', () {
    test('from 1024 pt wide (iPad landscape), with a narrower list below 1100', () {
      expect(rdSplitBreakpoint, 1024);
      expect(rdSplitListWidthFor(1024), lessThan(rdSplitListWidthFor(1100)));
    });

    testWidgets('list stays, the person opens on the right and replaces the last one', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_splitApp(_repo()));
      await _settle(tester);
      expect(find.text('Wähle links eine Person aus.'), findsOneWidget);

      await tester.tap(find.text('Anna Berg'));
      await _settle(tester);
      expect(find.text('detail 1'), findsOneWidget);
      expect(find.text('Ben Clas'), findsOneWidget);
      bool selected(String name) => tester
          .widgetList<Semantics>(find.ancestor(of: find.text(name), matching: find.byType(Semantics)))
          .any((w) => w.properties.selected == true);
      expect(selected('Anna Berg'), isTrue);
      expect(selected('Ben Clas'), isFalse);

      await tester.tap(find.text('Ben Clas'));
      await _settle(tester);
      expect(find.text('detail 2'), findsOneWidget);
      expect(find.text('detail 1'), findsNothing);

      // Replaced, not stacked: back leads to the list, not to Anna.
      GoRouter.of(tester.element(find.text('detail 2'))).pop();
      await _settle(tester);
      expect(find.text('Wähle links eine Person aus.'), findsOneWidget);
    });

    testWidgets('the person page has no back link on the right', (tester) async {
      await tester.pumpWidget(_personApp(Role.admin, _repo(), person: _anna, split: true));
      await _settle(tester);
      expect(find.text('Anna Berg'), findsOneWidget);
      expect(find.bySemanticsLabel('Mitglieder'), findsNothing);
    });

    test('the router uses the split for Termine, Mitglieder and Werke', () {
      final router = readDartLibrary('lib/core/router/app_router.dart');
      expect(RegExp('RdSplitView\\(').allMatches(router).length, 5);
      // Termine: the next Termin is open next to the list.
      expect(router, contains('RdEventsSplitHome()'));
      expect(router, contains("ValueKey('rd-events-split')"));
      expect(router, contains("ValueKey('rd-members-split')"));
      expect(router, contains("ValueKey('rd-works-split')"));
    });
  });

  group('security (source)', () {
    final members = readDartLibrary('lib/features/people/presentation/pages/members_page.dart');
    final person = readDartLibrary('lib/features/people/presentation/pages/person_page.dart');

    test('no direct Supabase access in the new pages', () {
      for (final src in [members, person]) {
        expect(src, isNot(contains('supabase')));
        expect(src, isNot(contains('.from(')));
      }
    });

    test('writes only through the tenant repository', () {
      for (final src in [members, person]) {
        expect(src, isNot(contains('playerRepositoryProvider')));
      }
      final lifecycle = readDartLibrary('lib/features/people/presentation/widgets/members/person_lifecycle.dart');
      expect(lifecycle, contains('ref.read(playerRepositoryWithTenantProvider)'));
      expect(lifecycle, contains('repo.archivePlayer('));
      expect(lifecycle, contains('repo.unpausePlayer('));
    });

    test('router: Mitglieder routes and tab', () {
      final router = readDartLibrary('lib/core/router/app_router.dart');
      expect(router, contains("name: 'redesignMembers'"));
      expect(router, contains("name: 'redesignPerson'"));
    });
  });
}
