import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_detail_providers.dart';
import 'package:attendix/core/providers/attendance_providers.dart';
import 'package:attendix/core/providers/attendance_rate_filter_providers.dart';
import 'package:attendix/core/providers/organisation_providers.dart';
import 'package:attendix/core/providers/plan_providers.dart';
import 'package:attendix/core/providers/player_absence_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/data/models/organisation/organisation.dart';
import 'package:attendix/data/models/plan/plan.dart';
import 'package:attendix/features/attendance/data/providers/events_providers.dart';
import 'package:attendix/features/attendance/presentation/pages/event_page.dart';
import 'package:attendix/features/attendance/presentation/pages/events_page.dart';
import 'package:attendix/features/attendance/presentation/pages/events_split_home.dart';
import 'package:attendix/features/planning/presentation/pages/plan_viewer_page.dart';
import 'package:attendix/features/today/data/providers/today_providers.dart';
import 'package:attendix/shared/shell/app_shell.dart';
import 'package:attendix/shared/widgets/components/components.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../golden/support/golden_world.dart';
import '../../ui/ui_layout_invariants.dart';

const _counts = RdStatusCounts(present: 6, lateAnnounced: 1, excused: 1, open: 2);

String _inDays(int days) {
  final d = DateTime.now().add(Duration(days: days));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

final _freePlan = SharedPlan(id: 'f1', editKey: 'k1', planTitle: 'Gottesdienst', date: _inDays(3), time: '10:00');
final _orgPlan = OrgPlanEntry.adHoc(
  SharedPlan(id: 'o1', editKey: 'k2', planTitle: 'Einsegnung', date: _inDays(8), time: '15:30', orgId: 42),
  groupName: 'FECG Speyer',
);

List<Override> _overrides(Role role, {bool plans = true}) => [
  ...worldOverrides(role: role),
  realtimeAttendanceListProvider.overrideWith((ref) async => worldAttendances),
  realtimePlayersProvider.overrideWith((ref) => Stream.value(worldPersons)),
  realtimePendingPlayersProvider.overrideWith((ref) => Stream.value(const [])),
  playersProvider.overrideWith((ref) async => worldPersons),
  playerAttendancePercentagesProvider.overrideWith((ref) async => worldPercentages),
  listAttendancePercentagesProvider.overrideWith((ref) async => worldPercentages),
  playerAbsencesProvider.overrideWith((ref) async => const []),
  currentSelfServicePlayerProvider.overrideWith((ref) async => worldPersons.first),
  rdAttendanceCountsProvider.overrideWith((ref, id) async => _counts),
  rdUpcomingCountsProvider.overrideWith((ref) async => const {21: _counts}),
  songsProvider.overrideWith((ref) async => worldSongs),
  attendanceDetailProvider.overrideWith((ref, id) async => worldAttendances.first),
  attendanceTypeForAttendanceProvider.overrideWith((ref, id) async => worldTypes.first),
  personAttendancesForAttendanceProvider.overrideWith((ref, id) async => worldAnswers),
  filteredPersonsForAttendanceProvider.overrideWith((ref, id) async => worldPersons),
  rdOpenPersonsProvider.overrideWith((ref, id) async => rdOpenPersons(worldAnswers, worldPersons)),
  currentOrganisationProvider.overrideWith((ref) async => const Organisation(id: 42, name: 'Stadtorchester Org')),
  orgPlansProvider.overrideWith((ref) async => plans ? [_orgPlan] : const <OrgPlanEntry>[]),
  mySharedPlansProvider.overrideWith((ref) async => plans ? [_freePlan] : const <SharedPlan>[]),
];

Future<void> _pump(
  WidgetTester tester, {
  String location = '/termine',
  Role role = Role.admin,
  bool plans = true,
}) => pumpUiApp(
  tester,
  const RdEventsSplitHome(),
  profile: UiViewportProfile.desktop,
  path: '/termine',
  location: location,
  shell: (child) => RdShell(child: child),
  overrides: _overrides(role, plans: plans),
);

Finder _segment(String label) => find.descendant(
  of: find.byType(RdSegmented<RdEventsSegment>),
  matching: find.text(label),
);

const _plansHint = 'Wähle links einen Ablaufplan aus.';

/// Title of the plan open on the right (the large heading of the viewer).
Finder _planTitle(String title) => find.descendant(
  of: find.byType(PlanViewerPage),
  matching: find.text(title),
);

/// Termine on wide screens: the right column follows the segment on the left.
void main() {
  testWidgets('Kommend: the next Termin is open on the right', (tester) async {
    await runCapturingFlutterErrors(() async {
      await _pump(tester);
      expect(find.byType(RdEventPage), findsOneWidget);
      expect(find.text(_plansHint), findsNothing);
    });
  });

  testWidgets('"Ablaufpläne" from the sidebar (?tab=plans): the first plan is open on the right', (tester) async {
    await runCapturingFlutterErrors(() async {
      await _pump(tester, location: '/termine?tab=plans');
      expect(find.byType(RdEventPage), findsNothing);
      expect(find.byType(PlanViewerPage), findsOneWidget);
      expect(_planTitle('Gottesdienst'), findsOneWidget);
      // Next to the list: no back link "‹ Ablaufpläne".
      expect(find.descendant(of: find.byType(PlanViewerPage), matching: find.byType(RdBackLink)), findsNothing);
    });
  });

  testWidgets('a tap on a plan shows it on the right, without opening a page', (tester) async {
    await runCapturingFlutterErrors(() async {
      await _pump(tester, location: '/termine?tab=plans');
      await tester.tap(find.text('Einsegnung'));
      await settleUi(tester, steps: 5);
      expect(find.byType(PlanViewerPage), findsOneWidget);
      expect(_planTitle('Einsegnung'), findsOneWidget);
      expect(_planTitle('Gottesdienst'), findsNothing);
    });
  });

  testWidgets('without upcoming plans the right column says to choose one', (tester) async {
    await runCapturingFlutterErrors(() async {
      await _pump(tester, location: '/termine?tab=plans', plans: false);
      expect(find.byType(RdEventPage), findsNothing);
      expect(find.byType(PlanViewerPage), findsNothing);
      expect(find.text(_plansHint), findsOneWidget);
    });
  });

  testWidgets('switching to "Ablaufpläne" replaces the Termin, back to "Kommend" reopens it', (tester) async {
    await runCapturingFlutterErrors(() async {
      await _pump(tester);
      expect(find.byType(RdEventPage), findsOneWidget);

      await tester.tap(_segment('Ablaufpläne'));
      await settleUi(tester, steps: 5);
      expect(find.byType(RdEventPage), findsNothing);
      expect(_planTitle('Gottesdienst'), findsOneWidget);

      await tester.tap(_segment('Kommend'));
      await settleUi(tester, steps: 5);
      expect(find.byType(RdEventPage), findsOneWidget);
      expect(find.byType(PlanViewerPage), findsNothing);
    });
  });

  testWidgets('Helfer without the "Ablaufpläne" segment keep the next Termin with ?tab=plans', (tester) async {
    await runCapturingFlutterErrors(() async {
      await _pump(tester, location: '/termine?tab=plans', role: Role.helper);
      expect(_segment('Ablaufpläne'), findsNothing);
      expect(find.byType(PlanViewerPage), findsNothing);
    });
  });
}
