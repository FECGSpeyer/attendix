// Data of a group for the desktop "Heute" of the Leitung: a next Termin
// with Ablauf and Werke, later Termine with answers, holidays, birthdays
// and everything "Zu erledigen" lists. Dates count from today.
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/dashboard_providers.dart';
import 'package:attendix/core/providers/holiday_providers.dart';
import 'package:attendix/core/providers/plan_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/providers/team_org_providers.dart';
import 'package:attendix/core/services/holiday_service.dart';
import 'package:attendix/core/utils/dashboard_utils.dart';
import 'package:attendix/data/models/attendance/attendance.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/attendance/data/providers/event_works_providers.dart';
import 'package:attendix/features/attendance/data/providers/events_providers.dart';
import 'package:attendix/features/attendance/presentation/widgets/songs_selection_sheet.dart';
import 'package:attendix/features/today/data/providers/today_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../factories/test_factories.dart';
import '../golden/support/golden_world.dart';

DateTime get _today {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// Calendar days (not 24-hour steps: no shift at a clock change).
DateTime todayDesktopDate(int days) => DateTime(_today.year, _today.month, _today.day + days);

String todayDesktopDay(int days) => DateFormat('yyyy-MM-dd').format(todayDesktopDate(days));

Person _p(int id, String first, String last) =>
    TestFactories.createPerson(id: id, firstName: first, lastName: last, tenantId: worldTenantId, instrument: 1);

final todayDesktopCritical = [_p(201, 'Liane', 'Betz'), _p(202, 'Naemie', 'Friesen'), _p(203, 'Jakob', 'Wiens'), _p(204, 'Lea', 'Penner')];
final _pending = [_p(211, 'Mia', 'Klassen'), _p(212, 'Noah', 'Unger')];
final _open = [
  for (final (i, n) in ['Lena', 'Tim', 'Ruben', 'Sara', 'Elias', 'Hanna', 'Paul', 'Lisa', 'David'].indexed) _p(220 + i, n, 'Dyck'),
];

const todayDesktopTypes = <AttendanceType>[
  AttendanceType(id: 't-probe', name: 'Probe', startTime: '17:50', endTime: '19:30', manageSongs: true),
  AttendanceType(id: 't-vortrag', name: 'Vortrag', startTime: '10:00', endTime: '12:00', manageSongs: true),
  AttendanceType(id: 't-we', name: 'Probenwochenende', durationDays: 2),
];

const _plan = <String, dynamic>{
  'time': '17:50',
  'end': '19:30',
  'fields': [
    {'id': 'a', 'name': 'Einspielen & Stimmen', 'time': '10'},
    {'id': '1', 'name': 'Tochter Zion', 'time': '30', 'songId': 1},
    {'id': '2', 'name': 'Hallelujah', 'time': '30', 'songId': 2},
    {'id': 'b', 'name': 'Ansagen', 'time': '10'},
    {'id': '3', 'name': 'O du fröhliche', 'time': '15', 'songId': 3},
    {'id': 'c', 'name': 'Abschluss', 'time': '5'},
  ],
};

/// [empty]: nothing to do (no unrecorded Termin, registration, Problemfall,
/// due task or open answer). [prepTasks]: due Vorbereitung tasks of the
/// Vortrag. [remindDeadlineDays]: answer deadline of the Vortrag.
List<Attendance> todayDesktopAttendances({bool empty = false, int prepTasks = 1, int remindDeadlineDays = 6}) => [
      TestFactories.createAttendance(id: 101, tenantId: worldTenantId, date: todayDesktopDay(5), typeId: 't-probe', typeInfo: 'Probe', startTime: '17:50', endTime: '19:30')
          .copyWith(place: 'Gemeindehaus, großer Saal', plan: _plan, songs: const [1, 2, 3]),
      TestFactories.createAttendance(id: 102, tenantId: worldTenantId, date: todayDesktopDay(10), typeId: 't-vortrag', typeInfo: 'Vortrag', startTime: '10:00', endTime: '12:00').copyWith(
        place: 'Gottesdienst',
        deadline: '${todayDesktopDay(remindDeadlineDays)}T18:00:00',
        checklist: empty
            ? const []
            : [
                for (var i = 0; i < prepTasks; i++)
                  ChecklistItem(
                    id: 'c$i',
                    text: i == 0 ? 'Noten kopieren' : 'Aufgabe $i',
                    dueDate: DateTime.now().add(Duration(hours: 20 + i)).toIso8601String(),
                  ),
              ],
      ),
      TestFactories.createAttendance(id: 103, tenantId: worldTenantId, date: todayDesktopDay(26), typeId: 't-probe', typeInfo: 'Probe', startTime: '17:50', endTime: '19:30'),
      TestFactories.createAttendance(id: 104, tenantId: worldTenantId, date: todayDesktopDay(30), typeId: 't-we', typeInfo: 'Probenwochenende')
          .copyWith(durationDays: 2, place: 'Freizeitheim', deadline: '${todayDesktopDay(16)}T18:00:00'),
      TestFactories.createAttendance(id: 90, tenantId: worldTenantId, date: todayDesktopDay(-2), typeId: 't-probe', typeInfo: 'Probe', startTime: '17:50', endTime: '19:30'),
    ];

Map<int, RdStatusCounts> todayDesktopCounts({bool empty = false}) => {
      101: empty ? const RdStatusCounts(present: 45, excused: 2) : const RdStatusCounts(present: 43, excused: 4),
      102: empty ? const RdStatusCounts(present: 44, excused: 3) : const RdStatusCounts(present: 36, excused: 2, open: 9),
      103: const RdStatusCounts(present: 41, excused: 4, lateAnnounced: 2),
      104: const RdStatusCounts(present: 30, excused: 1, open: 16),
    };

List<Override> todayDesktopOverrides({
  bool empty = false,
  int prepTasks = 1,
  int remindDeadlineDays = 6,
  int birthdays = 3,
}) =>
    [
      attendanceTypesProvider.overrideWith((ref) async => todayDesktopTypes),
      realtimeAttendanceListProvider.overrideWith(
        (ref) async => todayDesktopAttendances(empty: empty, prepTasks: prepTasks, remindDeadlineDays: remindDeadlineDays),
      ),
      realtimePlayersProvider.overrideWith((ref) => Stream.value([...todayDesktopCritical, ..._open])),
      realtimePendingPlayersProvider.overrideWith((ref) => Stream.value(empty ? const [] : _pending)),
      playersProvider.overrideWith((ref) async => [...todayDesktopCritical, ..._open]),
      pendingPlayersProvider.overrideWith((ref) async => empty ? const [] : _pending),
      criticalPlayersProvider.overrideWith((ref) async => empty ? const [] : todayDesktopCritical),
      rdUnrecordedProvider.overrideWith((ref) async => empty ? const [] : const [90]),
      orgPlansProvider.overrideWith((ref) async => const []),
      myTasksProvider.overrideWith((ref) async => const []),
      currentSelfServicePlayerProvider.overrideWith((ref) async => null),
      rdAttendanceCountsProvider.overrideWith((ref, id) async => todayDesktopCounts(empty: empty)[id] ?? const RdStatusCounts()),
      rdUpcomingCountsProvider.overrideWith((ref) async => todayDesktopCounts(empty: empty)),
      rdOpenPersonsProvider.overrideWith((ref, id) async => id == 102 && !empty ? _open : const <Person>[]),
      holidaysProvider.overrideWith((ref) async => HolidayData(schoolHolidays: [
            Holiday(
              id: 'w',
              name: 'Weihnachtsferien',
              startDate: todayDesktopDate(6),
              endDate: todayDesktopDate(22),
            ),
          ])),
      songsProvider.overrideWith((ref) async => const [
            Song(id: 1, name: 'Tochter Zion', number: 12),
            Song(id: 2, name: 'Hallelujah', number: 41),
            Song(id: 3, name: 'O du fröhliche'),
          ]),
      rdEventWorksProvider.overrideWith((ref, id) async => (
            entries: id == 101
                ? const [
                    SongHistoryEntry(songId: 1, songName: 'Tochter Zion'),
                    SongHistoryEntry(songId: 2, songName: 'Hallelujah'),
                    SongHistoryEntry(songId: 3, songName: 'O du fröhliche'),
                  ]
                : const <SongHistoryEntry>[],
            own: true,
            source: null as RdWorksSource?,
            sources: const <RdWorksSource>[],
          )),
      dashboardBirthdaysProvider.overrideWith((ref) async => [
            for (final (i, n) in ['Jannis', 'Eva-Maria', 'Lukas', 'Maximiliane', 'Johann-Sebastian'].take(birthdays).indexed)
              BirthdayEntry(person: _p(301 + i, n, 'Rempel'), date: todayDesktopDate(i * 2), daysOffset: i * 2, age: 20 + i),
          ]),
    ];
