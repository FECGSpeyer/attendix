import 'dart:async';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/providers/dashboard_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/message_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/team_org_providers.dart' show teamOrgEnabledProvider;
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/core/utils/dashboard_utils.dart';
import 'package:attendix/data/models/dashboard/dashboard_models.dart' show DashboardSongEntry;
import 'package:attendix/features/attendance/data/providers/events_providers.dart';
import 'package:attendix/features/today/data/providers/today_layout_providers.dart';
import 'package:attendix/features/today/data/providers/today_providers.dart';
import 'package:attendix/features/today/data/today_layout.dart';
import 'package:attendix/features/today/presentation/pages/today_page.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../factories/test_factories.dart';
import '../../mocks/supabase_mocks.dart';

/// "Heute anpassen": the Leitung shows, hides and orders the parts of
/// "Heute" (the flexibility of the old dashboard).
void main() {
  group('layout logic', () {
    test('defaults: the Heute so far, the old cards switched off', () {
      final cards = defaultTodayCards();
      expect(cards.map((c) => c.id), TodayCardIds.all);
      expect(cards.first.id, TodayCardIds.myTasks);
      expect(cards.where((c) => !c.visible).map((c) => c.id),
          unorderedEquals([TodayCardIds.absences, TodayCardIds.memberChanges]));
    });

    test('merge keeps the stored order, appends new parts, drops unknown and doubled ids', () {
      final merged = mergeTodayCards([
        {'id': 'absences', 'visible': true},
        {'id': 'next-event', 'visible': false},
        {'id': 'gone', 'visible': true},
        {'id': 'absences', 'visible': false},
        'junk',
      ]);
      expect(merged.take(2), [
        const TodayCard(TodayCardIds.absences),
        const TodayCard(TodayCardIds.nextEvent, visible: false),
      ]);
      expect(merged.map((c) => c.id).toSet(), TodayCardIds.all.toSet());
      expect(merged.length, TodayCardIds.all.length);
      // Appended with their default.
      expect(merged.firstWhere((c) => c.id == TodayCardIds.memberChanges).visible, isFalse);
      expect(merged.firstWhere((c) => c.id == TodayCardIds.attention).visible, isTrue);
    });

    test('the dropped part "Werke des nächsten Termins" is ignored when stored', () {
      final merged = mergeTodayCards([
        {'id': 'next-works', 'visible': true},
        {'id': 'current-songs', 'visible': false},
      ]);
      expect(merged.map((c) => c.id), isNot(contains('next-works')));
      expect(merged.first, const TodayCard(TodayCardIds.currentSongs, visible: false));
    });

    test('nothing or garbage stored: defaults', () {
      expect(mergeTodayCards(null), defaultTodayCards());
      expect(mergeTodayCards('x'), defaultTodayCards());
      expect(mergeTodayCards(const []), defaultTodayCards());
    });

    test('parts by role and Teamorganisation', () {
      final all = defaultTodayCards();
      final lead = availableTodayCards(all, role: Role.responsible, teamOrgEnabled: true).map((c) => c.id);
      expect(lead, TodayCardIds.all);
      final helper = availableTodayCards(all, role: Role.helper, teamOrgEnabled: false).map((c) => c.id);
      expect(helper, [TodayCardIds.nextEvent, TodayCardIds.nextPlan, TodayCardIds.currentSongs]);
    });

    test('reorder moves among the available parts, the rest stays at the end', () {
      final all = defaultTodayCards();
      final helper = availableTodayCards(all, role: Role.helper, teamOrgEnabled: false);
      // Aktuelle Werke to the top (onReorderItem: index after removal).
      final moved = reorderTodayCards(all, helper, 2, 0);
      expect(moved.take(3).map((c) => c.id), [TodayCardIds.currentSongs, TodayCardIds.nextEvent, TodayCardIds.nextPlan]);
      expect(moved.length, all.length);
      expect(moved.skip(3).map((c) => c.id), isNot(contains(TodayCardIds.currentSongs)));
      expect(reorderTodayCards(all, helper, 9, 0), same(all));
    });
  });

  group('saving', () {
    late MockGoTrueClient auth;
    late Completer<UserResponse> pending;

    setUpAll(() => registerFallbackValue(UserAttributes()));

    setUp(() {
      auth = MockGoTrueClient();
      pending = Completer<UserResponse>();
      when(() => auth.currentUser).thenReturn(User(
        id: 'user-a',
        appMetadata: const {},
        userMetadata: const {
          'todayCards_7': [
            {'id': 'absences', 'visible': true},
          ],
        },
        aud: 'authenticated',
        createdAt: '2026-01-01T00:00:00Z',
      ));
      when(() => auth.updateUser(any())).thenAnswer((_) => pending.future);
    });

    ProviderContainer container() {
      final c = ProviderContainer(overrides: [
        supabaseAuthProvider.overrideWithValue(auth),
        currentAuthUserIdProvider.overrideWithValue('user-a'),
        currentTenantIdProvider.overrideWith((ref) => 7),
        effectiveRoleProvider.overrideWithValue(Role.admin),
        teamOrgEnabledProvider.overrideWithValue(false),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    test('reads the layout of this group from the account', () {
      final c = container();
      expect(c.read(todayLayoutNotifierProvider).first, const TodayCard(TodayCardIds.absences));
      expect(c.read(visibleTodayCardsProvider).first, TodayCardIds.absences);
      // No Teamorganisation: no "Meine Aufgaben".
      expect(c.read(visibleTodayCardsProvider), isNot(contains(TodayCardIds.myTasks)));
    });

    test('a switch sends only todayCards_<tenantId>', () async {
      final c = container();
      final save = c.read(todayLayoutNotifierProvider.notifier).setVisible(TodayCardIds.memberChanges, true);
      expect(c.read(visibleTodayCardsProvider), contains(TodayCardIds.memberChanges));
      pending.complete(UserResponse.fromJson(const {}));
      await save;
      final sent = verify(() => auth.updateUser(captureAny())).captured.single as UserAttributes;
      final data = sent.data! as Map<String, dynamic>;
      expect(data.keys, ['todayCards_7']);
      final list = data['todayCards_7'] as List;
      expect(list.first, {'id': 'absences', 'visible': true});
      expect(list.any((e) => e['id'] == 'member-changes' && e['visible'] == true), isTrue);
    });

    test('a failed save rolls back', () async {
      final c = container();
      final before = c.read(todayLayoutNotifierProvider);
      final save = c.read(todayLayoutNotifierProvider.notifier).reset();
      pending.completeError(Exception('offline'));
      await expectLater(save, throwsException);
      expect(c.read(todayLayoutNotifierProvider), before);
    });
  });

  group('Heute', () {
    setUpAll(() async {
      await initializeDateFormatting('de_DE');
      await initializeDateFormatting('de');
    });

    testWidgets('the chosen parts in their order, hidden ones gone, the sheet switches', (tester) async {
      _size(tester, const Size(393, 1400));
      final layout = _FakeLayout([
        const TodayCard(TodayCardIds.absences),
        const TodayCard(TodayCardIds.nextEvent),
        const TodayCard(TodayCardIds.attention, visible: false),
        const TodayCard(TodayCardIds.memberChanges, visible: false),
        const TodayCard(TodayCardIds.currentSongs),
      ]);
      await tester.pumpWidget(_app(layout));
      await _settle(tester);

      expect(find.text('Abwesenheiten'), findsOneWidget);
      expect(find.text('Anna Becker'), findsOneWidget);
      expect(find.text('Gesamtprobe'), findsOneWidget);
      expect(find.text('Braucht deine Aufmerksamkeit'), findsNothing);
      expect(find.text('Neu dabei und ausgetreten'), findsNothing);
      await tester.scrollUntilVisible(find.text('Aktuelle Werke'), 200);
      expect(find.text('Halleluja'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Abwesenheiten')).dy,
          lessThan(tester.getTopLeft(find.text('Gesamtprobe')).dy));

      await tester.ensureVisible(find.byKey(const Key('rd-today-customize')));
      await tester.tap(find.byKey(const Key('rd-today-customize')));
      await _settle(tester);
      expect(find.text('Neu dabei und ausgetreten'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rd-today-card-switch-member-changes')));
      await _settle(tester);
      expect(layout.writes.last.firstWhere((c) => c.id == TodayCardIds.memberChanges).visible, isTrue);

      await tester.tap(find.text('Fertig'));
      await _settle(tester);
      expect(find.text('Neu dabei und ausgetreten'), findsOneWidget);
      expect(find.text('Jonas Klein'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('everything switched off: a hint with the way back', (tester) async {
      _size(tester, const Size(393, 852));
      final layout = _FakeLayout([
        for (final id in TodayCardIds.all) TodayCard(id, visible: false),
      ]);
      await tester.pumpWidget(_app(layout));
      await _settle(tester);
      expect(find.text('Auf „Heute“ ist alles ausgeblendet.'), findsOneWidget);
      expect(find.text('Gesamtprobe'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}

class _FakeLayout extends TodayLayoutNotifier {
  _FakeLayout(this.initial);

  final List<TodayCard> initial;
  final writes = <List<TodayCard>>[];

  @override
  List<TodayCard> build() => mergeTodayCards([for (final c in initial) c.toJson()]);

  @override
  Future<void> setCards(List<TodayCard> cards) async {
    writes.add(cards);
    state = cards;
  }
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

Widget _app(_FakeLayout layout) {
  final anna = TestFactories.createPerson(id: 41, firstName: 'Anna', lastName: 'Becker', tenantId: 7);
  final jonas = TestFactories.createPerson(id: 42, firstName: 'Jonas', lastName: 'Klein', tenantId: 7);
  return ProviderScope(
    overrides: [
      initialRedesignSettingsProvider.overrideWithValue(const RedesignSettings(world: RdFarbwelt.petrol)),
      effectiveRoleProvider.overrideWithValue(Role.admin),
      isApplicantProvider.overrideWithValue(false),
      currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref)),
      userTenantsProvider.overrideWith((ref) async => const []),
      unreadNotificationCountProvider.overrideWith((ref) async => 0),
      userNotificationsRealtimeProvider.overrideWith((ref) {}),
      currentSelfServicePlayerProvider.overrideWith((ref) async => null),
      attendanceTypesProvider.overrideWith((ref) async => const []),
      realtimeAttendanceListProvider.overrideWith((ref) async => [
            TestFactories.createAttendance(id: 21, date: _day(1), typeInfo: 'Gesamtprobe'),
          ]),
      rdAttendanceCountsProvider.overrideWith((ref, id) async => const RdStatusCounts(present: 4)),
      pendingPlayersProvider.overrideWith((ref) async => [TestFactories.createPerson(id: 9)]),
      criticalPlayersProvider.overrideWith((ref) async => const []),
      rdUnrecordedProvider.overrideWith((ref) async => const []),
      dashboardBirthdaysProvider.overrideWith((ref) async => const []),
      teamOrgEnabledProvider.overrideWithValue(false),
      todayLayoutNotifierProvider.overrideWith(() => layout),
      todayAbsencesProvider.overrideWith((ref) async => [
            AbsenceEntry(
              person: anna,
              firstName: 'Anna',
              lastName: 'Becker',
              fromDate: _day(-2),
              untilDate: _day(3),
              reason: 'Urlaub',
              isPause: false,
            ),
          ]),
      todayCurrentSongsProvider.overrideWith((ref) async => [
            DashboardSongEntry(songId: 5, name: 'Halleluja', number: 12, dateLabel: '', date: _day(1), typeLabel: 'Gesamtprobe'),
          ]),
      todayMemberChangesProvider.overrideWith(
        (ref) async => [MemberChange(person: jonas, date: DateTime.now(), joined: true)],
      ),
    ],
    child: MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
      home: const Scaffold(body: RdTodayPage()),
    ),
  );
}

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
