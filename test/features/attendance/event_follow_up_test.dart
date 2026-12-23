import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/auto_message_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/attendance/attendance.dart';
import 'package:attendix/data/repositories/auto_message_repository.dart';
import 'package:attendix/features/attendance/data/event_logic.dart';
import 'package:attendix/features/attendance/presentation/widgets/attendance_detail/auto_message_panel.dart';
import 'package:attendix/features/attendance/presentation/widgets/event/event_answers.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../factories/test_factories.dart';

AutoMessagePanelPerson _p(int id, AttendanceStatus status, {bool left = false}) =>
    AutoMessagePanelPerson(
      personId: id,
      personAttendanceId: 'pa$id',
      name: 'P$id',
      status: status,
      left: left,
    );

void main() {
  group('Nachfassen nach dem Termin', () {
    final people = [
      _p(1, AttendanceStatus.present),
      _p(2, AttendanceStatus.absent),
      _p(3, AttendanceStatus.neutral),
      _p(4, AttendanceStatus.neutral, left: true),
      _p(5, AttendanceStatus.excused),
      _p(6, AttendanceStatus.neutral),
      _p(7, AttendanceStatus.absent, left: true),
    ];

    test('openPeople: only status Offen, without people who left', () {
      expect(openPeople(people).map((p) => p.personId), [3, 6]);
    });

    test('unexcusedPeople stays as before', () {
      expect(unexcusedPeople(people).map((p) => p.personId), [2]);
    });

    Future<void> pump(WidgetTester tester, List<RdMember> members, {Role role = Role.admin}) async {
      final theme = buildRdTheme(RdFarbwelt.petrol, Brightness.light);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            effectiveRoleProvider.overrideWithValue(role),
            autoMessageRepositoryWithTenantProvider.overrideWith((ref) => AutoMessageRepository(ref)),
          ],
          child: MaterialApp(
            theme: theme,
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: RdEventClosingSection(
                  attendance: Attendance(
                    id: 9,
                    tenantId: 7,
                    date: DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
                    typeId: 'probe',
                    typeInfo: 'Probe',
                    startTime: '18:00',
                    endTime: '20:00',
                  ),
                  type: null,
                  members: members,
                  personAttendanceIds: {for (final m in members) m.id: 'pa${m.id}'},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    RdMember m(int id, AttendanceStatus status) => RdMember(
      person: TestFactories.createPerson(id: id, firstName: 'Name$id', lastName: 'X', tenantId: 7),
      status: status,
    );

    testWidgets('Abschluss shows "Offene anschreiben" with count and names', (tester) async {
      await pump(tester, [
        m(1, AttendanceStatus.present),
        m(2, AttendanceStatus.absent),
        m(3, AttendanceStatus.neutral),
        m(4, AttendanceStatus.neutral),
      ]);
      expect(find.byKey(const Key('rd-event-write-unexcused')), findsOneWidget);
      expect(find.byKey(const Key('rd-event-write-open')), findsOneWidget);
      expect(find.text('Offene anschreiben (2)'), findsOneWidget);
      expect(find.textContaining('Name3'), findsOneWidget);
    });

    testWidgets('no row without open people', (tester) async {
      await pump(tester, [m(1, AttendanceStatus.present), m(2, AttendanceStatus.excused)]);
      expect(find.byKey(const Key('rd-event-write-open')), findsNothing);
    });

    testWidgets('hidden for helpers', (tester) async {
      await pump(tester, [m(3, AttendanceStatus.neutral)], role: Role.helper);
      expect(find.byKey(const Key('rd-event-write-open')), findsNothing);
    });
  });
}
