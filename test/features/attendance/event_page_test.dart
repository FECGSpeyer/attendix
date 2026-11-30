import 'dart:async';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/utils/demo_guard.dart';
import 'package:attendix/core/providers/attendance_detail_providers.dart';
import 'package:attendix/core/providers/attendance_providers.dart';
import 'package:attendix/core/providers/connectivity_provider.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/profile_providers.dart';
import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/providers/role_permission_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/router/app_routes.dart';
import 'package:attendix/core/services/offline_queue_service.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/attendance/attendance.dart';
import 'package:attendix/core/providers/team_org_providers.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/features/attendance/presentation/attendance_song_history.dart';
import 'package:attendix/data/models/plan/plan.dart' show PlanAttendance;
import 'package:attendix/features/attendance/presentation/widgets/songs_selection_sheet.dart' show SongHistoryEntry;
import 'package:attendix/features/attendance/data/providers/event_works_providers.dart';
import 'package:attendix/features/attendance/data/event_logic.dart';
import 'package:attendix/features/today/data/providers/today_providers.dart' show rdOpenPersons, rdOpenPersonsProvider;
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/features/attendance/presentation/pages/event_edit_page.dart';
import 'package:attendix/features/attendance/presentation/pages/event_page.dart';
import 'package:attendix/shared/widgets/components/desktop.dart';
import 'package:attendix/features/attendance/presentation/widgets/event/pult_view.dart';
import 'package:attendix/shared/widgets/components/split_view.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;

import '../../factories/test_factories.dart';
import '../../mocks/repository_mocks.dart';
import '../../mocks/supabase_mocks.dart';
import '../../helpers/source_reader.dart';

MockGoTrueClient _auth() {
  final auth = MockGoTrueClient();
  when(() => auth.currentUser).thenReturn(null);
  when(() => auth.onAuthStateChange).thenAnswer((_) => const Stream.empty());
  return auth;
}

class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(super.ref) {
    state = TestFactories.createTenant(id: 7, shortName: 'SO', longName: 'Stadtorchester');
  }
}

String _day(int offset) {
  final d = DateTime.now().add(Duration(days: offset));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

Person _person(int id, String first, String last, int group, String groupName) =>
    TestFactories.createPerson(id: id, firstName: first, lastName: last, tenantId: 7, instrument: group)
        .copyWith(groupName: groupName);

final _persons = [
  _person(1, 'Sophie', 'Lang', 10, 'Holz'),
  _person(2, 'Anna', 'Berg', 10, 'Holz'),
  _person(3, 'Max', 'Huber', 20, 'Trompete'),
  _person(4, 'Jan', 'Ott', 20, 'Trompete'),
  _person(5, 'Eva', 'Wolf', 30, 'Horn'),
];

List<PersonAttendance> _rows() => [
      TestFactories.createPersonAttendance(id: 'pa-1', attendanceId: 21, personId: 1, status: AttendanceStatus.lateExcused, notes: 'Zug'),
      TestFactories.createPersonAttendance(id: 'pa-2', attendanceId: 21, personId: 2),
      TestFactories.createPersonAttendance(id: 'pa-3', attendanceId: 21, personId: 3, status: AttendanceStatus.excused, notes: 'Krank'),
      TestFactories.createPersonAttendance(id: 'pa-4', attendanceId: 21, personId: 4, status: AttendanceStatus.excused, notes: 'Arbeit'),
      TestFactories.createPersonAttendance(id: 'pa-5', attendanceId: 21, personId: 5),
    ];

/// Online, nothing pending: every write goes straight to the repository.
/// (The real queue serialises through a static lock that outlives a
/// widget test's fake clock.)
class _OnlineQueue extends OfflineQueueNotifier {
  @override
  int build() => 0;

  @override
  Future<bool> enqueueIfOffline(
    String personAttendanceId,
    Map<String, dynamic> payload, {
    int? attendanceId,
    OfflineWriteSession? session,
  }) async {
    (session ?? captureWriteSession()).ensureCurrent();
    return false;
  }
}

class _Harness {
  _Harness({
    this.role = Role.admin,
    this.scope = const AttendanceGroupScope.all(),
    this.valid = true,
    this.canViewNotes = true,
    this.plan,
    this.empty = false,
    this.editPage = false,
    this.rows,
    this.sources = const [],
  });

  /// The coming Auftritte whose Werke the Termin can take over.
  final List<RdWorksSource> sources;

  /// Termin without persons.
  final bool empty;

  /// "Bearbeiten" opens the real edit page (else a placeholder).
  final bool editPage;

  /// Rows of the Termin instead of [_rows].
  final List<PersonAttendance> Function()? rows;

  /// Ablaufplan of the Termin (Attendance.plan).
  final Map<String, dynamic>? plan;

  final Role role;
  final AttendanceGroupScope scope;
  final bool valid;
  final bool canViewNotes;
  final repo = MockAttendanceRepository();
  final writes = <String>[];

  /// When set, every write waits for it after it was recorded.
  Completer<void>? gate;

  /// Index in [writes] of a write that fails (after [gate]).
  int? failAt;

  String sessionId = 's1';

  Widget app({RdEventTab tab = RdEventTab.overview, bool split = false}) {
    when(() => repo.hasTenantId).thenReturn(true);
    when(() => repo.validatePersonAttendanceTenant(any())).thenAnswer((_) async => valid);
    when(() => repo.updatePersonAttendance(
          any(),
          any(),
          isSessionCurrent: any(named: 'isSessionCurrent'),
          actingUserId: any(named: 'actingUserId'),
        )).thenAnswer((inv) async {
      final id = inv.positionalArguments[0] as String;
      final updates = Map<String, dynamic>.from(inv.positionalArguments[1] as Map);
      final n = writes.length;
      writes.add('$id $updates');
      await gate?.future;
      if (n == failAt) throw Exception('Netzwerk weg');
      return TestFactories.createPersonAttendance(id: id, attendanceId: 21);
    });

    final authEvents = StreamController<AuthChangeEvent>.broadcast();
    addTearDown(authEvents.close);
    final router = GoRouter(
      initialLocation: '/termine/21',
      routes: [
        GoRoute(
          path: '/termine',
          builder: (_, __) => const Scaffold(body: Text('page termine')),
          routes: [
            GoRoute(
              path: ':id/bearbeiten',
              builder: (_, state) => editPage
                  ? const RdEventEditPage(attendanceId: 21)
                  : Scaffold(body: Text('page edit ${state.pathParameters['id']}')),
            ),
            GoRoute(
              path: 'mitglieder/:id',
              builder: (_, state) => Scaffold(body: Text('page person ${state.pathParameters['id']}')),
            ),
            GoRoute(
              path: ':id',
              builder: (_, __) {
                final page = RdEventPage(attendanceId: 21, initialTab: tab);
                return split ? RdSplitScope(isDetail: true, selectedId: 21, child: page) : page;
              },
            ),
          ],
        ),
        GoRoute(
          path: '/attendance/:id',
          builder: (_, state) => Scaffold(body: Text('page attendance ${state.pathParameters['id']}')),
        ),
      ],
    );
    return ProviderScope(
      overrides: [
        initialRedesignSettingsProvider.overrideWithValue(const RedesignSettings()),
        effectiveRoleProvider.overrideWithValue(role),
        currentTenantIdProvider.overrideWith((ref) => 7),
        attendanceRepositoryWithTenantProvider.overrideWithValue(repo),
        connectivityProvider.overrideWith((ref) => const Stream<bool>.empty()),
        offlineQueueUserIdProvider.overrideWithValue(() => 'u1'),
        offlineQueueSessionIdProvider.overrideWithValue(() => sessionId),
        offlineQueueAuthEventsProvider.overrideWithValue(authEvents.stream),
        offlineQueueNotifierProvider.overrideWith(_OnlineQueue.new),
        attendanceDetailProvider.overrideWith((ref, id) async => TestFactories.createAttendance(
              id: 21,
              tenantId: 7,
              date: _day(1),
              typeId: 'p',
              typeInfo: 'Gesamtprobe',
              startTime: '19:30',
              endTime: '21:30',
              notes: 'Bitte Konzertmappe mitbringen.',
            ).copyWith(plan: plan)),
        attendanceTypeForAttendanceProvider.overrideWith(
          (ref, id) async => TestFactories.createAttendanceType(id: 'p', name: 'Probe'),
        ),
        personAttendancesForAttendanceProvider.overrideWith((ref, id) async => empty ? const [] : (rows ?? _rows)()),
        realtimeAttendanceListProvider.overrideWith((ref) async => const []),
        filteredPersonsForAttendanceProvider.overrideWith((ref, id) async => empty ? const [] : _persons),
        groupsProvider.overrideWith((ref) async => [
              TestFactories.createGroup(id: 10, name: 'Holz', index: 1),
              TestFactories.createGroup(id: 20, name: 'Trompete', index: 2),
              TestFactories.createGroup(id: 30, name: 'Horn', index: 3),
            ]),
        mainGroupProvider.overrideWith((ref) async => null),
        attendanceGroupScopeProvider.overrideWith((ref) async => scope),
        rdOpenPersonsProvider.overrideWith(
          (ref, id) async => empty ? const [] : rdOpenPersons((rows ?? _rows)(), _persons),
        ),
        canViewAttendanceNotesProvider.overrideWithValue(canViewNotes),
        supabaseAuthProvider.overrideWithValue(_auth()),
        currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref)),
        personExtraFieldsProvider.overrideWith((ref) async => const []),
        canViewAttendanceChecklistProvider.overrideWithValue(false),
        canAccessFilesProvider.overrideWithValue(false),
        protocolTypeByIdProvider.overrideWith((ref, id) => null),
        attendanceSongEntriesProvider.overrideWith((ref, id) async => const []),
        rdEventWorksSourcesProvider.overrideWith((ref, id) async => sources),
        songsProvider.overrideWith((ref) async => const []),
      ],
      child: MaterialApp.router(
        scaffoldMessengerKey: rootScaffoldMessengerKey,
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
        routerConfig: router,
      ),
    );
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Scrolls [finder] to the middle (the bottom edge sits under the tab bar).
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pump();
}

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

RdMember _m(int id, AttendanceStatus status, {int? group = 1, String? changedAt}) => RdMember(
      person: TestFactories.createPerson(id: id, firstName: 'P$id', lastName: 'X', instrument: group)
          .copyWith(groupName: group == null ? null : 'G$group'),
      status: status,
      changedAt: changedAt,
    );

/// REDESIGN: a Termin in the new design (canvas D4 Überblick, D5 Anwesenheit).
/// The answers of a Termin are numbers with their word below; the whole
/// row is announced as one label ("24 zugesagt · 3 entschuldigt").
Finder _answers(Pattern label) =>
    find.byWidgetPredicate((w) => w is Semantics && label.allMatches(w.properties.label ?? '').isNotEmpty);

void main() {
  setUpAll(() async {
    registerFallbackValue(<String, dynamic>{});
    await initializeDateFormatting('de_DE');
    await initializeDateFormatting('de');
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Telegram event card', () {
    const cardLabel = 'Als Telegram-Karte senden';
    const openLabel = 'Telegram öffnen';
    const failureLabel = 'Die Telegram-Karte konnte nicht erstellt werden.';
    const targetUrl = 'https://t.me/attendix_bot?startgroup=test-card';
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final launches = <MethodCall>[];
    var launchSucceeds = true;
    var launchThrows = false;

    setUp(() {
      launches.clear();
      launchSucceeds = true;
      launchThrows = false;
      DemoGuard.resetForTest();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        launches.add(call);
        if (launchThrows) throw PlatformException(code: 'unavailable');
        return launchSucceeds;
      });
    });
    tearDown(() {
      DemoGuard.resetForTest();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    Future<void> openMenu(WidgetTester tester, _Harness h) async {
      await tester.pumpWidget(h.app());
      await _settle(tester);
      await tester.tap(find.byKey(const Key('rd-event-menu')));
      await _settle(tester);
    }

    for (final size in [const Size(390, 844), const Size(1280, 900)]) {
      testWidgets('opens Telegram only after explicit confirmation at $size', (tester) async {
        _size(tester, size);
        final h = _Harness();
        when(() => h.repo.createTelegramCardLink(21)).thenAnswer((_) async => targetUrl);
        await openMenu(tester, h);
        expect(find.text(cardLabel), findsOneWidget);
        await tester.tap(find.text(cardLabel));
        await _settle(tester);
        verify(() => h.repo.createTelegramCardLink(21)).called(1);
        expect(find.textContaining('@attendix_bot'), findsOneWidget);
        final dialogSurface = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byWidgetPredicate((w) => w is Material && w.type == MaterialType.card),
        );
        expect(tester.getSize(dialogSurface).width, lessThanOrEqualTo(560));
        expect(launches, isEmpty);
        await tester.tap(find.text(openLabel));
        await _settle(tester);
        expect(launches, hasLength(1));
        expect(launches.single.method, 'launch');
        expect(launches.single.arguments['url'], targetUrl);
        expect(launches.single.arguments['useWebView'], isFalse);
        expect(launches.single.arguments['useSafariVC'], isFalse);
        expect(find.text(openLabel), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('cancel leaves Telegram closed', (tester) async {
      final h = _Harness();
      when(() => h.repo.createTelegramCardLink(21)).thenAnswer((_) async => targetUrl);
      await openMenu(tester, h);
      await tester.tap(find.text(cardLabel));
      await _settle(tester);
      await tester.tap(find.text('Abbrechen'));
      await _settle(tester);
      expect(launches, isEmpty);
      expect(find.text(openLabel), findsNothing);
    });

    for (final role in Role.values) {
      testWidgets('Telegram entry respects $role permissions', (tester) async {
        await openMenu(tester, _Harness(role: role));
        expect(find.text(cardLabel),
            [Role.admin, Role.responsible, Role.voiceLeaderHelper].contains(role) ? findsOneWidget : findsNothing);
      });
    }

    testWidgets('can share a new event without members', (tester) async {
      await openMenu(tester, _Harness(empty: true));
      expect(find.text(cardLabel), findsOneWidget);
    });

    for (final throwsError in [false, true]) {
      testWidgets('failed link creation shows an error and allows retry (throws: $throwsError)', (tester) async {
        final h = _Harness();
        when(() => h.repo.createTelegramCardLink(21)).thenAnswer((_) async {
          if (throwsError) throw Exception('offline');
          return null;
        });
        await openMenu(tester, h);
        await tester.tap(find.text(cardLabel));
        await _settle(tester);
        expect(find.text(failureLabel), findsOneWidget);
        expect(find.text(openLabel), findsNothing);
        expect(launches, isEmpty);
        // The error toast covers the header menu until it disappears.
        await tester.pump(const Duration(seconds: 5));
        await _settle(tester);
        when(() => h.repo.createTelegramCardLink(21)).thenAnswer((_) async => targetUrl);
        await tester.tap(find.byKey(const Key('rd-event-menu')));
        await _settle(tester);
        await tester.tap(find.text(cardLabel));
        await _settle(tester);
        expect(find.text(openLabel), findsOneWidget);
      });
    }

    testWidgets('demo restriction does not become a generic error or open Telegram', (tester) async {
      final h = _Harness();
      when(() => h.repo.createTelegramCardLink(21)).thenAnswer((_) async {
        DemoGuard.showRestrictedToast();
        throw const DemoModeException();
      });
      await openMenu(tester, h);
      await tester.tap(find.text(cardLabel));
      await _settle(tester);
      expect(find.text(kDemoRestrictedMessage), findsOneWidget);
      expect(find.text(failureLabel), findsNothing);
      expect(find.text(openLabel), findsNothing);
      expect(launches, isEmpty);
    });

    for (final throwsError in [false, true]) {
      testWidgets('failed Telegram launch shows an error (throws: $throwsError)', (tester) async {
        launchSucceeds = false;
        launchThrows = throwsError;
        final h = _Harness();
        when(() => h.repo.createTelegramCardLink(21)).thenAnswer((_) async => targetUrl);
        await openMenu(tester, h);
        await tester.tap(find.text(cardLabel));
        await _settle(tester);
        await tester.tap(find.text(openLabel));
        await _settle(tester);
        expect(find.text(failureLabel), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    for (final switchBeforeResponse in [true, false]) {
      testWidgets('session switch prevents opening an old card (before response: $switchBeforeResponse)', (tester) async {
        final h = _Harness();
        final response = Completer<String?>();
        when(() => h.repo.createTelegramCardLink(21)).thenAnswer((_) => response.future);
        await openMenu(tester, h);
        await tester.tap(find.text(cardLabel));
        await _settle(tester);
        if (switchBeforeResponse) h.sessionId = 's2';
        response.complete(targetUrl);
        await _settle(tester);
        if (!switchBeforeResponse) {
          h.sessionId = 's2';
          await tester.tap(find.text(openLabel));
          await _settle(tester);
        }
        expect(find.text(openLabel), findsNothing);
        expect(launches, isEmpty);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('leaving the page while the link loads does not open Telegram', (tester) async {
      final h = _Harness();
      final response = Completer<String?>();
      when(() => h.repo.createTelegramCardLink(21)).thenAnswer((_) => response.future);
      await openMenu(tester, h);
      await tester.tap(find.text(cardLabel));
      await _settle(tester);
      await tester.pumpWidget(const SizedBox());
      response.complete(targetUrl);
      await _settle(tester);
      expect(launches, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('Termin logic', () {
    test('register gaps: groups where nobody will be there, biggest first', () {
      final gaps = rdRegisterGaps([
        _m(1, AttendanceStatus.excused, group: 1),
        _m(2, AttendanceStatus.absent, group: 1),
        _m(3, AttendanceStatus.excused, group: 2),
        _m(4, AttendanceStatus.present, group: 2),
        _m(5, AttendanceStatus.excused, group: 3),
        _m(6, AttendanceStatus.excused, group: null),
      ]);
      expect(gaps.map((g) => g.group), ['G1', 'G3']);
      expect(gaps.first.members.map((m) => m.id), [1, 2]);
    });

    test('later counts as there (no gap)', () {
      expect(rdRegisterGaps([_m(1, AttendanceStatus.lateExcused)]), isEmpty);
    });

    test('sign-outs: away first, later apart, latest change first', () {
      final s = rdSignouts([
        _m(1, AttendanceStatus.excused, changedAt: '2026-10-27T10:00:00'),
        _m(2, AttendanceStatus.present, changedAt: '2026-10-29T10:00:00'),
        _m(3, AttendanceStatus.lateExcused, changedAt: '2026-10-28T10:00:00'),
        _m(4, AttendanceStatus.absent, changedAt: '2026-10-30T10:00:00'),
        _m(5, AttendanceStatus.late, changedAt: '2026-10-26T10:00:00'),
      ]);
      expect(s.away.map((m) => m.id), [4, 1]);
      expect(s.later.map((m) => m.id), [3, 5]);
    });

    test('tapping the active button undoes it', () {
      const n = AttendanceStatus.neutral, p = AttendanceStatus.present, e = AttendanceStatus.excused;
      expect(rdToggleTarget(n, p), p);
      expect(rdToggleTarget(p, p, initial: n), n);
      expect(rdToggleTarget(p, p, initial: e), e);
      expect(rdToggleTarget(p, p, initial: p), n);
      expect(rdToggleTarget(p, p), n);
    });

    test('search matches first and last name', () {
      final m = _m(1, AttendanceStatus.neutral);
      expect(rdMemberMatches(m, ''), isTrue);
      expect(rdMemberMatches(m, 'p1'), isTrue);
      expect(rdMemberMatches(m, ' x '), isTrue);
      expect(rdMemberMatches(m, 'zz'), isFalse);
    });
  });

  group('RedesignRoutes.roleRedirect', () {
    test('Termin list: parents to their portal, applicants to Heute', () {
      expect(RedesignRoutes.roleRedirect('/termine', Role.parent), '/parents');
      expect(RedesignRoutes.roleRedirect('/termine', Role.applicant), '/heute');
      for (final role in [Role.admin, Role.helper, Role.viewer, Role.player, Role.voiceLeader]) {
        expect(RedesignRoutes.roleRedirect('/termine', role), isNull, reason: role.name);
      }
    });

    test('a Termin only for roles that may open it in the old design', () {
      for (final role in Role.values) {
        final target = RedesignRoutes.roleRedirect('/termine/12', role);
        if (role.isParent) {
          expect(target, '/parents');
        } else if (role.isApplicant) {
          expect(target, '/heute');
        } else if (role.canAddAttendance) {
          expect(target, isNull, reason: role.name);
        } else {
          expect(target, '/termine', reason: role.name);
        }
      }
      expect(RedesignRoutes.roleRedirect('/attendance/12', Role.player), isNull);
    });

    test('event links', () {
      expect(RedesignRoutes.event(5), '/termine/5');
      expect(RedesignRoutes.event(5, record: true), '/termine/5?tab=anwesenheit');
    });
  });

  test('the Termin view writes only through the shared write path', () {
    final source = readDartLibrary('lib/features/attendance/presentation/pages/event_page.dart');
    expect(source, isNot(contains('updatePersonAttendance(')));
    expect(source, isNot(contains('.from(')));
    // Serialised per row, see "Rückgängig during a slow write";
    // bound when the user acted, see "leaving the page".
    expect(source, contains('writer.status('));
    expect(source, contains('() => writer.write('));
    expect(RegExp(r'PersonAttendanceWriter\(ref\)').allMatches(source), hasLength(3));
    // One queue per row for the whole session (RdWriteQueue), see
    // "opening the Termin again".
    expect(RegExp(r'await queue\.run\(|await _queue\.run\(').allMatches(source), hasLength(2));
    expect(source, contains('_queue = ref.read(rdWriteQueueProvider)'));
  });

  testWidgets('Überblick: answers, empty register, sign-outs, notes', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness();
    await tester.pumpWidget(h.app());
    await _settle(tester);

    expect(find.text('Gesamtprobe'), findsOneWidget);
    expect(find.text('Probe'), findsOneWidget);
    expect(find.text('Morgen'), findsOneWidget);
    expect(find.text('5 eingeladen'), findsOneWidget);
    // Numbers instead of the bar: zugesagt also at 0, no "abwesend" (0).
    expect(_answers(RegExp(r'^0 zugesagt$')), findsOneWidget);
    expect(_answers(RegExp(r'^2 entschuldigt$')), findsOneWidget);
    expect(_answers(RegExp(r'^2 ohne Antwort$')), findsOneWidget);
    expect(_answers(RegExp(r'^1 später$')), findsOneWidget);
    expect(find.text('abwesend'), findsNothing);
    // The day before: answers only, "Anwesenheit eintragen" from the Termin day on.
    expect(find.text('Anwesenheit eintragen'), findsNothing);
    expect(find.text('Offene erinnern (2)'), findsOneWidget);
    expect(find.textContaining('Trompete: 0 von 2 da.'), findsOneWidget);
    expect(find.textContaining('Max Huber, Jan Ott haben abgesagt.'), findsOneWidget);
    // Sign-outs in the card: who and why, then who comes later.
    expect(find.text('Trompete · „Krank“'), findsOneWidget);
    expect(find.text('Trompete · „Arbeit“'), findsOneWidget);
    expect(find.text('Abgemeldet'), findsNWidgets(2));
    expect(find.text('Kommt später: Sophie Lang „Zug“'), findsOneWidget);
    expect(find.text('Aktionen'.toUpperCase()), findsNothing);
    expect(find.text('Bitte Konzertmappe mitbringen.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(h.writes, isEmpty);

    await tester.tap(find.text('Bearbeiten'));
    await _settle(tester);
    expect(find.text('page edit 21'), findsOneWidget);
  });

  testWidgets('a swipe switches the Reiter; the left edge stays the back gesture', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness();
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);
    expect(find.text('1 von 2 da'), findsOneWidget);

    // From the left edge: no switch.
    await tester.flingFrom(const Offset(4, 600), const Offset(300, 0), 1500);
    await _settle(tester);
    expect(find.text('1 von 2 da'), findsOneWidget);

    // Wipe to the right (twice when there is a Programm): the Überblick.
    await tester.flingFrom(const Offset(80, 600), const Offset(300, 0), 1500);
    await _settle(tester);
    expect(find.text('1 von 2 da'), findsNothing);
    if (find.text('Bitte Konzertmappe mitbringen.').evaluate().isEmpty) {
      await tester.flingFrom(const Offset(80, 600), const Offset(300, 0), 1500);
      await _settle(tester);
    }
    expect(find.text('Bitte Konzertmappe mitbringen.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Anwesenheit: tap writes the status, Rückgängig writes it back', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness();
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    expect(find.text('1 von 2 da'), findsOneWidget);
    expect(find.bySemanticsLabel('Offen 2'), findsOneWidget);
    expect(find.text('HOLZ'), findsOneWidget);

    final anna = find.byKey(const ValueKey('rd-record-2'));
    await tester.tap(find.descendant(of: anna, matching: find.bySemanticsLabel('Anwesend')));
    await _settle(tester);
    expect(h.writes, ['pa-2 {status: 1}']);
    expect(find.text('2 von 2 da'), findsOneWidget);
    expect(find.text('Anna Berg: Anwesend'), findsOneWidget);

    await tester.tap(find.text('Rückgängig'));
    await _settle(tester);
    expect(h.writes.last, 'pa-2 {status: 0}');
    expect(find.text('1 von 2 da'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Rückgängig during a slow write runs after it, never before', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness()..gate = Completer<void>();
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    final anna = find.byKey(const ValueKey('rd-record-2'));
    await tester.tap(find.descendant(of: anna, matching: find.bySemanticsLabel('Anwesend')));
    await _settle(tester);
    expect(h.writes, ['pa-2 {status: 1}']);

    await tester.tap(find.text('Rückgängig'));
    await _settle(tester);
    // The undo waits for the first write of the same person.
    expect(h.writes, ['pa-2 {status: 1}']);
    expect(find.text('1 von 2 da'), findsOneWidget);

    h.gate!.complete();
    await _settle(tester);
    expect(h.writes, ['pa-2 {status: 1}', 'pa-2 {status: 0}']);
    expect(find.text('1 von 2 da'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving the page while Rückgängig waits still writes it', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness()..gate = Completer<void>();
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    final anna = find.byKey(const ValueKey('rd-record-2'));
    await tester.tap(find.descendant(of: anna, matching: find.bySemanticsLabel('Anwesend')));
    await _settle(tester);
    await tester.tap(find.text('Rückgängig'));
    await _settle(tester);
    expect(h.writes, ['pa-2 {status: 1}']);

    // Tab switch: the page is disposed with the undo still queued.
    GoRouter.of(tester.element(find.byType(RdEventPage))).go('/termine');
    await _settle(tester);
    expect(find.byType(RdEventPage), findsNothing);

    h.gate!.complete();
    await _settle(tester);
    expect(h.writes, ['pa-2 {status: 1}', 'pa-2 {status: 0}']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a late failure of an older write never resets a newer choice', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness()
      ..gate = Completer<void>()
      ..failAt = 0;
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    final anna = find.byKey(const ValueKey('rd-record-2'));
    Future<void> tap(String label) async {
      await tester.tap(find.descendant(of: anna, matching: find.bySemanticsLabel(label)));
      await _settle(tester);
    }

    // neutral → anwesend (slow, fails) → abwesend → anwesend
    await tap('Anwesend');
    await tap('Abwesend');
    await tap('Anwesend');
    expect(h.writes, ['pa-2 {status: 1}']);
    expect(find.text('2 von 2 da'), findsOneWidget);

    h.gate!.complete();
    await _settle(tester);
    // The failed first write does not roll back, the superseded "abwesend"
    // is skipped, the newest choice is written.
    expect(h.writes, ['pa-2 {status: 1}', 'pa-2 {status: 1}']);
    expect(find.text('2 von 2 da'), findsOneWidget);
    expect(find.textContaining('Netzwerk weg'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failing newest write rolls back to the stored status, not an in-between one',
      (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness()
      ..gate = Completer<void>()
      ..failAt = 1;
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    final anna = find.byKey(const ValueKey('rd-record-2'));
    Future<void> tap(String label) async {
      await tester.tap(find.descendant(of: anna, matching: find.bySemanticsLabel(label)));
      await _settle(tester);
    }

    // neutral → anwesend (slow, saved) → abwesend (skipped) → anwesend (fails)
    await tap('Anwesend');
    await tap('Abwesend');
    await tap('Anwesend');
    h.gate!.complete();
    await _settle(tester);
    expect(h.writes, ['pa-2 {status: 1}', 'pa-2 {status: 1}']);
    // "Anwesend" is what is stored, never the unsaved "Abwesend".
    expect(find.text('2 von 2 da'), findsOneWidget);
    expect(find.textContaining('Netzwerk weg'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('opening the Termin again: a newer choice wins over a queued Rückgängig', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness()..gate = Completer<void>();
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    final anna = find.byKey(const ValueKey('rd-record-2'));
    await tester.tap(find.descendant(of: anna, matching: find.bySemanticsLabel('Anwesend')));
    await _settle(tester);
    await tester.tap(find.text('Rückgängig'));
    await _settle(tester);

    // Leave and open the Termin again while both writes still wait.
    final router = GoRouter.of(tester.element(find.byType(RdEventPage)));
    router.go('/termine');
    await _settle(tester);
    router.go('/termine/21');
    await _settle(tester);
    await tester.tap(find.descendant(of: anna, matching: find.bySemanticsLabel('Abwesend')));
    await _settle(tester);

    h.gate!.complete();
    await _settle(tester);
    // The left page's "Rückgängig" is superseded; "Abwesend" is written last.
    expect(h.writes, ['pa-2 {status: 1}', 'pa-2 {status: 4}']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the newest write failing rolls back and reports', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness()..failAt = 0;
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    final anna = find.byKey(const ValueKey('rd-record-2'));
    await tester.tap(find.descendant(of: anna, matching: find.bySemanticsLabel('Anwesend')));
    await _settle(tester);
    expect(h.writes, ['pa-2 {status: 1}']);
    expect(find.text('1 von 2 da'), findsOneWidget);
    expect(find.textContaining('Netzwerk weg'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Anwesenheit: all open as present, then undo', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness();
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    await tester.tap(find.text('Alle Offenen als anwesend'));
    await _settle(tester);
    expect(h.writes.toSet(), {'pa-2 {status: 1}', 'pa-5 {status: 1}'});
    expect(find.text('2 Personen als anwesend markiert'), findsOneWidget);
    expect(find.text('2 von 2 da'), findsOneWidget);
    expect(find.text('1 von 1 da'), findsOneWidget);
    // Nobody open any more: the button goes away.
    expect(find.text('Alle Offenen als anwesend'), findsNothing);

    await tester.tap(find.text('Rückgängig'));
    await _settle(tester);
    expect(h.writes.skip(2).toSet(), {'pa-2 {status: 0}', 'pa-5 {status: 0}'});
    expect(find.bySemanticsLabel('Offen 2'), findsOneWidget);
  });

  testWidgets('a row of another tenant is not written and reverts', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness(valid: false);
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    final eva = find.byKey(const ValueKey('rd-record-5'));
    await tester.tap(find.descendant(of: eva, matching: find.bySemanticsLabel('Anwesend')));
    await _settle(tester);
    expect(h.writes, isEmpty);
    expect(find.text('0 von 1 da'), findsOneWidget);
  });

  testWidgets('excused and announced-late rows are settled: no status buttons, row tap opens sheet', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness();
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    final sophie = find.byKey(const ValueKey('rd-record-1'));
    expect(find.descendant(of: sophie, matching: find.bySemanticsLabel('Anwesend')), findsNothing);
    expect(find.descendant(of: sophie, matching: find.bySemanticsLabel('Verspätet')), findsNothing);
    expect(find.descendant(of: sophie, matching: find.bySemanticsLabel('Abwesend')), findsNothing);
    expect(find.descendant(of: sophie, matching: find.byIcon(Icons.more_time_rounded)), findsOneWidget);
    expect(find.descendant(of: sophie, matching: find.byIcon(Icons.more_horiz)), findsOneWidget);
    expect(tester.getSemantics(sophie).hint, 'Weitere Status und Notiz für Sophie Lang');

    final max = find.byKey(const ValueKey('rd-record-3'));
    expect(find.descendant(of: max, matching: find.bySemanticsLabel('Anwesend')), findsNothing);
    expect(find.descendant(of: max, matching: find.bySemanticsLabel('Abwesend')), findsNothing);
    expect(find.descendant(of: max, matching: find.byIcon(Icons.more_horiz)), findsOneWidget);
    expect(tester.getSemantics(max).hint, 'Weitere Status und Notiz für Max Huber');

    // Announced-late keeps full name contrast, excused is muted.
    final sophieName = tester.widget<Text>(find.descendant(of: sophie, matching: find.text('Sophie Lang')));
    final maxName = tester.widget<Text>(find.descendant(of: max, matching: find.text('Max Huber')));
    expect(sophieName.style?.color, isNot(maxName.style?.color));

    // Tapping a settled row opens the status sheet directly.
    await tester.tap(find.descendant(of: sophie, matching: find.text('Sophie Lang')));
    await _settle(tester);
    expect(find.text('Fertig'), findsOneWidget);
    Navigator.of(tester.element(find.text('Fertig'))).pop();
    await _settle(tester);

    await tester.ensureVisible(max);
    await _settle(tester);
    await tester.tap(find.descendant(of: max, matching: find.text('Max Huber')));
    await _settle(tester);
    expect(find.text('Fertig'), findsOneWidget);
  });

  testWidgets('Helfer only see their own group, without notes', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness(role: Role.helper, scope: const AttendanceGroupScope.group(20), canViewNotes: false);
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    expect(find.text('Max Huber'), findsOneWidget);
    expect(find.text('Jan Ott'), findsOneWidget);
    expect(find.text('Anna Berg'), findsNothing);
    expect(find.text('„Krank“'), findsNothing);
  });

  testWidgets('weitere Status: the sheet sets Abwesend and the note', (tester) async {
    _size(tester, const Size(393, 852));
    final h = _Harness();
    await tester.pumpWidget(h.app(tab: RdEventTab.record));
    await _settle(tester);

    await tester.tap(find.bySemanticsLabel('Weitere Status und Notiz für Eva Wolf'));
    await _settle(tester);
    await tester.tap(find.text('Abwesend').last);
    await tester.enterText(find.byType(TextField).last, 'Nicht erschienen');
    // The sheet is capped at 85 % height: scroll down to "Fertig".
    await tester.ensureVisible(find.text('Fertig'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fertig'));
    await _settle(tester);

    expect(h.writes, ['pa-5 {status: 4}', 'pa-5 {notes: Nicht erschienen}']);
  });

  group('Pultmodus', () {
    Future<void> openPult(WidgetTester tester, _Harness h, Size size) async {
      _size(tester, size);
      await tester.pumpWidget(h.app(tab: RdEventTab.record));
      await _settle(tester);
      await tester.tap(find.bySemanticsLabel('Pultmodus'));
      await _settle(tester);
    }

    testWidgets('tiles per register: tap = present, tap again = back', (tester) async {
      final h = _Harness();
      await openPult(tester, h, const Size(1024, 768));

      expect(find.text('Gesamtprobe · Pultmodus'), findsOneWidget);
      expect(find.textContaining('Antippen = da'), findsOneWidget);
      expect(find.text('Holz'), findsOneWidget);
      expect(find.text('Trompete'), findsOneWidget);
      expect(find.text('0 / 2 da'), findsNWidgets(2));
      expect(find.text('2 offen'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('rd-pult-2')));
      await _settle(tester);
      expect(h.writes, ['pa-2 {status: 1}']);
      expect(find.text('1 / 2 da'), findsOneWidget);
      expect(find.text('1 da'), findsOneWidget);
      expect(find.text('Anna Berg: Anwesend'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('rd-pult-2')));
      await _settle(tester);
      expect(h.writes.last, 'pa-2 {status: 0}');
      expect(find.text('0 da'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an excused person who comes anyway, and back', (tester) async {
      final h = _Harness();
      await openPult(tester, h, const Size(1024, 768));

      expect(find.text('Entschuldigt · „Krank“'), findsOneWidget);
      expect(find.text('Entschuldigt · „Arbeit“'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('rd-pult-3')));
      await _settle(tester);
      expect(h.writes, ['pa-3 {status: 1}']);
      await tester.tap(find.byKey(const ValueKey('rd-pult-3')));
      await _settle(tester);
      expect(h.writes.last, 'pa-3 {status: 2}');
    });

    testWidgets('all open present with undo, long press for more', (tester) async {
      final h = _Harness();
      await openPult(tester, h, const Size(1024, 768));

      await tester.tap(find.text('Alle Offenen da'));
      await _settle(tester);
      expect(h.writes.toSet(), {'pa-2 {status: 1}', 'pa-5 {status: 1}'});
      await tester.tap(find.text('Rückgängig'));
      await _settle(tester);
      expect(h.writes.skip(2).toSet(), {'pa-2 {status: 0}', 'pa-5 {status: 0}'});

      await tester.ensureVisible(find.byKey(const ValueKey('rd-pult-5')));
      await tester.pump();
      await tester.longPress(find.byKey(const ValueKey('rd-pult-5')));
      await _settle(tester);
      expect(find.text('NOTIZ FÜR DIESEN TERMIN'), findsOneWidget);
    });

    testWidgets('Fertig and the back gesture return to the list', (tester) async {
      final h = _Harness();
      await openPult(tester, h, const Size(1024, 768));
      await tester.tap(find.text('Fertig'));
      await _settle(tester);
      expect(find.text('Alle Offenen als anwesend'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Pultmodus'));
      await _settle(tester);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.text('Alle Offenen als anwesend'), findsOneWidget);
      expect(find.text('page termine'), findsNothing);
    });

    testWidgets('grid columns follow the width; fits a 320 px phone', (tester) async {
      expect(RdPultView.columnsFor(300), 2);
      expect(RdPultView.columnsFor(984), 5);
      expect(RdPultView.columnsFor(3000), 8);
      final h = _Harness();
      await openPult(tester, h, const Size(320, 640));
      expect(find.text('Gesamtprobe · Pultmodus'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('keyboard (desktop)', () {
    testWidgets('A, V, F set the status and move on; Ctrl+Z undoes', (tester) async {
      _size(tester, const Size(1280, 900));
      final h = _Harness();
      await tester.pumpWidget(h.app(tab: RdEventTab.record));
      await _settle(tester);
      expect(find.textContaining('Tastatur: A anwesend'), findsOneWidget);

      // First row: Anna Berg (Holz, sorted by last name).
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await _settle(tester);
      expect(h.writes, ['pa-2 {status: 1}']);

      // Then Sophie Lang (Verspätet entschuldigt).
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await _settle(tester);
      expect(h.writes.last, 'pa-1 {status: 4}');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await _settle(tester);
      expect(h.writes.last, 'pa-1 {status: 5}');

      // ↑↑ goes back to Anna, V sets her late.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await _settle(tester);
      expect(h.writes.last, 'pa-2 {status: 3}');
      expect(tester.takeException(), isNull);
    });

    testWidgets('typing in the search does not set a status', (tester) async {
      _size(tester, const Size(1280, 900));
      final h = _Harness();
      await tester.pumpWidget(h.app(tab: RdEventTab.record));
      await _settle(tester);

      await tester.tap(find.byKey(const Key('rd-record-search')));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await _settle(tester);
      expect(h.writes, isEmpty);
    });

    testWidgets('no keyboard hint on phones', (tester) async {
      _size(tester, const Size(393, 852));
      await tester.pumpWidget(_Harness().app(tab: RdEventTab.record));
      await _settle(tester);
      expect(find.textContaining('Tastatur:'), findsNothing);
    });
  });

  testWidgets('on the right of the split view: no back link', (tester) async {
    _size(tester, const Size(880, 800));
    await tester.pumpWidget(_Harness().app(split: true));
    await _settle(tester);
    expect(find.text('Gesamtprobe'), findsOneWidget);
    expect(find.bySemanticsLabel('Termine'), findsNothing);
    expect(find.text('Bearbeiten'), findsOneWidget);
  });

  testWidgets('desktop: Überblick and Anwesenheit side by side, no tabs', (tester) async {
    _size(tester, const Size(1728, 1030));
    await tester.pumpWidget(_Harness().app(split: true));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(RdEventColumns), findsOneWidget);
    expect(find.text('Anwesenheit eintragen'), findsNothing);

    // Next to the sidebar and the 400 px list, the detail gets 1440 - 248 - 401
    // = 791 px: below 900 it keeps the tabs.
    _size(tester, const Size(1440, 900));
    await tester.pumpWidget(_Harness().app(split: true));
    await _settle(tester);
    expect(find.byType(RdEventColumns), findsNothing);
  });

  testWidgets('fits on a 320 px phone', (tester) async {
    _size(tester, const Size(320, 640));
    for (final tab in RdEventTab.values) {
      await tester.pumpWidget(_Harness().app(tab: tab));
      await _settle(tester);
      expect(tester.takeException(), isNull, reason: tab.name);
    }
  });

  group('U2: Überblick actions', () {
    const plan = {
      'fields': [
        {'id': 'a', 'name': 'Einspielen', 'time': '10'},
      ],
    };

    testWidgets('Termin löschen sits at the bottom of Bearbeiten', (tester) async {
      _size(tester, const Size(393, 1400));
      final h = _Harness(editPage: true);
      when(() => h.repo.deleteAttendance(21)).thenAnswer((_) async {});
      await tester.pumpWidget(h.app());
      await _settle(tester);
      expect(find.text('Termin löschen'), findsNothing);

      await tester.tap(find.text('Bearbeiten'));
      await _settle(tester);
      await _reveal(tester, find.text('Termin löschen'));
      await tester.tap(find.text('Termin löschen'));
      await _settle(tester);
      expect(find.text('Möchtest du den Termin wirklich entfernen?'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await _settle(tester);
      verifyNever(() => h.repo.deleteAttendance(any()));

      await tester.tap(find.text('Termin löschen'));
      await _settle(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(RdEventEditPage)),
      );
      final refetchBefore = container.read(attendanceRefetchCounter);
      await tester.tap(find.text('Löschen'));
      await _settle(tester);
      verify(() => h.repo.deleteAttendance(21)).called(1);
      expect(container.read(attendanceRefetchCounter), greaterThan(refetchBefore));
      expect(find.text('page termine'), findsOneWidget);
    });

    testWidgets('a Termin without persons still offers Ablauf', (tester) async {
      _size(tester, const Size(393, 1400));
      await tester.pumpWidget(_Harness(plan: plan, empty: true).app(tab: RdEventTab.program));
      await _settle(tester);
      expect(find.byKey(const Key('rd-plan-preview')), findsOneWidget);
    });

    testWidgets('a Probe shows the Werke of the next Auftritt in the Überblick; Programm names what the Ablauf misses',
        (tester) async {
      _size(tester, const Size(393, 1600));
      const concert = (
        att: PlanAttendance(id: 30, tenantId: 7, date: '2099-12-13', typeId: 'k', typeInfo: 'Adventskonzert'),
        name: 'Adventskonzert',
        entries: [
          SongHistoryEntry(songId: 1, songName: '12 - Machet die Tore weit', conductorName: 'Anna Meier'),
          SongHistoryEntry(songId: 2, songName: '31 - Tochter Zion', conductorName: 'Anna Meier'),
        ],
      );
      const withWork = {
        'time': '19:30',
        'fields': [
          {'id': 'a', 'name': 'Einspielen', 'time': '15'},
          {'id': 'b', 'name': '12. Machet die Tore weit', 'time': '5', 'songId': 1},
        ],
      };
      await tester.pumpWidget(_Harness(plan: withWork, sources: const [concert]).app());
      await _settle(tester);

      // Überblick: the list of the Auftritt, the Werk in the Ablauf with its time.
      expect(find.text('WERKE · 2'), findsOneWidget);
      expect(find.byKey(const Key('rd-program-source')), findsOneWidget);
      expect(find.text('12 - Machet die Tore weit'), findsOneWidget);
      expect(find.text('19:45'), findsOneWidget);
      expect(find.text('Ändern'), findsOneWidget);
      expect(
        find.text('1 von 2 steht im Ablauf. Die Liste folgt dem Auftritt, bis du sie änderst.'),
        findsOneWidget,
      );

      // Reiter Programm: only the Ablauf, with the hint.
      await tester.tap(find.text('Programm'));
      await _settle(tester);
      expect(find.byKey(const Key('rd-program-label')), findsNothing);
      expect(find.text('1 Werk dieser Probe steht noch nicht im Ablauf'), findsOneWidget);
      expect(find.byKey(const Key('rd-plan-works-missing')), findsOneWidget);
    });

    for (final role in [Role.helper, Role.viewer]) {
      testWidgets('${role.name} cannot delete', (tester) async {
        _size(tester, const Size(393, 1400));
        await tester.pumpWidget(_Harness(role: role, editPage: true).app());
        await _settle(tester);
        await tester.tap(find.text('Bearbeiten'));
        await _settle(tester);
        expect(find.byType(RdEventEditPage), findsOneWidget);
        expect(find.text('Termin löschen'), findsNothing);
      });
    }

    for (final (name, h, shown) in [
      ('no plan', () => _Harness(), false),
      ('plan, Dirigent', () => _Harness(plan: plan), true),
      ('plan, Helfer', () => _Harness(plan: plan, role: Role.helper), true),
      ('plan, Beobachter', () => _Harness(plan: plan, role: Role.viewer), false),
    ]) {
      testWidgets('Ablauf ansehen: $name', (tester) async {
        _size(tester, const Size(393, 1400));
        await tester.pumpWidget(h().app(tab: RdEventTab.program));
        await _settle(tester);
        // Reiter Programm: the Ablauf itself (a tap opens it whole).
        expect(find.byKey(const Key('rd-plan-preview')), shown ? findsOneWidget : findsNothing);
        expect(find.text('Einspielen'), shown ? findsOneWidget : findsNothing);
      });
    }
  });

  group('Schritt 1: Ausnahmen, Personen-Sheet, Menü', () {
    // Most are there (Standard "anwesend"); Max is missing.
    List<PersonAttendance> mostlyPresent() => [
          for (final id in [1, 2, 4, 5])
            TestFactories.createPersonAttendance(id: 'pa-$id', attendanceId: 21, personId: id, status: AttendanceStatus.present),
          TestFactories.createPersonAttendance(id: 'pa-3', attendanceId: 21, personId: 3, status: AttendanceStatus.absent),
        ];

    testWidgets('Anwesenheit shows only the exceptions per voice', (tester) async {
      _size(tester, const Size(393, 852));
      await tester.pumpWidget(_Harness(rows: mostlyPresent).app(tab: RdEventTab.record));
      await _settle(tester);

      expect(find.text('Max Huber'), findsOneWidget);
      expect(find.text('Anna Berg'), findsNothing);
      expect(find.text('Alle 2 anwesend'), findsOneWidget);
      expect(find.text('1 weitere anwesend'), findsOneWidget);
      expect(find.text('1 von 2 da'), findsOneWidget);
      expect(find.text('Alle Offenen als anwesend'), findsNothing);

      await tester.tap(find.descendant(of: find.byKey(const ValueKey('rd-more-10')), matching: find.text('Zeigen')));
      await _settle(tester);
      expect(find.text('Anna Berg'), findsOneWidget);

      // Filter "Abwesend": only Max.
      await tester.tap(find.byKey(const ValueKey('rd-filter-absent')));
      await _settle(tester);
      expect(find.text('Max Huber'), findsOneWidget);
      expect(find.text('Anna Berg'), findsNothing);

      // Search shows a present person too.
      await tester.tap(find.byKey(const ValueKey('rd-filter-absent')));
      await tester.enterText(find.byKey(const Key('rd-record-search')), 'Eva');
      await _settle(tester);
      expect(find.text('Eva Wolf'), findsOneWidget);
      expect(find.text('Max Huber'), findsNothing);
    });

    testWidgets('person sheet: Aus Termin entfernen after confirming', (tester) async {
      _size(tester, const Size(393, 852));
      final rows = _rows();
      final h = _Harness(rows: () => rows);
      when(() => h.repo.deletePersonAttendance('pa-5')).thenAnswer((_) async => rows.removeWhere((r) => r.id == 'pa-5'));
      await tester.pumpWidget(h.app(tab: RdEventTab.record));
      await _settle(tester);

      await tester.tap(find.bySemanticsLabel('Weitere Status und Notiz für Eva Wolf'));
      await _settle(tester);
      expect(find.text('Zur Person'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('rd-person-remove')));
      await tester.tap(find.byKey(const Key('rd-person-remove')));
      await _settle(tester);
      await tester.tap(find.text('Entfernen'));
      await _settle(tester);
      verify(() => h.repo.deletePersonAttendance('pa-5')).called(1);
      expect(find.text('Eva Wolf'), findsNothing);
    });

    testWidgets('Helfer: no remove in the person sheet', (tester) async {
      _size(tester, const Size(393, 852));
      final h = _Harness(role: Role.helper, scope: const AttendanceGroupScope.group(30));
      await tester.pumpWidget(h.app(tab: RdEventTab.record));
      await _settle(tester);
      await tester.tap(find.bySemanticsLabel('Weitere Status und Notiz für Eva Wolf'));
      await _settle(tester);
      expect(find.byKey(const Key('rd-person-remove')), findsNothing);
    });

    testWidgets('a count of Rückmeldungen opens the Anwesenheit filtered; ••• keeps only actions', (tester) async {
      _size(tester, const Size(393, 852));
      await tester.pumpWidget(_Harness().app());
      await _settle(tester);
      await tester.tap(find.byKey(const Key('rd-event-menu')));
      await _settle(tester);
      expect(find.text('Als Excel exportieren'), findsOneWidget);
      expect(find.text('Status-Übersicht'), findsNothing);
      expect(find.text('Checkliste starten'), findsNothing);
      await tester.tap(find.text('Abbrechen'));
      await _settle(tester);

      await tester.tap(find.byKey(const Key('rd-event-count-excused')));
      await _settle(tester);
      expect(find.byKey(const ValueKey('rd-record-3')), findsOneWidget);
      expect(find.byKey(const ValueKey('rd-record-2')), findsNothing);
    });
  });
}
