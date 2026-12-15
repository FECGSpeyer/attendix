import 'dart:async';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/providers/assistant_providers.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_providers.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/player_absence_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/role_permission_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/signout_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/providers/team_org_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/data/models/attendance/attendance.dart';
import 'package:attendix/data/models/instrument/instrument.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/data/models/player_absence/player_absence.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/data/repositories/assistant_repository.dart';
import 'package:attendix/data/repositories/attendance_repository.dart';
import 'package:attendix/data/repositories/player_absence_repository.dart';
import 'package:attendix/data/repositories/sign_in_out_repository.dart';
import 'package:attendix/data/repositories/song_repository.dart' show SongTenantSettings;
import 'package:attendix/features/assistant/data/assistant_command.dart';
import 'package:attendix/features/assistant/data/assistant_executor.dart';
import 'package:attendix/features/assistant/data/assistant_logic.dart';
import 'package:attendix/features/assistant/data/assistant_reply.dart';
import 'package:attendix/features/people/data/providers/parents_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../factories/test_factories.dart';
import '../../helpers/test_helpers.dart';
import '../../mocks/supabase_mocks.dart';

const _tenantId = 42;

/// Writes and reads of the fake repositories.
class _Log {
  final writes = <String>[];
  var readPeople = false;
  var readSongs = false;
  var readStatuses = false;
}

class _FakeReads extends AssistantRepository {
  _FakeReads(super.ref, this.log, this.statuses, this.askGate);
  final _Log log;
  final List<({int personId, AttendanceStatus status})> statuses;

  /// The model answer waits until the test lets it go.
  final Completer<void>? askGate;

  @override
  Future<AssistantCommand> ask({required String text, required DateTime today, required String language}) async {
    await askGate?.future;
    return const BirthdaysCommand(ThisPeriod(PeriodUnit.month));
  }

  @override
  Future<List<({int personId, AttendanceStatus status})>> getEventStatuses(int attendanceId) async {
    log.readStatuses = true;
    return statuses;
  }

  @override
  Future<List<StatusRow>> getStatusRows({
    required List<int> personIds,
    DayRange? range,
    int? attendanceId,
  }) async {
    log.readStatuses = true;
    return [
      for (final id in personIds)
        (
          id: 'pa-$id',
          personId: id,
          attendanceId: attendanceId ?? 5,
          date: DateTime(2026, 12, 15, 19),
          typeId: 't',
          typeInfo: 'Probe',
          startTime: '19:00',
          status: AttendanceStatus.neutral,
          notes: null,
        ),
    ];
  }
}

class _FakeEvents extends AttendanceRepository {
  _FakeEvents(super.ref, this.log, this.event);
  final _Log log;
  final Attendance? event;

  @override
  Future<List<Attendance>> getAttendancesByDate(DateTime date) async => [if (event != null) event!];

  @override
  Future<List<Attendance>> getUpcomingAttendances({int? limit}) async => [if (event != null) event!];

  @override
  Future<Attendance?> getAttendanceById(int id) async => event;

  @override
  Future<PersonAttendance> updatePersonAttendance(
    String id,
    Map<String, dynamic> updates, {
    String? actingUserId,
    bool Function()? isSessionCurrent,
    AttendanceStatus? onlyIfStatus,
  }) async {
    log.writes.add('update $id');
    return PersonAttendance(id: id);
  }
}

class _FakeSigns extends SignInOutRepository {
  _FakeSigns(super.ref, this.log);
  final _Log log;

  @override
  Future<void> signIn(String personAttendanceId, SignInType type, {String notes = '', bool ownAcrossTenants = false}) async {
    log.writes.add('signIn $personAttendanceId');
  }

  @override
  Future<void> signOut(
    List<String> personAttendanceIds,
    String reason, {
    bool isLateComing = false,
    bool isParents = false,
    bool isSelf = false,
    bool ownAcrossTenants = false,
  }) async {
    log.writes.add('signOut ${personAttendanceIds.join(',')}');
  }
}

class _FakeAbsences extends PlayerAbsenceRepository {
  _FakeAbsences(super.ref, this.log);
  final _Log log;

  @override
  Future<PlayerAbsence> addAbsence({
    required int personId,
    required String fromDate,
    required String untilDate,
    required String reason,
  }) async {
    log.writes.add('absence $personId');
    throw StateError('not expected in this test');
  }
}

/// Birthdays, rates of others, Werke, planned absences, the group scope
/// and the bound role / tenant through the executor: only the roles that
/// see the same data in the app, only the own tenant, nothing after a switch.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final clock = DateTime(2026, 12, 15, 10);
  const birthdays = BirthdaysCommand(ThisPeriod(PeriodUnit.month));
  final roleState = StateProvider<Role>((ref) => Role.admin);
  final tenantState = StateProvider<int?>((ref) => _tenantId);
  final executorProvider = Provider.autoDispose((ref) => AssistantExecutor(ref, clock: () => clock));

  Person person(int id, {int tenant = _tenantId, String birthday = '2008-12-20', int? group, bool correct = true}) =>
      TestFactories.createPerson(
        id: id,
        tenantId: tenant,
        firstName: 'P$id',
        lastName: 'T$tenant',
        birthday: birthday,
      ).copyWith(instrument: group, correctBirthday: correct);

  final probe = const AttendanceType(id: 't', name: 'Probe', tenantId: _tenantId, manageSongs: true);
  final today = Attendance(id: 5, date: DateTime(2026, 12, 15, 19).toUtc().toIso8601String(), typeId: 't', tenantId: _tenantId);

  ({ProviderContainer container, _Log log}) setup({
    required Role role,
    int? tenant = _tenantId,
    List<Person> people = const [],
    List<Song> songs = const [],
    int? songSource,
    List<SongCollection>? collections,
    AttendanceGroupScope scope = const AttendanceGroupScope.all(),
    bool selfReport = false,
    Person? own,
    List<Person> children = const [],
    List<ChildPersonAttendance> childRows = const [],
    List<({int personId, AttendanceStatus status})> statuses = const [],
    Attendance? event,
    void Function(ProviderContainer c)? whilePeopleLoad,
    Completer<void>? askGate,
  }) {
    final log = _Log();
    late ProviderContainer container;
    container = createTestContainer(
      // The tenant row (season start); the executor binds currentTenantId.
      tenantId: _tenantId,
      mockSupabase: MockSupabaseClient(),
      overrides: [
        roleState.overrideWith((ref) => role),
        tenantState.overrideWith((ref) => tenant),
        currentTenantIdProvider.overrideWith((ref) => ref.watch(tenantState)),
        currentAuthUserIdProvider.overrideWithValue('user-1'),
        currentRoleProvider.overrideWith((ref) => ref.watch(roleState)),
        parentChildrenProvider.overrideWith((ref) async => children),
        childrenAttendancesProvider.overrideWith((ref) async => childRows),
        attendanceTypesProvider.overrideWith((ref) async => [probe]),
        groupsProvider.overrideWith(
          (ref) async => const [Group(id: 1, tenantId: _tenantId, name: 'Sopran'), Group(id: 2, tenantId: _tenantId, name: 'Alt')],
        ),
        currentSelfServicePlayerProvider.overrideWith((ref) async => own),
        canSelfReportAbsenceProvider.overrideWithValue(selfReport),
        isTeamLeaderProvider.overrideWithValue(false),
        attendanceGroupScopeProvider.overrideWith((ref) async => scope),
        songTenantSettingsProvider.overrideWith((ref) async => SongTenantSettings(songSourceTenantId: songSource)),
        songCollectionsProvider.overrideWith((ref) async => collections),
        playersProvider.overrideWith((ref) async {
          log.readPeople = true;
          if (whilePeopleLoad != null) {
            // A switch while the request waits for the people list.
            await Future<void>.delayed(Duration.zero);
            whilePeopleLoad(container);
          }
          return people;
        }),
        songsProvider.overrideWith((ref) async {
          log.readSongs = true;
          return songs;
        }),
        assistantRepositoryForTenantProvider.overrideWith((ref, id) => _FakeReads(ref, log, statuses, askGate)..bindTenantId(id ?? 0)),
        attendanceRepositoryWithTenantProvider.overrideWith((ref) => _FakeEvents(ref, log, event ?? today)),
        signInOutRepositoryForTenantProvider.overrideWith((ref, id) => _FakeSigns(ref, log)),
        playerAbsenceRepositoryForTenantProvider.overrideWith((ref, id) => _FakeAbsences(ref, log)),
      ],
    );
    addTearDown(container.dispose);
    return (container: container, log: log);
  }

  Future<AssistantReply> ask(
    AssistantCommand command, {
    required Role role,
    List<Person> people = const [],
    List<Song> songs = const [],
    int? tenant = _tenantId,
    int? songSource,
  }) async {
    final s = setup(role: role, people: people, songs: songs, tenant: tenant, songSource: songSource);
    final reply = await s.container.read(executorProvider).run(command);
    if (reply is NoticeReply && reply.notice == AssistantNotice.noRights) {
      expect(s.log.readPeople, isFalse, reason: 'no people read without the right');
      expect(s.log.readSongs, isFalse, reason: 'no Werke read without the right');
    }
    return reply;
  }

  Matcher notice(AssistantNotice n) => isA<NoticeReply>().having((r) => r.notice, 'notice', n);

  group('Multi-Tenant Security: assistant birthdays', () {
    test('helpers, voice leader helpers and viewers get no birthdays', () async {
      for (final role in [Role.helper, Role.voiceLeaderHelper, Role.viewer, Role.player, Role.parent]) {
        final reply = await ask(birthdays, role: role, people: [person(1)]);
        expect(reply, notice(AssistantNotice.noRights), reason: '$role');
      }
    });

    test('admins and Verantwortliche get the birthdays of their own tenant only', () async {
      for (final role in [Role.admin, Role.responsible]) {
        final reply = await ask(birthdays, role: role, people: [person(1), person(2, tenant: 7)]);
        expect(reply, isA<BirthdaysReply>(), reason: '$role');
        expect([for (final p in (reply as BirthdaysReply).people) p.name], ['P1 T42'], reason: '$role');
      }
    });

    test('placeholder birthdays (not confirmed) are left out like on "Heute"', () async {
      final reply = await ask(birthdays, role: Role.admin, people: [person(1), person(2, correct: false)]);
      expect([for (final p in (reply as BirthdaysReply).people) p.name], ['P1 T42']);
    });

    test('without a tenant nobody is read', () async {
      final reply = await ask(birthdays, role: Role.admin, people: [person(1, tenant: 7)], tenant: null);
      expect(reply, notice(AssistantNotice.noBirthdays));
    });
  });

  group('Multi-Tenant Security: assistant rates and Werke', () {
    const rate = AttendanceRateCommand(subject: PersonSubject('P1'), period: SeasonPeriod());

    test('helpers get no rates of others (no rates in their people list)', () async {
      for (final role in [Role.helper, Role.voiceLeaderHelper, Role.player]) {
        final reply = await ask(rate, role: role, people: [person(1)]);
        expect(reply, notice(AssistantNotice.noRights), reason: '$role');
      }
    });

    test('a person of another tenant is not found', () async {
      final reply = await ask(rate, role: Role.admin, people: [person(1, tenant: 7)]);
      expect(reply, notice(AssistantNotice.personNotFound));
    });

    test('parents do not get "zuletzt gesungen" (no Werke tab)', () async {
      const song = Song(id: 3, name: 'Großer Gott', tenantId: _tenantId);
      final denied = await ask(const SongLastSungCommand('Großer Gott'), role: Role.parent, songs: [song]);
      expect(denied, notice(AssistantNotice.noRights));
      final allowed = await ask(const SongLastSungCommand('Großer Gott'), role: Role.player, songs: [song]);
      expect(allowed, isA<SongReply>());
    });

    test('with Werk-Synchronisierung the Werke of the source library are found, no others', () async {
      const synced = Song(id: 3, name: 'Großer Gott', tenantId: 7);
      const foreign = Song(id: 4, name: 'Lobe den Herren', tenantId: 99);
      final found = await ask(
        const SongLastSungCommand('Großer Gott'),
        role: Role.player,
        songs: [synced, foreign],
        songSource: 7,
      );
      expect(found, isA<SongReply>().having((r) => r.songId, 'songId', 3));
      final other = await ask(
        const SongLastSungCommand('Lobe den Herren'),
        role: Role.player,
        songs: [synced, foreign],
        songSource: 7,
      );
      expect(other, notice(AssistantNotice.songNotFound));
      // Without sync a Werk of another library is never found.
      final own = await ask(const SongLastSungCommand('Großer Gott'), role: Role.player, songs: [synced]);
      expect(own, notice(AssistantNotice.songNotFound));
    });

    test('Werke of a Sammlung that is not "planbar" are not put into a Termin', () async {
      const song = Song(id: 3, name: 'Großer Gott', tenantId: _tenantId, collectionId: 9);
      final s = setup(
        role: Role.admin,
        songs: [song],
        collections: const [SongCollection(id: 9, tenantId: _tenantId, name: 'Archiv', plannable: false)],
      );
      final reply = await s.container
          .read(executorProvider)
          .run(const SetSongsCommand(event: TodayEventRef(), titles: ['Großer Gott']));
      expect(reply, notice(AssistantNotice.songsNotFound));
    });
  });

  group('Multi-Tenant Security: planned absences of others', () {
    final forOther = PlannedAbsenceCommand(
      who: PersonSubject('P1'),
      from: _from,
      to: _to,
    );

    test('the self sign-off never opens other people (no lookup, no preview)', () async {
      for (final role in [Role.player, Role.helper, Role.voiceLeaderHelper, Role.viewer]) {
        final s = setup(role: role, selfReport: true, own: person(2), people: [person(1), person(2)]);
        final reply = await s.container.read(executorProvider).run(forOther);
        expect(reply, notice(AssistantNotice.noAbsenceRights), reason: '$role');
        expect(s.log.readPeople, isFalse, reason: '$role');
      }
    });

    test('saving an absence of someone else is refused for the self sign-off', () async {
      final s = setup(role: Role.player, selfReport: true, own: person(2));
      final plan = AbsencePlan(personId: 1, personName: 'P1 T42', isMe: false, from: _from, to: _to, reason: 'x', affected: 1);
      await expectLater(s.container.read(executorProvider).applyAbsence(plan), throwsA(anything));
      // Marked as own, but not the own person.
      final faked = AbsencePlan(personId: 1, personName: 'P1 T42', isMe: true, from: _from, to: _to, reason: 'x', affected: 1);
      await expectLater(s.container.read(executorProvider).applyAbsence(faked), throwsA(anything));
      expect(s.log.writes, isEmpty);
    });
  });

  group('Multi-Tenant Security: group scope of restricted helpers', () {
    const scope = AttendanceGroupScope.group(1);

    test('"Wer kommt" only counts the own group', () async {
      final s = setup(
        role: Role.helper,
        scope: scope,
        people: [person(1, group: 1), person(2, group: 2)],
        statuses: const [(personId: 1, status: AttendanceStatus.neutral), (personId: 2, status: AttendanceStatus.absent)],
      );
      final reply = await s.container.read(executorProvider).run(const EventOverviewCommand(event: TodayEventRef()));
      expect(reply, isA<EventReply>());
      final r = reply as EventReply;
      expect(r.open, ['P1 T42']);
      expect(r.absent, isEmpty);
      expect([for (final g in r.groups) g.name], ['Sopran']);
    });

    test('a person of another group is not found and never saved', () async {
      final s = setup(role: Role.helper, scope: scope, people: [person(1, group: 1), person(2, group: 2)]);
      final executor = s.container.read(executorProvider);
      final reply = await executor.run(
        const SetStatusCommand(who: [PersonSubject('P2')], status: AssistantStatus.present, event: TodayEventRef()),
      );
      expect(reply, notice(AssistantNotice.personNotFound));
      final own = await executor.run(
        const SetStatusCommand(who: [PersonSubject('P1')], status: AssistantStatus.present, event: TodayEventRef()),
      );
      expect(own, isA<StatusPreviewReply>());
      await expectLater(executor.applyStatus(_plan(personId: 2)), throwsA(anything));
      expect(s.log.writes, isEmpty);
      expect(await executor.applyStatus(_plan(personId: 1)), 1);
      expect(s.log.writes, ['update pa-1']);
    });

    test('a denied scope (no own group) sees nobody', () async {
      final s = setup(
        role: Role.helper,
        scope: const AttendanceGroupScope.denied(),
        people: [person(1, group: 1)],
        statuses: const [(personId: 1, status: AttendanceStatus.neutral)],
      );
      final reply = await s.container.read(executorProvider).run(const EventOverviewCommand(event: TodayEventRef()));
      expect((reply as EventReply).open, isEmpty);
    });
  });

  group('Multi-Tenant Security: parents only for their own children', () {
    final child = person(3);
    final rows = [
      ChildPersonAttendance(id: 'pa-3', attendanceId: 5, childId: 3, childName: 'P3 T42', date: today.date, typeId: 't'),
    ];

    test('a row of a foreign child is never saved or undone', () async {
      final s = setup(role: Role.parent, children: [child], childRows: rows);
      final executor = s.container.read(executorProvider);
      final foreign = _plan(personId: 8, rowId: 'pa-8', parents: true);
      await expectLater(executor.applyStatus(foreign), throwsA(anything));
      await expectLater(executor.revertStatus(foreign), throwsA(anything));
      expect(s.log.writes, isEmpty);
      expect(await executor.applyStatus(_plan(personId: 3, rowId: 'pa-3', parents: true)), 1);
      expect(s.log.writes, ['signIn pa-3']);
    });

    test('a parent plan is refused for another role', () async {
      final s = setup(role: Role.player, children: [child], childRows: rows);
      await expectLater(
        s.container.read(executorProvider).applyStatus(_plan(personId: 3, rowId: 'pa-3', parents: true)),
        throwsA(anything),
      );
      expect(s.log.writes, isEmpty);
    });
  });

  group('Multi-Tenant Security: role or tenant switch during a request', () {
    test('a role switch while loading drops the answer', () async {
      final s = setup(
        role: Role.admin,
        people: [person(1)],
        whilePeopleLoad: (c) => c.read(roleState.notifier).state = Role.player,
      );
      final reply = await s.container.read(executorProvider).run(birthdays);
      expect(reply, notice(AssistantNotice.failed));
    });

    test('a tenant switch while loading drops the answer', () async {
      final s = setup(
        role: Role.admin,
        people: [person(1)],
        whilePeopleLoad: (c) => c.read(tenantState.notifier).state = 7,
      );
      final reply = await s.container.read(executorProvider).run(birthdays);
      expect(reply, notice(AssistantNotice.failed));
    });

    test('saving after a role switch writes nothing', () async {
      final s = setup(role: Role.admin, people: [person(1)]);
      final executor = s.container.read(executorProvider);
      s.container.read(roleState.notifier).state = Role.player;
      await expectLater(executor.applyStatus(_plan(personId: 1)), throwsA(anything));
      await expectLater(executor.revertStatus(_plan(personId: 1)), throwsA(anything));
      expect(s.log.writes, isEmpty);
    });

    test('a role switch starts a new chat, the late answer never lands in it', () async {
      final gate = Completer<void>();
      final s = setup(role: Role.admin, people: [person(1)], askGate: gate);
      final c = s.container;
      final sub = c.listen(assistantChatNotifierProvider, (_, __) {});
      addTearDown(sub.close);
      final sending = c.read(assistantChatNotifierProvider.notifier).send('Wer hat Geburtstag?');
      expect(c.read(assistantChatNotifierProvider).messages, hasLength(1));
      s.container.read(roleState.notifier).state = Role.player;
      await Future<void>.delayed(Duration.zero);
      expect(c.read(assistantChatNotifierProvider).messages, isEmpty);
      gate.complete();
      await sending;
      expect(c.read(assistantChatNotifierProvider).messages, isEmpty);
      expect(c.read(assistantChatNotifierProvider).busy, isFalse);
    });

    test('a member never saves the status of others', () async {
      final s = setup(role: Role.player, people: [person(1)]);
      await expectLater(s.container.read(executorProvider).applyStatus(_plan(personId: 1)), throwsA(anything));
      expect(s.log.writes, isEmpty);
    });
  });
}

final _from = DateTime(2026, 12, 20);
final _to = DateTime(2026, 12, 22);

StatusPlan _plan({required int personId, String? rowId, bool parents = false}) => StatusPlan(
  self: false,
  parents: parents,
  status: AttendanceStatus.present,
  reason: null,
  changes: [
    StatusChange(
      personAttendanceId: rowId ?? 'pa-$personId',
      attendanceId: 5,
      personName: 'P$personId',
      title: 'Probe',
      date: DateTime(2026, 12, 15, 19),
      oldStatus: AttendanceStatus.neutral,
      oldNotes: null,
      newStatus: AttendanceStatus.present,
      personId: personId,
    ),
  ],
);
