// Chat assistant: answers a checked command with the data the app loads
// itself (same providers, rights and tenant filter as the screens).
//
// Package 2 changes (status, planned absence) are two steps: [run] only
// builds a preview (nothing is written), [applyStatus] / [applyAbsence]
// save after the person confirmed it, through the same repositories as
// "Meine Termine", the Termin page and the absence sheets. Every saved
// change can be undone ([revertStatus], [revertAbsence]).
//
// Package 3 (Termine) works the same way: create through the shared create
// writer of both create pages, move like "Datum ändern", Werke through the
// history sync of the Termin page. Undo of a creation deletes exactly the
// Termine the chat created; nothing else is ever deleted.
//
// Package 4: a new task is created like the task sheet (undo deletes
// exactly that task; the push to the responsible person goes out only when
// tapped), a duty is taken over through `duty_take` like "Ich übernehme"
// (undo frees the own row again). A new person and a message are never
// saved here: the page opens the normal form / compose page prefilled.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/supabase_config.dart' show currentAuthUserIdProvider;
import '../../../core/constants/enums.dart' show Role;
import '../../../core/providers/attendance_detail_providers.dart';
import '../../../core/providers/attendance_providers.dart';
import '../../../core/providers/attendance_type_providers.dart';
import '../../../core/providers/duty_providers.dart';
import '../../../core/providers/group_providers.dart';
import '../../../core/providers/player_absence_providers.dart';
import '../../../core/providers/conductor_providers.dart';
import '../../../core/providers/player_providers.dart';
import '../../../core/providers/realtime_providers.dart';
import '../../../core/providers/role_permission_providers.dart';
import '../../../core/providers/self_service_providers.dart';
import '../../../core/providers/signout_providers.dart';
import '../../../core/providers/song_providers.dart';
import '../../../core/providers/team_org_providers.dart';
import '../../../core/providers/tenant_providers.dart';
import '../../../core/utils/attendance_logic_utils.dart' show dateChangeStatusUpdates, showSongsForType;
import '../../../core/utils/duty_utils.dart' show occupiesDutyRaw;
import '../../../core/utils/event_list_utils.dart';
import '../../../data/models/attendance/attendance.dart';
import '../../../data/models/instrument/instrument.dart';
import '../../../data/models/person/person.dart';
import '../../../data/models/player_absence/player_absence.dart';
import '../../../data/models/song/song.dart';
import '../../../data/models/team_org/team_org.dart';
import '../../../data/repositories/assistant_repository.dart';
import '../../../data/repositories/attendance_repository.dart' show AttendanceRepository;
import '../../../data/repositories/duty_repository.dart' show DutyRepository, DutyNotifyType, DutyTakeResult;
import '../../../data/repositories/player_absence_repository.dart';
import '../../../data/repositories/protocol_repository.dart';
import '../../../data/repositories/sign_in_out_repository.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../l10n/l10n.dart';
import '../../attendance/presentation/attendance_create_writes.dart';
import '../../attendance/presentation/attendance_song_history.dart';
import '../../attendance/presentation/widgets/attendance_date_change.dart'
    show calendarDayDifference, shiftByCalendarDays, shiftDeadline;
import '../../attendance/presentation/widgets/songs_selection_sheet.dart' show SongHistoryEntry;
import '../../help/data/help_content_service.dart';
import '../../songs/data/collections_logic.dart' show rdPlannableWorks, rdWorksIn;
import '../../people/data/providers/parents_providers.dart'
    show ChildPersonAttendance, childrenAttendancesProvider, parentChildrenProvider;
import '../../self_service/data/providers/upcoming_songs_provider.dart' show signoutAttendanceSongsProvider;
import '../../team_organization/team_org_utils.dart' show isTeamOrgEnabled;
import 'assistant_command.dart';
import 'assistant_logic.dart';
import 'assistant_reply.dart';

part 'assistant_executor_status.dart';
part 'assistant_executor_events.dart';
part 'assistant_executor_tasks.dart';

/// Tenant, account or role changed while a request was running: nothing
/// more is read or written for it.
class AssistantContextChanged implements Exception {
  const AssistantContextChanged();
}

class AssistantExecutor {
  /// Tenant, account, role and the repositories are bound here, before the
  /// first await. Every read of others' data and every write checks again
  /// that they are still the current ones ([_ensureBound]); a switch while
  /// the answer loads never reads or writes with another tenant or role.
  AssistantExecutor(this.ref, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      _tenantId = ref.read(currentTenantIdProvider),
      _userId = ref.read(currentAuthUserIdProvider),
      _role = ref.read(currentRoleProvider),
      _reads = ref.read(assistantRepositoryForTenantProvider(ref.read(currentTenantIdProvider))),
      _events = ref.read(attendanceRepositoryWithTenantProvider),
      _signs = ref.read(signInOutRepositoryForTenantProvider(ref.read(currentTenantIdProvider))),
      _absences = ref.read(playerAbsenceRepositoryForTenantProvider(ref.read(currentTenantIdProvider))),
      _duty = ref.read(dutyRepositoryForTenantProvider(ref.read(currentTenantIdProvider))),
      _tasks = ref.read(taskRepositoryForTenantProvider(ref.read(currentTenantIdProvider))),
      _team = ref.read(protocolRepositoryForTenantProvider(ref.read(currentTenantIdProvider)));

  final Ref ref;
  final DateTime Function() _clock;
  final int? _tenantId;
  final String? _userId;
  final Role _role;

  /// Whether tenant, account and role are still the ones of the start.
  bool get _bound =>
      ref.read(currentTenantIdProvider) == _tenantId &&
      ref.read(currentAuthUserIdProvider) == _userId &&
      ref.read(currentRoleProvider) == _role;

  /// Throws [AssistantContextChanged] after a switch of tenant, account or
  /// role (checked before every read of others' data and every write).
  void _ensureBound() {
    if (!_bound) throw const AssistantContextChanged();
  }

  /// [_ensureBound] plus the right of the bound role, for the write paths.
  void _ensureMay(bool Function(Role role) check) {
    _ensureBound();
    if (!check(_role)) throw StateError('No rights');
  }

  final AssistantRepository _reads;
  final AttendanceRepository _events;
  final SignInOutRepository _signs;
  final PlayerAbsenceRepository _absences;
  final DutyRepository _duty;
  final TaskRepository _tasks;
  final ProtocolRepository _team;

  /// [create]: also load the create permission (a fetch for helpers).
  /// [team]: also load whether the Teamorganisation is on (tasks).
  Future<AssistantAccess> access({bool create = false, bool team = false}) async {
    final role = _role;
    Person? own;
    try {
      own = await ref.read(currentSelfServicePlayerProvider.future);
    } catch (_) {
      own = null;
    }
    _ensureBound();
    return AssistantAccess(
      role: role,
      hasOwnPerson: own?.id != null,
      // Others: Admin and Verantwortliche only. `player_planned_absence` is
      // the self sign-off of the role, it never opens other people.
      canManageAbsences: assistantManagesAbsencesOfOthers(role),
      canSelfReportAbsence: ref.read(canSelfReportAbsenceProvider),
      canCreateEvents: create && await _mayCreate(),
      childCount: role.isParent ? await _childCount() : 0,
      teamOrgEnabled: team && await _teamOrgOn(),
      isTeamLeader: _isTeamLeader,
    );
  }

  /// Admin / Verantwortlicher of the bound role (`isTeamLeaderProvider`).
  bool get _isTeamLeader => _bound && ref.read(isTeamLeaderProvider);

  /// Children of a parent account (Elternportal); any error counts as none.
  Future<int> _childCount() async {
    try {
      return (await ref.read(parentChildrenProvider.future)).where((p) => p.id != null).length;
    } catch (_) {
      return 0;
    }
  }

  /// Freshly loaded protocol types; any error counts as off.
  Future<bool> _teamOrgOn() async {
    try {
      return isTeamOrgEnabled(await ref.read(protocolTypesProvider.future));
    } catch (_) {
      return false;
    }
  }

  /// SOL_FIX2: the freshly loaded create permission; any error denies.
  Future<bool> _mayCreate() => confirmCanCreateAttendance(() => ref.read(canCreateAttendanceConfirmedProvider.future));

  /// Answers [command]. An answer loaded while tenant, account or role
  /// changed is dropped ([AssistantNotice.failed]).
  Future<AssistantReply> run(AssistantCommand command) async {
    try {
      final reply = await _run(command);
      return _bound ? reply : const NoticeReply(AssistantNotice.failed);
    } on AssistantContextChanged {
      return const NoticeReply(AssistantNotice.failed);
    }
  }

  Future<AssistantReply> _run(AssistantCommand command) async {
    final rights = await access(
      create: command is CreateEventsCommand,
      team: command is MyTasksCommand || command is CreateTaskCommand,
    );
    if (_needsOwnPerson(command) && !rights.hasOwnPerson) {
      return const NoticeReply(AssistantNotice.noOwnPerson);
    }
    if (!rights.allows(command)) {
      return NoticeReply(command is PlannedAbsenceCommand ? AssistantNotice.noAbsenceRights : AssistantNotice.noRights);
    }
    if (command is SetStatusCommand && statusNeedsReason(command)) {
      return const NoticeReply(AssistantNotice.excuseNeedsReason);
    }
    return switch (command) {
      AttendanceRateCommand() => _rate(command),
      EventOverviewCommand() => _eventOverview(command),
      NextEventCommand() => _nextEvent(command),
      BirthdaysCommand() => _birthdays(command),
      SongLastSungCommand() => _song(command),
      HelpCommand() => _help(command),
      SetStatusCommand() =>
        command.onlyMe
            ? _ownStatus(command)
            : rights.forChildren(command)
            ? _childrenStatus(command)
            : _othersStatus(command),
      PlannedAbsenceCommand() => _absencePreview(command, rights),
      CreateEventsCommand() => _createPreview(command),
      MoveEventCommand() => _movePreview(command),
      SetSongsCommand() => _songsPreview(command),
      MyTasksCommand() => _myTasks(),
      EventSongsCommand() => _eventSongs(command),
      CreateTaskCommand() => _taskPreview(command),
      TakeDutyCommand() => _dutyPreview(command),
      NewPersonCommand() => _personDraft(command),
      DraftMessageCommand() => _messageDraft(command),
      UnsupportedCommand(:final isChange) => NoticeReply(
        isChange ? AssistantNotice.changeLater : AssistantNotice.notUnderstood,
      ),
    };
  }

  DateTime get _seasonStart {
    final s = ref.read(currentTenantProvider)?.seasonStart;
    return (s == null ? null : DateTime.tryParse(s)) ?? DateTime(2023, 1, 1);
  }

  /// Types of the bound tenant.
  Future<List<AttendanceType>> _types() async {
    if (_tenantId == null) return const [];
    final types = await ref.read(attendanceTypesProvider.future);
    _ensureBound();
    return types.where((t) => t.tenantId == _tenantId).toList();
  }

  /// Groups of the bound tenant.
  Future<List<Group>> _groups() async {
    if (_tenantId == null) return const [];
    final groups = await ref.read(groupsProvider.future);
    _ensureBound();
    return groups.where((g) => g.tenantId == _tenantId).toList();
  }

  /// Werke of the library of the bound tenant: its own, or the library it
  /// syncs from (`song_source_tenant_id`).
  Future<List<Song>> _songs() async {
    if (_tenantId == null) return const [];
    final source = (await ref.read(songTenantSettingsProvider.future)).songSourceTenantId ?? _tenantId;
    final songs = await ref.read(songsProvider.future);
    _ensureBound();
    return songs.where((s) => s.id != null && s.tenantId == source).toList();
  }

  /// Werke that may be put into a Termin programme (like the Werke sheet:
  /// without Sammlungen that are not "planbar"; without loaded Sammlungen
  /// only the Repertoire).
  Future<List<Song>> _plannableSongs() async {
    final songs = await _songs();
    List<SongCollection>? collections;
    try {
      collections = await ref.read(songCollectionsProvider.future);
    } catch (_) {
      _ensureBound();
      return rdWorksIn(songs, null);
    }
    _ensureBound();
    return rdPlannableWorks(songs, collections);
  }

  /// Group scope of the bound role in the attendance (helpers without
  /// `attendance_all_groups` only their own group); any error denies.
  Future<AttendanceGroupScope> _groupScope() async {
    AttendanceGroupScope scope;
    try {
      scope = await ref.read(attendanceGroupScopeProvider.future);
    } catch (_) {
      scope = const AttendanceGroupScope.denied();
    }
    _ensureBound();
    return scope;
  }

  AttendanceType? _type(List<AttendanceType> types, String? name) {
    if (name == null) return null;
    final m = bestMatches(name, types, (t) => [t.name]);
    return m.isEmpty ? null : m.first;
  }

  /// Active people of the tenant bound in the constructor: a person of
  /// another tenant (a switch while loading) never reaches an answer.
  Future<List<Person>> _activePlayers() async {
    if (_tenantId == null) return const [];
    _ensureBound();
    final players = await ref.read(playersProvider.future);
    _ensureBound();
    return players.where((p) => p.left == null && p.id != null && p.tenantId == _tenantId).toList();
  }

  /// Active people of the bound tenant inside the group scope of the role
  /// (restricted helpers: only their group, like the Termin page).
  Future<List<Person>> _scopedPlayers() async {
    final scope = await _groupScope();
    if (scope.isAll) return _activePlayers();
    return (await _activePlayers()).where((p) => scope.allowsGroup(p.instrument)).toList();
  }

  /// The role checked again right before other people's data is read
  /// (the gate in [run] stays the first check); false after a switch.
  bool _may(bool Function(Role role) check) => _bound && check(_role);

  Group? _group(List<Group> groups, String name) {
    final m = bestMatches(name, groups, (g) => [g.name, if (g.shortName != null) g.shortName!]);
    return m.isEmpty ? null : m.first;
  }

  Future<AssistantReply> _rate(AttendanceRateCommand c) async {
    if (c.subject is! MeSubject && !_may(assistantSeesRatesOfOthers)) {
      return const NoticeReply(AssistantNotice.noRights);
    }
    final now = _clock();
    final range = resolvePeriod(c.period, now, _seasonStart);
    final types = await _types();
    final askedType = _type(types, c.typeName);
    final counted =
        askedType?.id != null
            ? {askedType!.id!}
            : {
              for (final t in types)
                if (t.includeInAverage && t.id != null) t.id!,
            };
    final duty = {
      for (final t in types)
        if (t.dutyMode && t.id != null) t.id!,
    };
    final shiftExcused = ref.read(currentTenantProvider)?.shiftExcusedAsPresent ?? false;

    List<Person> people;
    String? subjectName;
    int? personId;
    final subject = c.subject;
    switch (subject) {
      case ChildrenSubject():
        return const NoticeReply(AssistantNotice.notUnderstood);
      case MeSubject():
        final own = await ref.read(currentSelfServicePlayerProvider.future);
        if (own?.id == null) return const NoticeReply(AssistantNotice.noOwnPerson);
        people = [own!];
        personId = own.id;
      case PersonIdSubject(personId: final id):
        final p = (await _activePlayers()).where((p) => p.id == id).toList();
        if (p.isEmpty) return const NoticeReply(AssistantNotice.personNotFound);
        people = p;
        subjectName = _name(p.first);
        personId = id;
      case PersonSubject(:final name):
        final players = await _activePlayers();
        final matches = bestMatches(name, players, (p) => personNames(p.firstName, p.lastName));
        if (matches.isEmpty) return NoticeReply(AssistantNotice.personNotFound, subject: name);
        if (matches.length > 1) {
          final groups = await _groups();
          String label(Person p) {
            final g = groups.where((g) => g.id == p.instrument).map((g) => g.name).firstOrNull;
            return g == null ? _name(p) : '${_name(p)} · $g';
          }

          return ChoiceReply(
            query: name,
            options: [
              for (final p in matches.take(6))
                (
                  label: label(p),
                  command: AttendanceRateCommand(
                    subject: PersonIdSubject(p.id!),
                    period: c.period,
                    typeName: c.typeName,
                  ),
                ),
            ],
          );
        }
        people = matches;
        subjectName = _name(matches.first);
        personId = matches.first.id;
      case GroupSubject(:final name):
        final group = _group(await _groups(), name);
        if (group == null) return NoticeReply(AssistantNotice.groupNotFound, subject: name);
        people = (await _activePlayers()).where((p) => p.instrument == group.id && !p.paused).toList();
        subjectName = group.name;
      case AllSubject():
        people = (await _activePlayers()).where((p) => !p.paused).toList();
    }

    _ensureBound();
    final rows = await _reads.getRateRows(personIds: [for (final p in people) p.id!], range: range);
    final rate = computeRate(
      rows,
      range: range,
      today: now,
      countedTypeIds: counted,
      dutyTypeIds: duty,
      shiftExcusedAsPresent: shiftExcused,
    );
    if (rate.total == 0) return const NoticeReply(AssistantNotice.noData);
    final names = {for (final p in people) p.id!: _name(p)};
    final lowest =
        people.length > 1
            ? [
              for (final e in ratesPerPerson(
                rows,
                range: range,
                today: now,
                countedTypeIds: counted,
                dutyTypeIds: duty,
                shiftExcusedAsPresent: shiftExcused,
              ).take(5))
                if (names[e.personId] != null) (name: names[e.personId]!, percent: e.rate.percent!),
            ]
            : const <({String name, int percent})>[];
    return RateReply(
      subjectName: subjectName,
      isMe: subject is MeSubject,
      range: range,
      rate: rate,
      typeName: askedType?.name,
      lowest: lowest,
      personId: personId,
    );
  }

  String _title(Attendance a, List<AttendanceType> types) {
    if ((a.typeInfo ?? '').isNotEmpty) return a.typeInfo!;
    final t = types.where((t) => t.id == a.typeId).map((t) => t.name).firstOrNull;
    return t ?? a.displayTitle;
  }

  Future<Attendance?> _findEvent(EventRef event, AttendanceType? type) async {
    final day = resolveEventDay(event, _clock());
    bool fits(Attendance a) => type == null || a.typeId == type.id;
    if (day == null) {
      final today = dayOf(_clock());
      // The bound repository, not the cached list of the current tenant.
      final upcoming = await _events.getUpcomingAttendances();
      _ensureBound();
      return upcoming.where((a) => fits(a) && !dayOf(DateTime.parse(a.date).toLocal()).isBefore(today)).firstOrNull;
    }
    final onDay = await _events.getAttendancesByDate(day);
    _ensureBound();
    return onDay.where(fits).firstOrNull;
  }

  Future<AssistantReply> _eventOverview(EventOverviewCommand c) async {
    if (_tenantId == null) return const NoticeReply(AssistantNotice.noEvent);
    if (!_may((r) => r.isConductor || r.isHelperRole)) return const NoticeReply(AssistantNotice.noRights);
    final types = await _types();
    final event = await _findEvent(c.event, _type(types, c.typeName));
    if (event?.id == null) return const NoticeReply(AssistantNotice.noEvent);
    final groups = await _groups();
    Group? onlyGroup;
    if (c.group != null) {
      onlyGroup = _group(groups, c.group!);
      if (onlyGroup == null) return NoticeReply(AssistantNotice.groupNotFound, subject: c.group);
    }
    // Restricted helpers only see their group (like the Termin page).
    final players = {for (final p in await _scopedPlayers()) p.id!: p};
    _ensureBound();
    final statuses = await _reads.getEventStatuses(event!.id!);
    final counts = <int?, ({int present, int absent, int open})>{};
    final open = <String>[];
    final absent = <String>[];
    for (final s in statuses) {
      final person = players[s.personId];
      if (person == null) continue;
      if (onlyGroup != null && person.instrument != onlyGroup.id) continue;
      final c0 = counts[person.instrument] ?? (present: 0, absent: 0, open: 0);
      switch (s.status) {
        case AttendanceStatus.present:
        case AttendanceStatus.late:
        case AttendanceStatus.lateExcused:
          counts[person.instrument] = (present: c0.present + 1, absent: c0.absent, open: c0.open);
        case AttendanceStatus.excused:
        case AttendanceStatus.absent:
          counts[person.instrument] = (present: c0.present, absent: c0.absent + 1, open: c0.open);
          absent.add(_name(person));
        case AttendanceStatus.neutral:
          counts[person.instrument] = (present: c0.present, absent: c0.absent, open: c0.open + 1);
          open.add(_name(person));
      }
    }
    final groupNames = {for (final g in groups) g.id: g.name};
    final order = {for (var i = 0; i < groups.length; i++) groups[i].id: i};
    final keys = counts.keys.toList()..sort((a, b) => (order[a] ?? 999).compareTo(order[b] ?? 999));
    return EventReply(
      attendanceId: event.id!,
      title: _title(event, types),
      date: DateTime.parse(event.date).toLocal(),
      startTime: event.startTime,
      groups: [
        for (final k in keys)
          (name: groupNames[k] ?? '–', present: counts[k]!.present, absent: counts[k]!.absent, open: counts[k]!.open),
      ],
      open: open..sort(),
      absent: absent..sort(),
    );
  }

  Future<AssistantReply> _nextEvent(NextEventCommand c) async {
    // Members: the next own Termin in any group (like the Übersicht).
    final role = _role;
    if (role.isParent) {
      // Parents: the next Termin of their children (Elternportal).
      final types = await _types();
      final type = _type(types, c.typeName);
      final next =
          (await ref.read(childrenAttendancesProvider.future))
              .where((a) => a.attendanceId != null && a.isUpcoming && EventListUtils.parse(a.date) != null)
              .where((a) => type == null || a.typeId == type.id)
              .toList()
            ..sort((a, b) => EventListUtils.parse(a.date)!.compareTo(EventListUtils.parse(b.date)!));
      if (next.isNotEmpty) {
        final a = next.first;
        return NextEventReply(
          attendanceId: a.attendanceId!,
          title: a.displayTitle,
          date: EventListUtils.parse(a.date)!,
          startTime: a.startTime,
          endTime: a.endTime,
          place: a.place,
        );
      }
    }
    if (!(role.isConductor || role.isHelperRole)) {
      final own = await _ownUpcomingAcrossTenants(c.typeName);
      if (own.isEmpty) return const NoticeReply(AssistantNotice.noEvent);
      final a = own.first;
      return NextEventReply(
        attendanceId: a.attendanceId!,
        title: a.eventTitle,
        date: _when(a),
        startTime: a.startTime ?? a.attendanceType?.startTime,
        endTime: a.endTime ?? a.attendanceType?.endTime,
        place: a.place,
        tenantName: a.tenantId == _tenantId ? null : a.tenantName,
      );
    }
    final types = await _types();
    final event = await _findEvent(const NextEventRef(), _type(types, c.typeName));
    if (event?.id == null) return const NoticeReply(AssistantNotice.noEvent);
    return NextEventReply(
      attendanceId: event!.id!,
      title: _title(event, types),
      date: DateTime.parse(event.date).toLocal(),
      startTime: event.startTime,
      endTime: event.endTime,
      place: event.place,
    );
  }

  Future<AssistantReply> _birthdays(BirthdaysCommand c) async {
    if (!_may(assistantSeesBirthdays)) return const NoticeReply(AssistantNotice.noRights);
    final now = _clock();
    final range = resolvePeriod(c.period, now, _seasonStart);
    final people = <({String name, DateTime date, int age})>[];
    for (final p in await _activePlayers()) {
      // Placeholder birthdays (not confirmed) are left out, like on "Heute".
      if (!p.correctBirthday) continue;
      final d = birthdayIn(p.birthday, range);
      if (d != null) people.add((name: _name(p), date: d, age: ageOn(p.birthday!, d)));
    }
    if (people.isEmpty) return const NoticeReply(AssistantNotice.noBirthdays);
    people.sort((a, b) => a.date.compareTo(b.date));
    return BirthdaysReply(range: range, people: people);
  }

  Future<AssistantReply> _song(SongLastSungCommand c) async {
    if (!_may(assistantSeesSongs)) return const NoticeReply(AssistantNotice.noRights);
    if (_tenantId == null) return NoticeReply(AssistantNotice.songNotFound, subject: c.title);
    final songs = await _songs();
    final matches = _matchSongs(c.title, songs);
    if (matches.isEmpty) return NoticeReply(AssistantNotice.songNotFound, subject: c.title);
    final song = matches.first;
    final last = song.lastSung == null ? null : DateTime.tryParse(song.lastSung!)?.toLocal();
    return SongReply(songId: song.id!, name: song.name, number: song.number, lastSung: last);
  }

  Future<AssistantReply> _help(HelpCommand c) async {
    final found = ref.read(helpContentServiceProvider).search(c.query).articles.take(3).toList();
    if (found.isEmpty) return NoticeReply(AssistantNotice.noHelp, subject: c.query);
    return HelpReply([for (final a in found) (id: a.id, title: a.title)]);
  }
}

/// A command about the person themself without an own person in the tenant.
bool _needsOwnPerson(AssistantCommand c) => switch (c) {
  AttendanceRateCommand(subject: MeSubject()) => true,
  // Only "me": own rows in any group, no own person here needed.
  SetStatusCommand(:final who, :final onlyMe) => !onlyMe && who.any((w) => w is MeSubject),
  PlannedAbsenceCommand(who: MeSubject()) => true,
  MyTasksCommand() => true,
  TakeDutyCommand() => true,
  CreateTaskCommand(who: MeSubject()) => true,
  _ => false,
};

String _name(Person p) => '${p.firstName} ${p.lastName}'.trim();

/// Werke for a title or a number ("Nr. 12"), best first.
List<Song> _matchSongs(String title, List<Song> songs) {
  final number = int.tryParse(
    RegExp(r'^(?:nr\.?|no\.?|#)?\s*(\d+)$', caseSensitive: false).firstMatch(title.trim())?.group(1) ?? '',
  );
  final byNumber = number == null ? <Song>[] : songs.where((s) => s.number == number).toList();
  return byNumber.isNotEmpty ? byNumber : bestMatches(title, songs, (s) => [s.name]);
}
