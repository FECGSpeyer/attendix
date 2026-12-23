// Golden images of the main pages in the new design (Beta).
// How to add or renew one: test/golden/README.md.
@Tags(['golden'])
library;

import 'dart:typed_data';

import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_detail_providers.dart';
import 'package:attendix/core/providers/attendance_providers.dart';
import 'package:attendix/core/providers/attendance_rate_filter_providers.dart';
import 'package:attendix/core/providers/player_absence_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/signout_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/features/attendance/data/providers/events_providers.dart';
import 'package:attendix/features/today/data/providers/today_providers.dart';
import 'package:attendix/features/today/data/providers/today_layout_providers.dart';
import 'package:attendix/features/today/data/today_layout.dart';
import 'package:attendix/features/today/presentation/widgets/today_cards.dart' show showRdTodayCustomizeSheet;
import 'package:attendix/core/utils/dashboard_utils.dart' show AbsenceEntry, MemberChange;
import 'package:attendix/data/models/dashboard/dashboard_models.dart' show DashboardSongEntry;
import 'package:attendix/features/attendance/presentation/pages/event_page.dart';
import 'package:attendix/features/attendance/presentation/pages/events_page.dart';
import 'package:attendix/features/settings/presentation/pages/manage_page.dart';
import 'package:attendix/features/profile/presentation/pages/me_page.dart';
import 'package:attendix/features/practice/data/microphone.dart';
import 'package:attendix/features/practice/data/tuner_instruments.dart';
import 'package:attendix/features/practice/data/tuner_providers.dart';
import 'package:attendix/features/practice/presentation/pages/metronome_page.dart';
import 'package:attendix/features/practice/presentation/pages/tuner_page.dart';
import 'package:attendix/features/people/presentation/pages/members_page.dart';
import 'package:attendix/features/today/presentation/pages/today_page.dart';
import 'package:attendix/features/songs/presentation/pages/works_page.dart';
import 'package:attendix/shared/shell/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'support/golden_harness.dart';
import 'support/golden_world.dart';

const _look = GoldenLook.beta;

Widget _shell(Widget child) => RdShell(child: child);

/// What the leaders' pages show.
List<Override> _leader() => [
      ...worldOverrides(),
      realtimeAttendanceListProvider.overrideWith((ref) async => worldAttendances),
      realtimePlayersProvider.overrideWith((ref) => Stream.value(worldPersons)),
      realtimePendingPlayersProvider.overrideWith((ref) => Stream.value(const [])),
      playersProvider.overrideWith((ref) async => worldPersons),
      playerAttendancePercentagesProvider.overrideWith((ref) async => worldPercentages),
      listAttendancePercentagesProvider.overrideWith((ref) async => worldPercentages),
      playerAbsencesProvider.overrideWith((ref) async => const []),
      currentSelfServicePlayerProvider.overrideWith((ref) async => worldPersons.first),
      rdAttendanceCountsProvider.overrideWith((ref, id) async => _counts),
      rdUpcomingCountsProvider.overrideWith((ref) async => const {21: _counts, 22: RdStatusCounts(present: 2, open: 1)}),
      songsProvider.overrideWith((ref) async => worldSongs),
    ];

/// "Heute" shows today's date: a fixed day takes its place.
Map<String, String> _today() => {DateFormat('EEEE, d. MMMM', 'de').format(DateTime.now()): 'Donnerstag, 1. Januar'};

/// A Termin of [worldAttendances] as the member's own list has it.
CrossTenantPersonAttendance _own(int attendanceId, AttendanceStatus status) {
  final attendance = worldAttendances.firstWhere((a) => a.id == attendanceId);
  return CrossTenantPersonAttendance(
    id: '$attendanceId',
    attendanceId: attendanceId,
    status: status,
    date: attendance.date,
    typeInfo: attendance.typeInfo,
    startTime: attendance.startTime,
    endTime: attendance.endTime,
    place: 'Probenraum',
    tenantId: worldTenantId,
    tenantName: 'SO',
    tenantColor: 'primary',
  );
}

const _counts = RdStatusCounts(present: 6, lateAnnounced: 1, excused: 1, open: 2);

void main() {
  testWidgets('Mitglieder', (tester) async {
    await pumpGolden(
      tester,
      const RdMembersPage(),
      look: _look,
      path: '/mitglieder',
      shell: _shell,
      overrides: _leader(),
    );
    await expectGolden(tester, _look, 'mitglieder');
  });

  testWidgets('Heute', (tester) async {
    await pumpGolden(tester, const RdTodayPage(), look: _look, path: '/heute', shell: _shell, overrides: _leader());
    await expectGolden(tester, _look, 'heute', replace: _today());
  });

  testWidgets('Heute angepasst', (tester) async {
    await pumpGolden(tester, const RdTodayPage(), look: _look, path: '/heute', shell: _shell, overrides: _customized());
    await expectGolden(tester, _look, 'heute_angepasst', replace: _today());
  });

  testWidgets('Heute anpassen', (tester) async {
    await pumpGolden(tester, const RdTodayPage(), look: _look, path: '/heute', shell: _shell, overrides: _customized());
    showRdTodayCustomizeSheet(tester.element(find.byType(RdTodayPage)));
    await settle(tester);
    await expectGolden(tester, _look, 'heute_anpassen', replace: _today());
  });

  testWidgets('Termine', (tester) async {
    await pumpGolden(tester, const RdEventsPage(), look: _look, path: '/termine', shell: _shell, overrides: _leader());
    await expectGolden(tester, _look, 'termine');
  });

  testWidgets('Termin', (tester) async {
    await pumpGolden(
      tester,
      const RdEventPage(attendanceId: 21),
      look: _look,
      path: '/termine/21',
      overrides: [
        ..._leader(),
        attendanceDetailProvider.overrideWith((ref, id) async => worldAttendances.first),
        attendanceTypeForAttendanceProvider.overrideWith((ref, id) async => worldTypes.first),
        personAttendancesForAttendanceProvider.overrideWith((ref, id) async => worldAnswers),
        filteredPersonsForAttendanceProvider.overrideWith((ref, id) async => worldPersons),
        rdOpenPersonsProvider.overrideWith((ref, id) async => rdOpenPersons(worldAnswers, worldPersons)),
      ],
    );
    await expectGolden(tester, _look, 'termin');
  });

  testWidgets('Heute als Mitglied', (tester) async {
    await pumpGolden(
      tester,
      const RdTodayPage(),
      look: _look,
      path: '/heute',
      shell: _shell,
      overrides: [
        ...worldOverrides(role: Role.player),
        currentSelfServicePlayerProvider.overrideWith((ref) async => worldPersons[1]),
        signoutDataProvider.overrideWith((ref) async => SignoutData(
              current: _own(21, AttendanceStatus.neutral),
              upcoming: [_own(22, AttendanceStatus.present), _own(23, AttendanceStatus.excused)],
              percentage: 88,
            )),
      ],
    );
    await expectGolden(tester, _look, 'heute_mitglied', replace: _today());
  });

  testWidgets('Werke', (tester) async {
    await pumpGolden(tester, const RdWorksPage(), look: _look, path: '/werke', shell: _shell, overrides: _leader());
    await expectGolden(tester, _look, 'werke');
  });

  testWidgets('Ich', (tester) async {
    await pumpGolden(tester, const RdMePage(), look: _look, path: '/ich', shell: _shell, overrides: _leader());
    await expectGolden(tester, _look, 'ich');
  });

  testWidgets('Metronom', (tester) async {
    await pumpGolden(tester, const MetronomePage(), look: _look, path: '/ich/metronom', shell: _shell, overrides: _leader());
    await expectGolden(tester, _look, 'metronom');
  });

  testWidgets('Stimmgerät', (tester) async {
    await pumpGolden(tester, const TunerPage(), look: _look, path: '/ich/stimmgeraet', shell: _shell, overrides: [
      ..._leader(),
      tunerMicrophoneFactoryProvider.overrideWithValue(_SilentMic.new),
      tunerInstrumentProvider.overrideWithValue(tunerInstrumentById('violin')),
    ]);
    await expectGolden(tester, _look, 'stimmgeraet');
  });

  testWidgets('Verwaltung', (tester) async {
    await pumpGolden(tester, const RdManagePage(), look: _look, path: '/ich/verwaltung', overrides: _leader());
    await expectGolden(tester, _look, 'verwaltung');
  });
}

/// Microphone that hears nothing (the Stimmgerät waits for a tone).
class _SilentMic implements TunerMicrophone {
  @override
  int get sampleRate => 44100;

  @override
  Future<Stream<Float64List>> start() async => const Stream.empty();

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

/// "Heute anpassen": Abwesenheiten first, "Neu dabei und ausgetreten"
/// switched on, "Braucht deine Aufmerksamkeit" off.
class _CustomLayout extends TodayLayoutNotifier {
  @override
  List<TodayCard> build() => mergeTodayCards([
        const TodayCard(TodayCardIds.absences).toJson(),
        const TodayCard(TodayCardIds.nextEvent).toJson(),
        const TodayCard(TodayCardIds.currentSongs).toJson(),
        const TodayCard(TodayCardIds.memberChanges).toJson(),
        const TodayCard(TodayCardIds.attention, visible: false).toJson(),
      ]);

  @override
  Future<void> setCards(List<TodayCard> cards) async => state = cards;
}

List<Override> _customized() {
  // This year: the absences read "28.02." without a year, every year.
  final now = DateTime(DateTime.now().year, 3, 2);
  String day(int offset) => DateFormat('yyyy-MM-dd').format(now.add(Duration(days: offset)));
  // "in 3 Tagen" counts from the real today: the same picture every day.
  String soon(int offset) => DateFormat('yyyy-MM-dd').format(DateTime.now().add(Duration(days: offset)));
  return [
    ..._leader(),
    todayLayoutNotifierProvider.overrideWith(_CustomLayout.new),
    todayAbsencesProvider.overrideWith((ref) async => [
          AbsenceEntry(
            person: worldPersons[1],
            firstName: worldPersons[1].firstName,
            lastName: worldPersons[1].lastName,
            fromDate: day(-2),
            untilDate: day(-2),
            reason: 'Krank',
            isPause: false,
          ),
          AbsenceEntry(
            person: worldPersons[2],
            firstName: worldPersons[2].firstName,
            lastName: worldPersons[2].lastName,
            fromDate: day(-20),
            untilDate: '',
            reason: 'Auslandssemester',
            isPause: true,
          ),
        ]),
    todayCurrentSongsProvider.overrideWith((ref) async => [
          DashboardSongEntry(songId: 1, name: 'Halleluja', number: 12, dateLabel: '', date: soon(3), typeLabel: 'Gesamtprobe', conductorName: 'Anna Berg'),
          DashboardSongEntry(songId: 2, name: 'Ave verum corpus', number: 7, prefix: 'P', dateLabel: '', date: soon(3), typeLabel: 'Gesamtprobe'),
          DashboardSongEntry(songId: 3, name: 'Abendlied', dateLabel: '', date: soon(10), typeLabel: 'Konzert'),
        ]),
    todayMemberChangesProvider.overrideWith((ref) async => [
          MemberChange(person: worldPersons[3], date: DateTime.now().subtract(const Duration(days: 5)), joined: true),
        ]),
  ];
}
