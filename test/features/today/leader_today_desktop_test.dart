// The desktop "Heute" of the Leitung: which roles get it, and the rules of
// "Zu erledigen" (what is a task, what only leads somewhere).
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/features/today/data/providers/today_providers.dart';
import 'package:attendix/features/today/presentation/pages/today_page.dart';
import 'package:attendix/shared/shell/app_shell.dart';
import 'package:attendix/shared/widgets/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/today_desktop_fixture.dart';
import '../../golden/support/golden_world.dart';
import '../../ui/ui_layout_invariants.dart';

const _desktop = UiViewportProfile(name: 'desktop 1440', size: Size(1440, 900), platform: TargetPlatform.macOS);

Future<void> _pump(
  WidgetTester tester,
  Role role, {
  UiViewportProfile profile = _desktop,
  List<Override> overrides = const [],
  Map<String, List<Map<String, dynamic>>> tables = const {},
}) =>
    pumpUiApp(
      tester,
      const RdTodayPage(),
      profile: profile,
      tables: tables,
      path: '/heute',
      shell: (child) => RdShell(child: child),
      overrides: [...worldOverrides(role: role), ...todayDesktopOverrides(), ...overrides],
    );

void main() {
  group('Rollen-Weiche', () {
    for (final role in [Role.admin, Role.responsible]) {
      testWidgets('${role.name} on the desktop gets "Zu erledigen" and "Nächste Termine"', (tester) async {
        await _pump(tester, role);
        expect(find.text('Zu erledigen'), findsOneWidget);
        expect(find.text('Nächste Termine'), findsOneWidget);
        expect(find.text('Braucht deine Aufmerksamkeit'), findsNothing);
        expect(find.byKey(const Key('rd-today-next')), findsOneWidget);
      });
    }

    for (final role in [Role.helper, Role.viewer]) {
      testWidgets('${role.name} on the desktop keeps the earlier Heute', (tester) async {
        await _pump(tester, role);
        expect(find.text('Zu erledigen'), findsNothing);
        expect(find.text('Nächste Termine'), findsNothing);
        expect(find.byKey(const Key('rd-events-add')), findsNothing);
      });
    }

    testWidgets('admin on a phone keeps the earlier Heute', (tester) async {
      await _pump(tester, Role.admin, profile: UiViewportProfile.iphone);
      expect(find.text('Zu erledigen'), findsNothing);
      expect(find.text('Braucht deine Aufmerksamkeit'), findsOneWidget);
    });
  });

  group('Zu erledigen', () {
    testWidgets('tasks have a button, navigation rows a count; sign-outs are no task', (tester) async {
      await _pump(tester, Role.admin);
      // Not yet recorded: the one main button (the next Termin is not today).
      expect(find.widgetWithText(RdPrimaryButton, 'Erfassen'), findsOneWidget);
      expect(find.widgetWithText(RdOutlineButton, 'Anwesenheit erfassen'), findsOneWidget);
      expect(find.widgetWithText(RdPrimaryButton, 'Anwesenheit erfassen'), findsNothing);
      // Open answers shortly before the deadline.
      expect(find.text('9 ohne Antwort · Vortrag ${_dm(10)}'), findsOneWidget);
      expect(find.widgetWithText(RdOutlineButton, 'Erinnern'), findsOneWidget);
      // Due Vorbereitung, ticked off on Heute.
      expect(find.text('Noten kopieren'), findsOneWidget);
      expect(find.widgetWithText(RdOutlineButton, 'Abhaken'), findsOneWidget);
      // Navigation rows.
      expect(find.text('2 neue Anmeldungen'), findsOneWidget);
      expect(find.text('4 Problemfälle'), findsOneWidget);
      // Sign-outs: in the card of the next Termin, not as a task.
      expect(find.textContaining('Abmeldungen'), findsNothing);
      expect(find.byKey(const Key('rd-today-reasons')), findsOneWidget);
      // Count of the section = its rows.
      expect(find.byWidgetPredicate((w) => w is RdCountBadge && w.count == 5), findsOneWidget);
    });

    testWidgets('open answers with a deadline further away are no task', (tester) async {
      await _pump(tester, Role.admin, overrides: todayDesktopOverrides(remindDeadlineDays: 9));
      expect(find.textContaining('ohne Antwort'), findsNothing);
      // The Probenwochenende (deadline in 16 days, 16 open) neither.
      expect(find.byKey(const Key('rd-today-todo-remind-104')), findsNothing);
    });

    testWidgets('nobody the sheet would remind (stand-ins of a duty Termin): no task', (tester) async {
      await _pump(tester, Role.admin, overrides: [
        rdOpenPersonsProvider.overrideWith((ref, id) async => const <Person>[]),
      ]);
      expect(find.textContaining('ohne Antwort'), findsNothing);
    });

    testWidgets('"Abhaken" writes the checklist and offers "Rückgängig"', (tester) async {
      final vortrag = todayDesktopAttendances().firstWhere((a) => a.id == 102);
      await _pump(tester, Role.admin, tables: {
        'attendance': [vortrag.toJson()..['tenantId'] = worldTenantId],
      });
      expect(find.text('Noten kopieren'), findsOneWidget);
      await tester.tap(find.widgetWithText(RdOutlineButton, 'Abhaken'));
      await tester.pump();
      // Hidden at once, while the write runs.
      expect(find.text('Noten kopieren'), findsNothing);
      await settleUi(tester);
      expect(find.text('Abgehakt: Noten kopieren'), findsOneWidget);
      expect(find.textContaining(RegExp('rückgängig', caseSensitive: false)), findsOneWidget);
    });

    testWidgets('"Abhaken" that cannot be saved shows the task again', (tester) async {
      await _pump(tester, Role.admin);
      await tester.tap(find.widgetWithText(RdOutlineButton, 'Abhaken'));
      await settleUi(tester);
      expect(find.text('Noten kopieren'), findsOneWidget);
      expect(find.textContaining('Abgehakt'), findsNothing);
    });

    testWidgets('more than three due tasks become one row', (tester) async {
      await _pump(tester, Role.admin, overrides: todayDesktopOverrides(prepTasks: 4));
      expect(find.text('4 Aufgaben zur Vorbereitung fällig'), findsOneWidget);
      expect(find.text('Abhaken'), findsNothing);
    });

    testWidgets('nothing to do: one quiet line', (tester) async {
      await _pump(tester, Role.admin, overrides: todayDesktopOverrides(empty: true));
      expect(find.text('Nichts zu erledigen.'), findsOneWidget);
      expect(find.byType(RdPrimaryButton), findsNothing);
    });

    testWidgets('the next Termin today: "Anwesenheit erfassen" is the main button', (tester) async {
      await _pump(tester, Role.admin, overrides: [
        realtimeAttendanceListProvider.overrideWith((ref) async => [
              for (final a in todayDesktopAttendances()) a.id == 101 ? a.copyWith(date: todayDesktopDay(0), startTime: '23:58', endTime: '23:59') : a,
            ]),
      ]);
      expect(find.widgetWithText(RdPrimaryButton, 'Anwesenheit erfassen'), findsOneWidget);
      expect(find.widgetWithText(RdOutlineButton, 'Erfassen'), findsOneWidget);
    });
  });

  group('Nächste Termine', () {
    testWidgets('holidays in date order, multi-day Termine, deadlines with the weekday', (tester) async {
      await _pump(tester, Role.admin);
      expect(find.textContaining('Weihnachtsferien · '), findsOneWidget);
      final holiday = tester.getRect(find.textContaining('Weihnachtsferien · '));
      final vortrag = tester.getRect(find.text('Vortrag').last);
      expect(holiday.top, lessThan(vortrag.top));
      expect(find.text('Probenwochenende'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^Antwort bis [A-Z][a-z] \d')), findsWidgets);
    });
  });
}

String _dm(int days) {
  final d = todayDesktopDate(days);
  return '${d.day}.${d.month}.';
}
