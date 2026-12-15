import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/player_absence_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/providers/team_org_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/data/models/attendance/attendance.dart';
import 'package:attendix/data/models/instrument/instrument.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/assistant/data/assistant_command.dart';
import 'package:attendix/features/assistant/data/assistant_executor.dart';
import 'package:attendix/features/assistant/data/assistant_reply.dart';
import 'package:attendix/features/people/data/providers/parents_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../factories/test_factories.dart';
import '../../helpers/test_helpers.dart';
import '../../mocks/supabase_mocks.dart';

/// Birthdays, rates of others and "zuletzt gesungen" through the executor:
/// only the roles that see the same data in the app, only the own tenant.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  const tenantId = 42;
  final clock = DateTime(2026, 12, 15, 10);
  const birthdays = BirthdaysCommand(ThisPeriod(PeriodUnit.month));

  Future<AssistantReply> ask(
    AssistantCommand command, {
    required Role role,
    List<Person> people = const [],
    List<Song> songs = const [],
    int? tenant = tenantId,
  }) async {
    var readPeople = false;
    var readSongs = false;
    final executorProvider = Provider((ref) => AssistantExecutor(ref, clock: () => clock));
    final container = createTestContainer(
      // The tenant row (season start); the executor binds currentTenantId.
      tenantId: tenantId,
      mockSupabase: MockSupabaseClient(),
      overrides: [
        currentTenantIdProvider.overrideWithValue(tenant),
        currentAuthUserIdProvider.overrideWithValue('user-1'),
        currentRoleProvider.overrideWithValue(role),
        parentChildrenProvider.overrideWith((ref) async => const <Person>[]),
        attendanceTypesProvider.overrideWith((ref) async => const <AttendanceType>[]),
        groupsProvider.overrideWith((ref) async => const <Group>[]),
        currentSelfServicePlayerProvider.overrideWith((ref) async => null),
        canManagePlannedAbsencesProvider.overrideWithValue(false),
        canSelfReportAbsenceProvider.overrideWithValue(false),
        isTeamLeaderProvider.overrideWithValue(false),
        playersProvider.overrideWith((ref) async {
          readPeople = true;
          return people;
        }),
        songsProvider.overrideWith((ref) async {
          readSongs = true;
          return songs;
        }),
      ],
    );
    addTearDown(container.dispose);
    final reply = await container.read(executorProvider).run(command);
    if (reply is NoticeReply && reply.notice == AssistantNotice.noRights) {
      expect(readPeople, isFalse, reason: 'no people read without the right');
      expect(readSongs, isFalse, reason: 'no Werke read without the right');
    }
    return reply;
  }

  Person person(int id, {int tenant = tenantId, String birthday = '2008-12-20'}) => TestFactories.createPerson(
    id: id,
    tenantId: tenant,
    firstName: 'P$id',
    lastName: 'T$tenant',
    birthday: birthday,
  );

  group('Multi-Tenant Security: assistant birthdays', () {
    test('helpers, voice leader helpers and viewers get no birthdays', () async {
      for (final role in [Role.helper, Role.voiceLeaderHelper, Role.viewer, Role.player, Role.parent]) {
        final reply = await ask(birthdays, role: role, people: [person(1)]);
        expect(reply, isA<NoticeReply>().having((r) => r.notice, 'notice', AssistantNotice.noRights), reason: '$role');
      }
    });

    test('admins and Verantwortliche get the birthdays of their own tenant only', () async {
      for (final role in [Role.admin, Role.responsible]) {
        final reply = await ask(birthdays, role: role, people: [person(1), person(2, tenant: 7)]);
        expect(reply, isA<BirthdaysReply>(), reason: '$role');
        expect([for (final p in (reply as BirthdaysReply).people) p.name], ['P1 T42'], reason: '$role');
      }
    });

    test('without a tenant nobody is read', () async {
      final reply = await ask(birthdays, role: Role.admin, people: [person(1, tenant: 7)], tenant: null);
      expect(reply, isA<NoticeReply>().having((r) => r.notice, 'notice', AssistantNotice.noBirthdays));
    });
  });

  group('Multi-Tenant Security: assistant rates and Werke', () {
    const rate = AttendanceRateCommand(subject: PersonSubject('P1'), period: SeasonPeriod());

    test('helpers get no rates of others (no rates in their people list)', () async {
      for (final role in [Role.helper, Role.voiceLeaderHelper, Role.player]) {
        final reply = await ask(rate, role: role, people: [person(1)]);
        expect(reply, isA<NoticeReply>().having((r) => r.notice, 'notice', AssistantNotice.noRights), reason: '$role');
      }
    });

    test('a person of another tenant is not found', () async {
      final reply = await ask(rate, role: Role.admin, people: [person(1, tenant: 7)]);
      expect(reply, isA<NoticeReply>().having((r) => r.notice, 'notice', AssistantNotice.personNotFound));
    });

    test('parents do not get "zuletzt gesungen" (no Werke tab)', () async {
      final song = Song(id: 3, name: 'Großer Gott', tenantId: tenantId);
      final denied = await ask(const SongLastSungCommand('Großer Gott'), role: Role.parent, songs: [song]);
      expect(denied, isA<NoticeReply>().having((r) => r.notice, 'notice', AssistantNotice.noRights));
      final allowed = await ask(const SongLastSungCommand('Großer Gott'), role: Role.player, songs: [song]);
      expect(allowed, isA<SongReply>());
    });
  });
}
