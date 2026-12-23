import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/profile_providers.dart';
import 'package:attendix/core/providers/signout_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/data/repositories/profile_repository.dart';
import 'package:attendix/features/people/data/providers/parents_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/features/attendance/presentation/pages/events_page.dart';
import 'package:attendix/features/people/presentation/pages/members_page.dart';
import 'package:attendix/features/people/presentation/pages/voice_leader_page.dart';
import 'package:attendix/features/people/data/providers/voice_leader_providers.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../factories/test_factories.dart';

/// REDESIGN: the roles without the Dirigent views use the same pages in
/// the new design: Mitglieder (read-only) for Spieler/Helfer, Termine for
/// Eltern, and "Meine Stimme".

class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(super.ref) {
    state = TestFactories.createTenant(id: 7, shortName: 'SO', longName: 'Sinfonieorchester');
  }
}

String _day(int offset) {
  final d = DateTime.now().add(Duration(days: offset));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Widget _app(Widget page, List<Override> overrides) => ProviderScope(
      overrides: [
        currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref)),
        ...overrides,
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
        home: page,
      ),
    );

Person _person(int id, String first, String last, int group, {bool leader = false, String? einteilung}) =>
    TestFactories.createPerson(
      id: id,
      firstName: first,
      lastName: last,
      tenantId: 7,
      instrument: group,
      isLeader: leader,
    ).copyWith(additionalFields: einteilung == null ? null : {'einteilung': einteilung});

void main() {
  setUpAll(() async {
    await initializeDateFormatting('de');
  });

  group('Mitglieder for Spieler/Helfer (Beta)', () {
    final anna = _person(1, 'Anna', 'Berg', 1, leader: true, einteilung: 'Nord');
    final ben = _person(2, 'Ben', 'Clas', 1, einteilung: 'Süd');
    final clara = _person(3, 'Clara', 'Dorn', 2, einteilung: 'Nord');

    List<Override> overrides({bool einteilung = true, Role role = Role.player}) => [
          effectiveRoleProvider.overrideWithValue(role),
          groupsProvider.overrideWith((ref) async => [
                TestFactories.createGroup(id: 1, name: 'Flöte', index: 0).copyWith(sortOrder: 1),
                TestFactories.createGroup(id: 2, name: 'Oboe', index: 1).copyWith(sortOrder: 2),
              ]),
          realtimePlayersProvider.overrideWith((ref) => Stream.value([anna, ben, clara])),
          personExtraFieldsProvider.overrideWith((ref) async => [
                if (einteilung)
                  const ProfileExtraField(id: 'einteilung', name: 'Einteilung', type: 'select', options: ['Nord', 'Süd']),
              ]),
        ];

    testWidgets('shows registers as cards with the leader tag, no percentages', (tester) async {
      await tester.pumpWidget(_app(const RdMembersPage(), overrides()));
      await _settle(tester);

      expect(find.text('Mitglieder'), findsOneWidget);
      // Ionic "Personen (n)".
      expect(find.text('3 Personen'), findsOneWidget);
      // Same page as for the Dirigent, without its tools.
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byIcon(Icons.bar_chart_rounded), findsNothing);
      expect(find.text('Aktiv · 3'), findsNothing);
      expect(find.text('FLÖTE · 2'), findsOneWidget);
      expect(find.text('OBOE · 1'), findsOneWidget);
      expect(find.text('Anna Berg'), findsOneWidget);
      expect(find.text('SF'), findsOneWidget);
      expect(find.byTooltip('Stimmführung'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      // Read-only: rows do not open anything.
      expect(find.byIcon(Icons.chevron_right), findsNothing);
    });

    testWidgets('Einteilung segments filter the list', (tester) async {
      await tester.pumpWidget(_app(const RdMembersPage(), overrides()));
      await _settle(tester);

      expect(find.text('Alle'), findsOneWidget);
      // Rows show the Einteilung under the name while all are listed.
      expect(find.text('Süd'), findsNWidgets(2));
      await tester.tap(find.text('Süd').first);
      await _settle(tester);
      expect(find.text('Ben Clas'), findsOneWidget);
      expect(find.text('Anna Berg'), findsNothing);
      expect(find.text('Clara Dorn'), findsNothing);
      expect(find.text('FLÖTE · 1'), findsOneWidget);
    });

    testWidgets('no chips without the Einteilung field; search narrows', (tester) async {
      await tester.pumpWidget(_app(const RdMembersPage(), overrides(einteilung: false)));
      await _settle(tester);

      expect(find.text('Nord'), findsNothing);
      await tester.enterText(find.byType(TextField), 'clara');
      await _settle(tester);
      expect(find.text('Clara Dorn'), findsOneWidget);
      expect(find.text('Anna Berg'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzz');
      await _settle(tester);
      expect(find.text('Niemand passt zur Suche.'), findsOneWidget);
    });

    testWidgets('load error offers retry', (tester) async {
      await tester.pumpWidget(_app(const RdMembersPage(), [
        effectiveRoleProvider.overrideWithValue(Role.helper),
        groupsProvider.overrideWith((ref) async => const []),
        realtimePlayersProvider.overrideWith((ref) => Stream.error(Exception('offline'))),
        personExtraFieldsProvider.overrideWith((ref) async => const []),
      ]));
      await _settle(tester);
      expect(find.text('Erneut versuchen'), findsOneWidget);
    });
  });

  group('Meine Stimme (Beta)', () {
    test('rdSortVoiceMembers orders self first, then other leaders, then remaining alphabetically', () {
      final self = VoiceGroupMember(
        person: TestFactories.createPerson(id: 1, firstName: 'Zoe', lastName: 'Zahn', tenantId: 7),
        upcomingAbsences: const [],
      );
      final otherLeader = VoiceGroupMember(
        person: TestFactories.createPerson(id: 2, firstName: 'Mara', lastName: 'Meyer', tenantId: 7, isLeader: true),
        upcomingAbsences: const [],
      );
      final memberA = VoiceGroupMember(
        person: TestFactories.createPerson(id: 3, firstName: 'Anna', lastName: 'Abel', tenantId: 7),
        upcomingAbsences: const [],
      );
      final memberB = VoiceGroupMember(
        person: TestFactories.createPerson(id: 4, firstName: 'Ben', lastName: 'Bauer', tenantId: 7),
        upcomingAbsences: const [],
      );
      final sorted = rdSortVoiceMembers([memberB, otherLeader, memberA, self], selfPersonId: 1);
      expect(sorted.map((m) => m.person.id), [1, 2, 3, 4]);
    });

    test('rdOtherVoiceEmails excludes self, deduplicates case-insensitively, and builds unencoded BCC commas', () {
      final self = VoiceGroupMember(
        person: TestFactories.createPerson(id: 1, firstName: 'A', lastName: 'A', email: 'self@example.org', tenantId: 7),
        upcomingAbsences: const [],
      );
      final m1 = VoiceGroupMember(
        person: TestFactories.createPerson(id: 2, firstName: 'B', lastName: 'B', email: ' tim@example.org ', tenantId: 7),
        upcomingAbsences: const [],
      );
      final m2 = VoiceGroupMember(
        person: TestFactories.createPerson(id: 3, firstName: 'C', lastName: 'C', email: 'TIM@example.org', tenantId: 7),
        upcomingAbsences: const [],
      );
      final m3 = VoiceGroupMember(
        person: TestFactories.createPerson(id: 4, firstName: 'D', lastName: 'D', email: 'ana@example.org', tenantId: 7),
        upcomingAbsences: const [],
      );
      final invalid = VoiceGroupMember(
        person: TestFactories.createPerson(id: 5, firstName: 'E', lastName: 'E', email: 'not-an-email', tenantId: 7),
        upcomingAbsences: const [],
      );
      final emails = rdOtherVoiceEmails([self, m1, m2, m3, invalid], selfPersonId: 1);
      expect(emails, ['tim@example.org', 'ana@example.org']);
      expect(rdVoiceGroupMailUri(emails).toString(), 'mailto:?bcc=tim%40example.org,ana%40example.org');
    });

    testWidgets('highlights own account ("Du"), shows inline status lines, contact actions and scrollable detail sheet', (tester) async {
      final lea = TestFactories.createPerson(id: 1, firstName: 'Lea', lastName: 'Bach', tenantId: 7, isLeader: true)
          .copyWith(email: 'lea@example.org', phone: '0151 1111');
      final tim = TestFactories.createPerson(id: 2, firstName: 'Tim', lastName: 'Ruf', tenantId: 7)
          .copyWith(email: 'tim@example.org', phone: '0176 9876543');
      final max = TestFactories.createPerson(id: 3, firstName: 'Max', lastName: 'Alt', tenantId: 7)
          .copyWith(email: null, phone: null);
      await tester.pumpWidget(_app(const RdVoiceLeaderPage(), [
        voiceGroupNameProvider.overrideWith((ref) async => 'Flöte'),
        currentPlayerProvider.overrideWith((ref) async => lea),
        voiceGroupMembersProvider.overrideWith((ref) async => [
              VoiceGroupMember(person: max, upcomingAbsences: const []),
              VoiceGroupMember(person: tim, upcomingAbsences: [
                UpcomingAbsence(attendanceId: 9, date: DateTime(2030, 3, 4), status: 2, typeName: 'Probe'),
                UpcomingAbsence(attendanceId: 10, date: DateTime(2030, 3, 11), status: 5, typeName: 'Konzert'),
              ]),
              VoiceGroupMember(person: lea, upcomingAbsences: const []),
            ]),
      ]));
      await _settle(tester);

      expect(find.text('Meine Stimme'), findsOneWidget);
      expect(find.textContaining('Flöte · '), findsOneWidget);
      expect(find.text('Lea Bach'), findsOneWidget);
      expect(find.text('Du'), findsOneWidget);
      expect(find.text('Stimmführung'), findsOneWidget);
      // Inline status line shows clear status label + event + extra count.
      expect(find.textContaining('Entschuldigt', findRichText: true), findsOneWidget);
      expect(find.textContaining('Probe', findRichText: true), findsOneWidget);
      expect(find.textContaining('+1', findRichText: true), findsOneWidget);
      // No noisy "Keine Kontaktdaten hinterlegt" in the list itself.
      expect(find.text('Keine Kontaktdaten hinterlegt'), findsNothing);
      // Own row is sorted first and has no self-call / self-mail buttons.
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('rd-voice-1'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const ValueKey('rd-voice-3'))).dy),
      );
      expect(find.byKey(const ValueKey('rd-voice-call-1')), findsNothing);
      expect(find.byKey(const ValueKey('rd-voice-mail-1')), findsNothing);
      // Other member with phone & e-mail gets both action buttons + header "Anschreiben".
      expect(find.byKey(const ValueKey('rd-voice-call-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('rd-voice-mail-2')), findsOneWidget);
      expect(find.byKey(const Key('rd-voice-mail-all')), findsOneWidget);

      // Tapping a member row opens the scrollable detail sheet with full contact data & all notices.
      await tester.tap(find.text('Tim Ruf'));
      await tester.pumpAndSettle();
      expect(find.text('tim@example.org'), findsOneWidget);
      expect(find.text('0176 9876543'), findsOneWidget);
      expect(find.text('Verspätet'), findsOneWidget);
      Navigator.of(tester.element(find.text('tim@example.org'))).pop();
      await tester.pumpAndSettle();

      // Tapping a member without contact data shows the fallback hint inside the sheet.
      await tester.tap(find.text('Max Alt'));
      await tester.pumpAndSettle();
      expect(find.text('Keine Kontaktdaten hinterlegt'), findsOneWidget);
    });

    testWidgets('hides "Anschreiben" when no other member has an e-mail', (tester) async {
      final lea = TestFactories.createPerson(id: 1, firstName: 'Lea', lastName: 'Bach', tenantId: 7, isLeader: true)
          .copyWith(email: 'lea@example.org');
      final tim = TestFactories.createPerson(id: 2, firstName: 'Tim', lastName: 'Ruf', tenantId: 7)
          .copyWith(email: null, phone: null);
      await tester.pumpWidget(_app(const RdVoiceLeaderPage(), [
        voiceGroupNameProvider.overrideWith((ref) async => 'Flöte'),
        currentPlayerProvider.overrideWith((ref) async => lea),
        voiceGroupMembersProvider.overrideWith((ref) async => [
              VoiceGroupMember(person: lea, upcomingAbsences: const []),
              VoiceGroupMember(person: tim, upcomingAbsences: const []),
            ]),
      ]));
      await _settle(tester);

      expect(find.byKey(const Key('rd-voice-mail-all')), findsNothing);
    });

    testWidgets('no own profile shows the hint', (tester) async {
      await tester.pumpWidget(_app(const RdVoiceLeaderPage(), [
        voiceGroupNameProvider.overrideWith((ref) async => null),
        currentPlayerProvider.overrideWith((ref) async => null),
        voiceGroupMembersProvider.overrideWith((ref) async => const []),
      ]));
      await _settle(tester);
      expect(find.byIcon(Icons.person_off_outlined), findsOneWidget);
    });
  });

  group('Termine for Eltern (Beta)', () {
    final mia = TestFactories.createPerson(id: 11, firstName: 'Mia', lastName: 'Kurz', tenantId: 7);
    final ben = TestFactories.createPerson(id: 12, firstName: 'Ben', lastName: 'Kurz', tenantId: 7);

    ChildPersonAttendance att(int attendanceId, Person child, String date,
            {AttendanceStatus status = AttendanceStatus.neutral, String? info, int? days}) =>
        ChildPersonAttendance(
          id: '$attendanceId-${child.id}',
          personId: child.id,
          attendanceId: attendanceId,
          status: status,
          date: date,
          typeInfo: info,
          childId: child.id!,
          childName: '${child.firstName} ${child.lastName}',
          childFirstName: child.firstName,
          place: 'Gemeindehaus',
          durationDays: days,
        );

    List<Override> overrides({int? pending}) => [
          effectiveRoleProvider.overrideWithValue(Role.parent),
          parentChildrenProvider.overrideWith((ref) async => [mia, ben]),
          childrenAttendancesProvider.overrideWith((ref) async => [
                att(1, mia, _day(3), info: 'Kinderchor'),
                att(1, ben, _day(3), status: AttendanceStatus.present, info: 'Kinderchor'),
                att(2, mia, _day(-14), status: AttendanceStatus.present, info: 'Probe alt'),
                att(2, ben, _day(-14), status: AttendanceStatus.absent, info: 'Probe alt'),
              ]),
          attendanceTypesProvider.overrideWith((ref) async => const []),
          currentSongsProvider.overrideWith((ref) async => const []),
          if (pending != null) pendingAttendanceIdProvider.overrideWith((ref) => pending),
        ];

    testWidgets('same Termine page as Spieler: card with one answer row per open child', (tester) async {
      await tester.pumpWidget(_app(const RdEventsPage(), overrides()));
      await _settle(tester);

      expect(find.text('Termine'), findsOneWidget);
      expect(find.text('Kinderchor'), findsOneWidget);
      expect(find.text('Mia'), findsWidgets);
      // Mia is open, Ben already said yes.
      expect(find.text('Ist dabei'), findsOneWidget);
      expect(find.text('Kann nicht'), findsOneWidget);
      expect(find.text('Doch absagen'), findsOneWidget);
      expect(find.text('Kommend'), findsOneWidget);
      // "1 Termin wartet auf deine Antwort", like for Spieler.
      expect(find.textContaining('wartet'), findsOneWidget);
      expect(find.text('Probe alt'), findsNothing);
    });

    testWidgets('Vergangen shows the status of each child', (tester) async {
      await tester.pumpWidget(_app(const RdEventsPage(), overrides()));
      await _settle(tester);

      await tester.tap(find.text('Vergangen'));
      await _settle(tester);
      expect(find.text('Probe alt'), findsOneWidget);
      // Rates of the children and the status line of the Termin.
      expect(find.textContaining('Mia · 100 %'), findsOneWidget);
      expect(find.text('Mia ✓ · Ben ✕'), findsOneWidget);
      expect(find.text('Kinderchor'), findsNothing);
    });

    testWidgets('a notification opens its Termin as a sheet', (tester) async {
      await tester.pumpWidget(_app(const RdEventsPage(), overrides(pending: 1)));
      await _settle(tester);

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Kinderchor'), findsNWidgets(2));
      // "Alle Kinder" like the old portal: one answer for every child.
      expect(find.text('Alle Kinder'), findsOneWidget);
    });

    testWidgets('a failed reload keeps the notification and shows retry', (tester) async {
      await tester.pumpWidget(_app(const RdEventsPage(), [
        effectiveRoleProvider.overrideWithValue(Role.parent),
        parentChildrenProvider.overrideWith((ref) async => [mia, ben]),
        childrenAttendancesProvider.overrideWith((ref) async => throw Exception('offline')),
        attendanceTypesProvider.overrideWith((ref) async => const []),
        currentSongsProvider.overrideWith((ref) async => const []),
        pendingAttendanceIdProvider.overrideWith((ref) => 1),
      ]));
      await _settle(tester);

      expect(find.text('Erneut versuchen'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      final container = ProviderScope.containerOf(tester.element(find.byType(RdEventsPage)));
      expect(container.read(pendingAttendanceIdProvider), 1);
    });

    testWidgets('answered children keep the changes of the old page', (tester) async {
      await tester.pumpWidget(_app(const RdEventsPage(), [
        effectiveRoleProvider.overrideWithValue(Role.parent),
        parentChildrenProvider.overrideWith((ref) async => [mia, ben]),
        childrenAttendancesProvider.overrideWith((ref) async => [
              // Excused: Zusage or another reason / late.
              att(1, mia, _day(3), status: AttendanceStatus.excused, info: 'Kinderchor'),
              // Late: Zusage or cancel.
              att(1, ben, _day(3), status: AttendanceStatus.late, info: 'Kinderchor'),
            ]),
        attendanceTypesProvider.overrideWith((ref) async => const []),
        currentSongsProvider.overrideWith((ref) async => const []),
      ]));
      await _settle(tester);
      // All answered: the card shows the status line, the sheet the changes.
      await tester.tap(find.text('Kinderchor'));
      await _settle(tester);

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Doch dabei'), findsNWidgets(2));
      expect(find.text('Ändern'), findsOneWidget);
      expect(find.text('Doch absagen'), findsOneWidget);
    });

    testWidgets('multi-day Termine show their date range', (tester) async {
      await tester.pumpWidget(_app(const RdEventsPage(), [
        effectiveRoleProvider.overrideWithValue(Role.parent),
        parentChildrenProvider.overrideWith((ref) async => [mia]),
        childrenAttendancesProvider.overrideWith((ref) async => [
              att(1, mia, _day(3), info: 'Freizeit', days: 3),
            ]),
        attendanceTypesProvider.overrideWith((ref) async => const []),
        currentSongsProvider.overrideWith((ref) async => const []),
      ]));
      await _settle(tester);

      expect(find.textContaining(' - '), findsOneWidget);
    });

    testWidgets('without linked children shows the hint', (tester) async {
      await tester.pumpWidget(_app(const RdEventsPage(), [
        effectiveRoleProvider.overrideWithValue(Role.parent),
        parentChildrenProvider.overrideWith((ref) async => const []),
        childrenAttendancesProvider.overrideWith((ref) async => const []),
        attendanceTypesProvider.overrideWith((ref) async => const []),
        currentSongsProvider.overrideWith((ref) async => const []),
      ]));
      await _settle(tester);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
    });
  });
}
