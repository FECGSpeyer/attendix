import 'dart:ui' show SemanticsAction;

import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/dashboard_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/message_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/providers/role_permission_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/signout_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/features/people/data/providers/parents_providers.dart';
import 'package:attendix/features/attendance/data/providers/events_providers.dart';
import 'package:attendix/features/today/data/providers/today_providers.dart';
import 'package:attendix/features/today/presentation/pages/today_page.dart';
import 'package:attendix/shared/shell/app_shell.dart';
import 'package:attendix/shared/widgets/components/components.dart' show RdOutlineButton, RdPrimaryButton;
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../factories/test_factories.dart';

class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(super.ref) {
    state = TestFactories.createTenant(
      id: 7,
      shortName: 'SO',
      longName: 'Stadtorchester',
      showMembersList: true,
    );
  }
}

String _day(int offset) {
  final d = DateTime.now().add(Duration(days: offset));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

CrossTenantPersonAttendance _own(String id, int dayOffset, AttendanceStatus status) =>
    CrossTenantPersonAttendance(
      id: id,
      attendanceId: int.parse(id),
      status: status,
      date: _day(dayOffset),
      typeInfo: 'Probe $id',
      startTime: '23:30',
      endTime: '23:50',
      place: 'Probenraum',
      tenantId: 7,
      tenantName: 'SO',
      tenantColor: 'primary',
    );

Widget _app(Role role, {RdFarbwelt world = RdFarbwelt.petrol, List<Override> extra = const [], Key? key}) {
  final router = GoRouter(
    initialLocation: '/heute',
    routes: [
      ShellRoute(
        builder: (context, state, child) => RdShell(child: child),
        routes: [
          GoRoute(path: '/heute', builder: (_, __) => const RdTodayPage()),
          GoRoute(
            path: '/termine/:id',
            builder: (_, state) => Scaffold(body: Text('page termin ${state.uri}')),
          ),
          for (final path in ['/attendance', '/signout', '/people', '/mitglieder', '/members', '/songs-tab', '/werke', '/ich'])
            GoRoute(path: path, builder: (_, __) => Scaffold(body: Text('page $path'))),
        ],
      ),
    ],
  );
  return ProviderScope(
    key: key,
    overrides: [
      initialRedesignSettingsProvider.overrideWithValue(RedesignSettings(world: world)),
      effectiveRoleProvider.overrideWithValue(role),
      isApplicantProvider.overrideWithValue(false),
      currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref)),
      userTenantsProvider.overrideWith((ref) async => const []),
      unreadNotificationCountProvider.overrideWith((ref) async => 2),
      userNotificationsRealtimeProvider.overrideWith((ref) {}),
      canAccessFilesProvider.overrideWithValue(false),
      currentSelfServicePlayerProvider.overrideWith(
        (ref) async => TestFactories.createPerson(id: 3, firstName: 'Lea', tenantId: 7),
      ),
      signoutDataProvider.overrideWith((ref) async => SignoutData(
            current: _own('11', 0, AttendanceStatus.neutral),
            upcoming: [
              _own('12', 2, AttendanceStatus.present),
              _own('13', 4, AttendanceStatus.excused),
            ],
          )),
      attendanceTypesProvider.overrideWith((ref) async => const []),
      realtimeAttendanceListProvider.overrideWith((ref) async => [
            TestFactories.createAttendance(id: 21, date: _day(0), typeInfo: 'Gesamtprobe', startTime: '23:30', endTime: '23:50'),
            TestFactories.createAttendance(id: 22, date: _day(2), typeInfo: 'Registerprobe'),
            TestFactories.createAttendance(id: 23, date: _day(-3), typeInfo: 'Vorbei'),
          ]),
      rdAttendanceCountsProvider.overrideWith(
        (ref, id) async => const RdStatusCounts(present: 24, excused: 3, lateAnnounced: 2, open: 5),
      ),
      pendingPlayersProvider.overrideWith(
        (ref) async => [TestFactories.createPerson(id: 9), TestFactories.createPerson(id: 10)],
      ),
      criticalPlayersProvider.overrideWith((ref) async => const []),
      rdUnrecordedProvider.overrideWith((ref) async => const [23]),
      rdOpenPersonsProvider.overrideWith((ref, id) async => [
            TestFactories.createPerson(id: 31, firstName: 'Tim', lastName: 'Maurer', appId: 'app-tim')
                .copyWith(groupName: 'Trompete'),
            TestFactories.createPerson(id: 32, firstName: 'Lukas', lastName: 'Weber').copyWith(groupName: 'Trompete'),
          ]),
      ...extra,
      dashboardBirthdaysProvider.overrideWith((ref) async => const []),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        final s = ref.watch(redesignSettingsProvider);
        return MaterialApp.router(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(s.world, Brightness.light),
          routerConfig: router,
        );
      },
    ),
  );
}

/// Bounded pumps: loading spinners never settle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// REDESIGN: "Heute" inside the new shell renders without overflow for the
/// main roles, on a phone and with the sidebar.
/// The answers of a Termin are numbers with their word below; the whole
/// row is announced as one label ("24 zugesagt · 3 entschuldigt").
Finder _answers(Pattern label) =>
    find.byWidgetPredicate((w) => w is Semantics && label.allMatches(w.properties.label ?? '').isNotEmpty);

void main() {
  // No SharedPreferences mock on purpose: CurrentTenantNotifier's restore
  // then never reaches Supabase (as in ios_shell2_test).
  setUpAll(() async {
    await initializeDateFormatting('de_DE');
    await initializeDateFormatting('de');
  });

  testWidgets('Spieler on a phone: one-tap answer, next Termine, tab bar', (tester) async {
    _size(tester, const Size(393, 852));
    await tester.pumpWidget(_app(Role.player));
    await _settle(tester);

    expect(find.text('Heute'), findsWidgets);
    expect(find.text('Hallo Lea'), findsOneWidget);
    expect(find.text('Probe 11'), findsOneWidget);
    expect(find.text('Bist du dabei?'), findsOneWidget);
    expect(find.text('Bin dabei'), findsOneWidget);
    expect(find.text('Kann nicht'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    // Abmelden opens the reason chips inline.
    await tester.tap(find.text('Kann nicht'));
    await _settle(tester);
    expect(find.text('Warum kannst du nicht?'), findsOneWidget);
    expect(find.text('Anderer Grund …'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Als Nächstes'), 200);
    expect(find.text('Probe 12'), findsOneWidget);
    expect(find.text('Zugesagt'), findsWidgets);
  });

  testWidgets('Spieler, answered: the answer first, the two other answers below it', (tester) async {
    _size(tester, const Size(393, 852));
    Future<void> show(AttendanceStatus status, {String? notes}) async {
      await tester.pumpWidget(_app(Role.player, key: ValueKey(status), extra: [
        signoutDataProvider.overrideWith(
          (ref) async => SignoutData(current: _own('11', 0, status).copyWith(notes: notes)),
        ),
      ]));
      await _settle(tester);
    }

    List<String> buttons() => [
      for (final key in ['rd-own-signin', 'rd-own-late', 'rd-own-signout'])
        if (find.byKey(Key(key)).evaluate().isNotEmpty) tester.widget<RdOutlineButton>(find.byKey(Key(key))).label,
    ];

    await show(AttendanceStatus.present);
    expect(find.text('Du bist dabei'), findsOneWidget);
    expect(find.text('Antwort ändern'), findsOneWidget);
    expect(buttons(), ['Komme später', 'Kann nicht']);

    await show(AttendanceStatus.lateExcused, notes: 'ca. 20:00');
    expect(find.text('Du kommst später'), findsOneWidget);
    expect(find.text('ca. 20:00'), findsOneWidget);
    expect(buttons(), ['Bin dabei', 'Kann nicht']);
    // No second way to say "später" below the buttons.
    expect(find.text('Ich komme später …'), findsNothing);

    await show(AttendanceStatus.excused, notes: 'Krank');
    expect(find.text('Du bist abgemeldet'), findsOneWidget);
    expect(find.text('Grund: Krank'), findsOneWidget);
    expect(buttons(), ['Bin dabei', 'Komme später']);

    // From "abgemeldet" straight to "später": the sheet opens for it.
    await tester.tap(find.byKey(const Key('rd-own-late')));
    await _settle(tester);
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await _settle(tester);

    // "Kann nicht" asks for the reason as before.
    await show(AttendanceStatus.present);
    await tester.tap(find.byKey(const Key('rd-own-signout')));
    await _settle(tester);
    expect(find.text('Warum kannst du nicht?'), findsOneWidget);
  });

  testWidgets('Dirigent with the sidebar: Zu erledigen, next Termin and the Termine after it', (tester) async {
    _size(tester, const Size(1280, 900));
    await tester.pumpWidget(_app(Role.admin));
    await _settle(tester);

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Mein Orchester'), findsOneWidget);
    expect(find.text('LEITUNG'), findsOneWidget);
    expect(find.text('Auswertung'), findsOneWidget);
    expect(find.text('Hilfe'), findsOneWidget);
    expect(find.text('Stadtorchester'), findsWidgets);
    expect(find.text('Gesamtprobe'), findsOneWidget);
    expect(find.text('Anwesenheit erfassen'), findsOneWidget);
    expect(_answers(RegExp('^24 zugesagt')), findsOneWidget);
    expect(find.text('Zu erledigen'), findsOneWidget);
    expect(find.text('1 Termin noch nicht erfasst'), findsOneWidget);
    expect(find.text('2 neue Anmeldungen'), findsOneWidget);
    // The sign-outs are no task: their reasons open from the next Termin.
    expect(find.text('3 Abmeldungen für den nächsten Termin'), findsNothing);
    expect(find.byKey(const Key('rd-today-reasons')), findsOneWidget);
    // The next Termin is today: "Anwesenheit erfassen" is the one main
    // button, "Erfassen" of the past Termin is not.
    expect(find.widgetWithText(RdPrimaryButton, 'Anwesenheit erfassen'), findsOneWidget);
    expect(find.widgetWithText(RdOutlineButton, 'Erfassen'), findsOneWidget);
    // The Termine after the next one, the past one only as a task.
    expect(find.text('Nächste Termine'), findsOneWidget);
    expect(find.text('Registerprobe'), findsOneWidget);
    expect(find.text('Vorbei'), findsNothing);
  });

  testWidgets('Dirigent: past Termine without a status lead to the recording (UX D4)', (tester) async {
    _size(tester, const Size(393, 852));
    await tester.pumpWidget(_app(Role.admin));
    await _settle(tester);

    final row = find.text('1 Termin noch nicht erfasst');
    await tester.scrollUntilVisible(row, 200);
    expect(find.textContaining('Vorbei'), findsOneWidget);
    await tester.tap(row);
    await _settle(tester);
    expect(find.textContaining('page termin /termine/23'), findsOneWidget);
    expect(find.textContaining('tab=anwesenheit'), findsOneWidget);
  });

  testWidgets('Dirigent: "2 offen" lists who is open and reminds personally (UX D2)', (tester) async {
    final semantics = tester.ensureSemantics();
    _size(tester, const Size(393, 852));
    await tester.pumpWidget(_app(Role.admin));
    await _settle(tester);

    // "offen" counts every open answer (5); the link whom the sheet
    // reminds (rdOpenPersonsProvider).
    expect(_answers(RegExp(r'5 offen$')), findsOneWidget);
    expect(
      tester.getSemantics(_answers(RegExp(r'5 offen$'))).getSemanticsData().hasAction(SemanticsAction.tap),
      isFalse,
      reason: 'The status summary must stay separate from the reminder action',
    );
    expect(
      tester.getSemantics(find.byKey(const Key('rd-today-remind'))).getSemanticsData().hasAction(SemanticsAction.tap),
      isTrue,
    );
    semantics.dispose();
    await tester.tap(find.text('2 erinnern'));
    await _settle(tester);
    expect(find.text('2 noch offen'), findsOneWidget);
    expect(find.text('TROMPETE'), findsOneWidget);
    expect(find.text('Tim Maurer'), findsOneWidget);
    expect(find.text('ohne App'), findsOneWidget, reason: 'Lukas has no app account');
    expect(find.text('Push an 1 Person senden'), findsOneWidget);
    expect(find.text('Als Text teilen'), findsOneWidget);
  });

  testWidgets('next event: zero counters leave no gaps and reminder follows open count', (tester) async {
    // Sidebar, one column (the two-column desktop of the Leitung has its own test).
    _size(tester, const Size(1000, 900));
    await tester.pumpWidget(_app(Role.admin, extra: [
      rdAttendanceCountsProvider.overrideWith(
        (ref, id) async => const RdStatusCounts(present: 15, excused: 1, open: 3),
      ),
    ]));
    await _settle(tester);

    // The card of the next Termin (the desktop also lists later ones).
    Finder inCard(Finder f) => find.descendant(of: find.byKey(const Key('rd-today-next')), matching: f);
    expect(inCard(find.text('später')), findsNothing);
    final yes = tester.getRect(inCard(find.text('zugesagt')));
    final excused = tester.getRect(inCard(find.textContaining(RegExp(r'^entsch(?:uldigt|\.)$'))));
    final open = tester.getRect(inCard(find.text('offen')));
    final remind = tester.getRect(find.byKey(const Key('rd-today-remind')));
    expect(excused.left - yes.right, inInclusiveRange(12, 24));
    expect(open.left - excused.right, inInclusiveRange(12, 24));
    expect(remind.left - open.right, inInclusiveRange(4, 16));
    expect(tester.takeException(), isNull);
  });

  testWidgets('next event: enlarged text wraps with reminder adjacent to open count', (tester) async {
    _size(tester, const Size(320, 1100));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app(Role.admin));
    await _settle(tester);

    expect(find.text('entschuldigt'), findsOneWidget);
    final yes = tester.getRect(find.text('zugesagt'));
    final open = tester.getRect(find.text('offen'));
    final remind = tester.getRect(find.byKey(const Key('rd-today-remind')));
    expect(open.top, greaterThan(yes.bottom));
    // At this text size even the pair needs two lines; the action stays
    // immediately below its count instead of overflowing or shrinking.
    expect(remind.left, closeTo(open.left, 1));
    expect(remind.top - open.bottom, inInclusiveRange(0, 12));
    expect(tester.takeException(), isNull);
  });

  testWidgets('next event: distinguishes all answered from no participants and keeps zero yes', (tester) async {
    _size(tester, const Size(393, 852));
    for (final counts in [
      const RdStatusCounts(excused: 2),
      const RdStatusCounts(),
    ]) {
      await tester.pumpWidget(_app(Role.admin, key: UniqueKey(), extra: [
        rdAttendanceCountsProvider.overrideWith((ref, id) async => counts),
      ]));
      await _settle(tester);
      expect(find.byKey(const Key('rd-today-remind')), findsNothing);
      expect(find.text('offen'), findsNothing);
      if (counts.total > 0) {
        expect(find.text('0'), findsOneWidget);
        expect(find.text('zugesagt'), findsOneWidget);
        expect(find.text('Alle geantwortet'), findsOneWidget);
        expect(find.text('Keine Personen vorhanden'), findsNothing);
      } else {
        expect(find.text('Keine Personen vorhanden'), findsOneWidget);
        expect(find.text('Alle geantwortet'), findsNothing);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Eltern answer per child right on Heute (UX E1)', (tester) async {
    _size(tester, const Size(393, 852));
    final group = ParentAttendanceGroup(
      attendanceId: 40,
      date: _day(2),
      typeInfo: 'Chorprobe',
      startTime: '16:30',
      endTime: '17:30',
      childAttendances: [
        ChildPersonAttendance(id: 'm', childId: 1, childName: 'Mia Wolf', childFirstName: 'Mia', status: AttendanceStatus.present),
        ChildPersonAttendance(id: 'b', childId: 2, childName: 'Ben Wolf', childFirstName: 'Ben'),
      ],
    );
    await tester.pumpWidget(_app(Role.parent, extra: [
      parentChildrenProvider.overrideWith((ref) async => [TestFactories.createPerson(id: 1)]),
      childrenAttendancesProvider.overrideWith((ref) async => const []),
      upcomingParentAttendancesProvider.overrideWithValue([group]),
    ]));
    await _settle(tester);

    expect(find.text('Chorprobe'), findsOneWidget);
    expect(find.text('Dabei'), findsOneWidget);
    expect(find.text('Doch absagen'), findsOneWidget);
    // Ben's buttons plus "Alle Kinder" (old portal).
    expect(find.text('Ist dabei'), findsNWidgets(2));
    expect(find.text('Kann nicht'), findsNWidgets(2));
    expect(find.text('Alle Kinder'), findsOneWidget);
    expect(find.text('Zu- und absagen'), findsNothing);

    await tester.tap(find.text('Kann nicht').first);
    await _settle(tester);
    expect(find.text('Ben · Chorprobe'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Eltern: after "kommt später" both Zusage and Absage stay open (UX E1)', (tester) async {
    _size(tester, const Size(393, 852));
    final group = ParentAttendanceGroup(
      attendanceId: 41,
      date: _day(2),
      typeInfo: 'Chorprobe',
      startTime: '16:30',
      endTime: '17:30',
      childAttendances: [
        ChildPersonAttendance(
          id: 'm',
          childId: 1,
          childName: 'Mia Wolf',
          childFirstName: 'Mia',
          status: AttendanceStatus.lateExcused,
        ),
      ],
    );
    await tester.pumpWidget(_app(Role.parent, extra: [
      parentChildrenProvider.overrideWith((ref) async => [TestFactories.createPerson(id: 1)]),
      childrenAttendancesProvider.overrideWith((ref) async => const []),
      upcomingParentAttendancesProvider.overrideWithValue([group]),
    ]));
    await _settle(tester);

    expect(find.text('Doch dabei'), findsOneWidget);
    expect(find.text('Doch absagen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Beobachter: a hint once, Termine without dead taps (UX V1)', (tester) async {
    _size(tester, const Size(393, 852));
    await tester.pumpWidget(_app(Role.viewer));
    await _settle(tester);

    expect(find.text('Als Beobachter siehst du den Überblick. Einzelne Termine öffnet die Leitung.'), findsOneWidget);
    expect(find.text('Anwesenheit erfassen'), findsNothing);
    expect(find.textContaining('noch nicht erfasst'), findsNothing);
    await tester.tap(find.text('Gesamtprobe'));
    await _settle(tester);
    expect(find.textContaining('page'), findsNothing);
    expect(find.text('Gesamtprobe'), findsOneWidget);
  });

  testWidgets('every Farbwelt renders the phone shell without overflow', (tester) async {
    _size(tester, const Size(320, 640));
    for (final world in RdFarbwelt.values) {
      await tester.pumpWidget(_app(Role.helper, world: world), duration: Duration.zero);
      await _settle(tester);
      expect(tester.takeException(), isNull, reason: world.key);
      expect(tester.element(find.byType(RdShell)).rd.primary,
          rdPalette(world, Brightness.light).primary,
          reason: world.key);
    }
    expect(find.text('Deine Zusage'), findsOneWidget);
  });

  testWidgets('next event: hides "Alle geantwortet" when defaultStatus is present and not dutyMode', (tester) async {
    _size(tester, const Size(393, 852));
    final presentType = TestFactories.createAttendanceType(
      id: 't-present',
      name: 'Vortrag',
      defaultStatus: AttendanceStatus.present,
    );
    await tester.pumpWidget(_app(Role.admin, extra: [
      attendanceTypesProvider.overrideWith((ref) async => [presentType]),
      realtimeAttendanceListProvider.overrideWith((ref) async => [
            TestFactories.createAttendance(id: 21, date: _day(2), typeId: 't-present', typeInfo: 'Vortrag'),
          ]),
      rdAttendanceCountsProvider.overrideWith(
        (ref, id) async => const RdStatusCounts(present: 40, excused: 8, open: 0),
      ),
    ]));
    await _settle(tester);

    expect(find.text('40'), findsOneWidget);
    expect(find.text('zugesagt'), findsOneWidget);
    expect(find.text('8'), findsAtLeastNWidgets(1));
    expect(find.text('entschuldigt'), findsOneWidget);
    expect(find.text('Alle geantwortet'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('next event: shows "Alle geantwortet" for neutral defaultStatus and dutyMode', (tester) async {
    _size(tester, const Size(393, 852));
    final neutralType = TestFactories.createAttendanceType(
      id: 't-neutral',
      name: 'Probe',
      defaultStatus: AttendanceStatus.neutral,
    );
    final dutyType = TestFactories.createAttendanceType(
      id: 't-duty',
      name: 'Dienst',
      defaultStatus: AttendanceStatus.present,
    ).copyWith(dutyMode: true);

    for (final type in [neutralType, dutyType]) {
      await tester.pumpWidget(_app(Role.admin, key: UniqueKey(), extra: [
        attendanceTypesProvider.overrideWith((ref) async => [type]),
        realtimeAttendanceListProvider.overrideWith((ref) async => [
              TestFactories.createAttendance(id: 21, date: _day(2), typeId: type.id, typeInfo: type.name),
            ]),
        rdAttendanceCountsProvider.overrideWith(
          (ref, id) async => const RdStatusCounts(present: 12, excused: 1, open: 0),
        ),
      ]));
      await _settle(tester);
      expect(find.text('Alle geantwortet'), findsOneWidget, reason: type.name);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Eltern upcoming list: hides "Alle geantwortet" pill when defaultStatus is present', (tester) async {
    _size(tester, const Size(393, 852));
    final presentType = TestFactories.createAttendanceType(
      id: 't-present',
      name: 'Vortrag',
      defaultStatus: AttendanceStatus.present,
    );
    final groups = [
      ParentAttendanceGroup(
        attendanceId: 50,
        date: _day(1),
        typeId: 't-present',
        typeInfo: 'Heute Vortrag',
        startTime: '09:00',
        endTime: '11:00',
        childAttendances: [
          ChildPersonAttendance(id: 'm1', childId: 1, childName: 'Mia Wolf', childFirstName: 'Mia', status: AttendanceStatus.present),
        ],
      ),
      ParentAttendanceGroup(
        attendanceId: 51,
        date: _day(3),
        typeId: 't-present',
        typeInfo: 'Nächster Vortrag',
        startTime: '08:30',
        endTime: '12:00',
        childAttendances: [
          ChildPersonAttendance(id: 'm2', childId: 1, childName: 'Mia Wolf', childFirstName: 'Mia', status: AttendanceStatus.present),
        ],
      ),
    ];
    await tester.pumpWidget(_app(Role.parent, extra: [
      attendanceTypesProvider.overrideWith((ref) async => [presentType]),
      parentChildrenProvider.overrideWith((ref) async => [TestFactories.createPerson(id: 1)]),
      childrenAttendancesProvider.overrideWith((ref) async => const []),
      upcomingParentAttendancesProvider.overrideWithValue(groups),
    ]));
    await _settle(tester);

    expect(find.text('Nächster Vortrag'), findsOneWidget);
    expect(find.text('Alle geantwortet'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
