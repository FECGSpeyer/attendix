import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/organisation_providers.dart';
import 'package:attendix/core/providers/plan_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/role_permission_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/attendance/attendance.dart';
import 'package:attendix/data/models/organisation/organisation.dart';
import 'package:attendix/data/models/plan/plan.dart';
import 'package:attendix/features/attendance/presentation/pages/events_page.dart';
import 'package:attendix/features/organisation/presentation/widgets/org_info_sheet.dart';
import 'package:attendix/features/organisation/presentation/widgets/org_plans_ui.dart';
import 'package:attendix/features/planning/presentation/pages/plan_viewer_page.dart';
import 'package:attendix/features/planning/presentation/pages/public_planning_page.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:attendix/shared/shell/app_sidebar.dart';
import 'package:attendix/shared/widgets/components/group_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../factories/test_factories.dart';

final _tenantHome = TestFactories.createTenant(id: 7, shortName: 'PC', longName: 'Posaunenchor');
final _tenantOther = TestFactories.createTenant(id: 8, shortName: 'JC', longName: 'Jugendchor');
final _tenantExternal = TestFactories.createTenant(id: 9, shortName: 'EX', longName: 'Gastgruppe');
const _org = Organisation(id: 42, name: 'FECG Speyer');

class _FixedTenant extends CurrentTenantNotifier {
  _FixedTenant(super.ref) {
    state = _tenantHome;
  }
}

Widget _wrap(Widget child, {List<Override> overrides = const []}) => ProviderScope(
      overrides: [
        currentTenantProvider.overrideWith(_FixedTenant.new),
        effectiveRoleProvider.overrideWithValue(Role.admin),
        ...overrides,
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
        home: Scaffold(body: child),
      ),
    );

String _isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('de_DE');
  });

  group('rdTodayOrgPlans', () {
    final now = DateTime(2026, 11, 27, 12, 45);
    const fields = [
      PlanField(id: '1', name: '123', time: '5'),
      PlanField(id: '2', name: 'Trefft', time: '60'),
    ];

    test('picks today ad-hoc and other-group ORG plans, sorts live first, skips own & unpublished', () {
      final own = OrgPlanEntry.attendance(PlanAttendance(
        id: 1,
        tenantId: 7,
        tenantName: 'Posaunenchor',
        date: '2026-11-27',
        isOrgPlan: true,
        plan: const Plan(title: 'Eigene Probe', time: '12:30', fields: fields),
      ));
      final otherLater = OrgPlanEntry.attendance(PlanAttendance(
        id: 2,
        tenantId: 8,
        tenantName: 'Jugendchor',
        date: '2026-11-27',
        isOrgPlan: true,
        plan: const Plan(title: 'Abendprobe', time: '19:00', fields: fields),
      ));
      final adHocLive = OrgPlanEntry.adHoc(const SharedPlan(
        id: 'sp1',
        editKey: 'k',
        planTitle: 'Wortunterhaltung',
        date: '2026-11-27',
        time: '12:35',
        fields: fields,
      ));
      final unpublished = OrgPlanEntry.adHoc(const SharedPlan(
        id: 'sp2',
        editKey: 'k',
        planTitle: 'Entwurf',
        date: '2026-11-27',
        time: '12:35',
        fields: fields,
        unpublished: true,
      ));
      final tomorrow = OrgPlanEntry.adHoc(const SharedPlan(
        id: 'sp3',
        editKey: 'k',
        planTitle: 'Morgen',
        date: '2026-11-28',
        time: '12:35',
        fields: fields,
      ));

      final items = rdTodayOrgPlans(
        [own, otherLater, adHocLive, unpublished, tomorrow],
        currentTenantId: 7,
        now: now,
      );
      expect(items.map((i) => i.entry.title), ['Wortunterhaltung', 'Abendprobe']);
      expect(items.first.isLive, isTrue);
      expect(items.first.currentItem, 'Trefft');
      expect(items.last.isLive, isFalse);
    });
  });

  group('PlanViewerPage origin context', () {
    testWidgets('shows origin badge, hint, custom back label, and switch-group action', (tester) async {
      var switched = false;
      await tester.pumpWidget(_wrap(
        PlanViewerPage(
          attendance: const PlanAttendance(
            id: 5,
            date: '2026-11-27',
            plan: Plan(
              title: 'Wortunterhaltung',
              time: '12:32',
              fields: [PlanField(id: 'a', name: 'Trefft', time: '30')],
            ),
          ),
          backLabel: 'Schließen',
          originBadge: 'ORG · Jugendchor',
          originHint: 'FECG Speyer',
          openInGroupAction: (label: 'In „JC“ öffnen', onTap: () => switched = true),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Schließen'), findsOneWidget);
      expect(find.byKey(const Key('rd-plan-view-origin')), findsOneWidget);
      expect(find.text('ORG · Jugendchor'), findsOneWidget);
      expect(find.text('FECG Speyer'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rd-plan-view-switch-group')));
      expect(switched, isTrue);
    });
  });

  group('RdTodayOrgPlansCard', () {
    testWidgets('renders today ORG plan card with ORG badge when org & entry exist', (tester) async {
      final today = _isoDay(DateTime.now());
      final entry = OrgPlanEntry.adHoc(SharedPlan(
        id: 'sp1',
        editKey: 'k',
        planTitle: 'Wortunterhaltung',
        date: today,
        time: '19:00',
        fields: const [PlanField(id: 'a', name: 'Gesang', time: '10')],
      ));

      await tester.pumpWidget(_wrap(
        const RdTodayOrgPlansCard(),
        overrides: [
          currentOrganisationProvider.overrideWith((_) async => _org),
          orgPlansProvider.overrideWith((_) async => [entry]),
        ],
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('rd-today-org-plans-card')), findsOneWidget);
      expect(find.text('Wortunterhaltung'), findsOneWidget);
      expect(find.text('FECG Speyer'), findsOneWidget);
      expect(find.text('Ohne Termin'), findsNothing); // free plans carry no tag
    });

    testWidgets('free plan names the group that added it to the organisation', (tester) async {
      final entry = OrgPlanEntry.adHoc(
        SharedPlan(
          id: 'sp2',
          editKey: 'k',
          planTitle: 'Gottesdienst',
          date: _isoDay(DateTime.now()),
          time: '09:35',
          fields: const [PlanField(id: 'a', name: 'Lied', time: '5')],
        ),
        groupName: 'Orchester Speyer',
      );

      await tester.pumpWidget(_wrap(
        const RdTodayOrgPlansCard(),
        overrides: [
          currentOrganisationProvider.overrideWith((_) async => _org),
          orgPlansProvider.overrideWith((_) async => [entry]),
        ],
      ));
      await tester.pumpAndSettle();

      expect(find.text('Orchester Speyer'), findsOneWidget);
    });

    testWidgets('renders nothing without an organisation', (tester) async {
      await tester.pumpWidget(_wrap(
        const RdTodayOrgPlansCard(),
        overrides: [
          currentOrganisationProvider.overrideWith((_) async => null),
        ],
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('rd-today-org-plans-card')), findsNothing);
    });
  });

  group('RdEventsPage 3rd segment Org-Pläne & ORG pill', () {
    testWidgets('shows Org-Pläne segment & ORG pill on own org Termin when org exists', (tester) async {
      final today = _isoDay(DateTime.now());
      final ownOrgTermin = Attendance(
        id: 101,
        tenantId: 7,
        date: today,
        typeInfo: 'Konzert',
        isOrgPlan: true,
      );
      final orgEntry = OrgPlanEntry.adHoc(SharedPlan(
        id: 'sp-9',
        editKey: 'k',
        planTitle: 'Wortunterhaltung',
        date: today,
        time: '12:32',
        fields: const [PlanField(id: '1', name: 'Trefft', time: '20')],
      ));

      final router = GoRouter(
        initialLocation: '/termine',
        routes: [
          GoRoute(path: '/termine', builder: (_, __) => const RdEventsPage()),
          GoRoute(path: '/settings/org-plans', builder: (_, __) => const Scaffold(body: Text('org-plans-page'))),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(ProviderScope(
        overrides: [
          currentTenantProvider.overrideWith(_FixedTenant.new),
          effectiveRoleProvider.overrideWithValue(Role.admin),
          canCreateAttendanceProvider.overrideWithValue(false),
          currentOrganisationProvider.overrideWith((_) async => _org),
          orgPlansProvider.overrideWith((_) async => [orgEntry]),
          mySharedPlansProvider.overrideWith((_) async => const []),
          realtimeAttendanceListProvider.overrideWith((_) async => [ownOrgTermin]),
          attendanceTypesProvider.overrideWith((_) async => const []),
        ],
        child: MaterialApp.router(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
          routerConfig: router,
        ),
      ));
      await tester.pumpAndSettle();

      // Own ORG Termin names the organisation in its details line in Kommend.
      expect(find.text('Konzert'), findsOneWidget);
      expect(find.textContaining('FECG Speyer', findRichText: true), findsOneWidget);
      // 3rd segment "Ablaufpläne" is visible.
      expect(find.text('Ablaufpläne'), findsOneWidget);

      await tester.tap(find.text('Ablaufpläne'));
      await tester.pumpAndSettle();

      expect(find.text('Wortunterhaltung'), findsOneWidget);
      expect(find.text('Ohne Termin'), findsNothing); // free plans carry no tag
      // "+" creates a free/external Ablaufplan here, not a Termin of the own group.
      expect(find.byKey(const Key('rd-org-plans-add')), findsOneWidget);
      expect(find.byKey(const Key('rd-events-add')), findsNothing);
    });

    testWidgets('shows Ablaufpläne segment & free/external plans even WITHOUT an organisation', (tester) async {
      final now = DateTime.now();
      final today = _isoDay(now);
      final yesterday = _isoDay(now.subtract(const Duration(days: 2)));
      final myPlans = [
        SharedPlan(
          id: 'ext-upcoming',
          editKey: 'ek-1',
          planTitle: 'Gast-Gottesdienst Neustadt',
          date: today,
          time: '10:00',
          fields: const [PlanField(id: 'f1', name: 'Predigt', time: '30')],
          creatorUserId: 'user-1',
        ),
        SharedPlan(
          id: 'ext-past',
          editKey: 'ek-2',
          planTitle: 'Vergangener Gastdienst',
          date: yesterday,
          time: '10:00',
          fields: const [PlanField(id: 'f2', name: 'Segen', time: '5')],
          creatorUserId: 'user-1',
        ),
        SharedPlan(
          id: 'org-owned',
          editKey: 'ek-3',
          planTitle: 'Bereits in Org',
          date: today,
          time: '15:00',
          orgId: 9,
          fields: const [PlanField(id: 'f3', name: 'Vorspiel', time: '10')],
          creatorUserId: 'user-1',
        ),
      ];

      final router = GoRouter(
        initialLocation: '/termine',
        routes: [
          GoRoute(path: '/termine', builder: (_, __) => const RdEventsPage()),
          GoRoute(path: '/settings/planung', builder: (_, __) => const Scaffold(body: Text('planung-editor'))),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(ProviderScope(
        overrides: [
          currentTenantProvider.overrideWith(_FixedTenant.new),
          effectiveRoleProvider.overrideWithValue(Role.admin),
          canCreateAttendanceProvider.overrideWithValue(true),
          currentOrganisationProvider.overrideWith((_) async => null),
          orgPlansProvider.overrideWith((_) async => const []),
          mySharedPlansProvider.overrideWith((_) async => myPlans),
          realtimeAttendanceListProvider.overrideWith((_) async => const []),
          attendanceTypesProvider.overrideWith((_) async => const []),
        ],
        child: MaterialApp.router(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
          routerConfig: router,
        ),
      ));
      await tester.pumpAndSettle();

      // Even without an org, leads see "Ablaufpläne".
      expect(find.text('Ablaufpläne'), findsOneWidget);
      await tester.tap(find.text('Ablaufpläne'));
      await tester.pumpAndSettle();

      expect(find.text('FREIE & EXTERNE PLÄNE'), findsOneWidget);
      expect(find.text('Gast-Gottesdienst Neustadt'), findsOneWidget);
      // Plan with orgId != null is excluded from the free section so it never duplicates.
      expect(find.text('Bereits in Org'), findsNothing);
      // Past free plans are accessible via the compact history row.
      expect(find.byKey(const Key('rd-events-plans-past')), findsOneWidget);
      expect(find.byKey(const Key('rd-org-plans-add')), findsOneWidget);

      await tester.tap(find.byKey(const Key('rd-events-plans-past')));
      await tester.pumpAndSettle();
      expect(find.text('Vergangener Gastdienst'), findsOneWidget);
    });

    testWidgets('RdTodayOrgPlansCard shows today free/external plan even without an organisation', (tester) async {
      final today = _isoDay(DateTime.now());
      final freeToday = SharedPlan(
        id: 'ext-today',
        editKey: 'ek',
        planTitle: 'Gast-Gottesdienst Neustadt',
        date: today,
        time: '10:00',
        fields: const [PlanField(id: 'f1', name: 'Begrüßung', time: '10')],
        creatorUserId: 'user-1',
      );

      await tester.pumpWidget(_wrap(
        const RdTodayOrgPlansCard(),
        overrides: [
          currentTenantProvider.overrideWith(_FixedTenant.new),
          currentOrganisationProvider.overrideWith((_) async => null),
          orgPlansProvider.overrideWith((_) async => const []),
          mySharedPlansProvider.overrideWith((_) async => [freeToday]),
        ],
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('rd-today-free-plans-card')), findsOneWidget);
      expect(find.byKey(const Key('rd-today-org-plans-card')), findsNothing);
      expect(find.text('Gast-Gottesdienst Neustadt'), findsOneWidget);
      expect(find.text('Freier Plan'), findsOneWidget);
    });
  });

  group('RdGroupSwitchSheet organisation grouping', () {
    testWidgets('groups org tenants under org badge with manage link for leads', (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, __) => Scaffold(
              body: TextButton(
                onPressed: () => showRdGroupSwitchSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
          GoRoute(path: '/settings/org-settings', builder: (_, __) => const Scaffold(body: Text('org-settings'))),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(ProviderScope(
        overrides: [
          currentTenantProvider.overrideWith(_FixedTenant.new),
          effectiveRoleProvider.overrideWithValue(Role.admin),
          userTenantsProvider.overrideWith((_) async => [_tenantHome, _tenantOther, _tenantExternal]),
          currentOrganisationProvider.overrideWith((_) async => _org),
          linkedTenantsProvider.overrideWith((_) async => [_tenantOther]),
        ],
        child: MaterialApp.router(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
          routerConfig: router,
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('FECG Speyer'), findsOneWidget);
      expect(find.text('Organisation verwalten'), findsOneWidget);
      expect(find.text('WEITERE GRUPPEN'), findsOneWidget);
      expect(find.text('Posaunenchor'), findsOneWidget);
      expect(find.text('Jugendchor'), findsOneWidget);
      expect(find.text('Gastgruppe'), findsOneWidget);
    });
  });

  group('RdOrgInfoSheet', () {
    testWidgets('opens from tappable org pill and explains shared vs. group-local items', (tester) async {
      await tester.pumpWidget(_wrap(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showRdOrgInfoSheet(context),
            child: const Text('open-info'),
          ),
        ),
        overrides: [
          currentOrganisationProvider.overrideWith((_) async => _org),
          allLinkedTenantsProvider.overrideWith((_) async => [_tenantHome, _tenantOther]),
        ],
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('open-info'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('rd-org-info-sheet')), findsOneWidget);
      expect(find.text('FECG Speyer'), findsOneWidget);
      expect(find.text('2 verbundene Gruppen'), findsOneWidget);
      expect(find.text('Posaunenchor · Diese Gruppe'), findsOneWidget);
      expect(find.text('Jugendchor'), findsOneWidget);
      expect(find.text('Org-Pläne'), findsOneWidget);
      expect(find.textContaining('Team-Aufgaben gehören immer nur zu deiner jeweiligen Gruppe'), findsOneWidget);
      expect(find.byKey(const Key('rd-org-info-manage')), findsOneWidget);
    });
  });

  group('RdSidebar orgPlans routing', () {
    test('maps /settings/org-plans to RdSideExtra.orgPlans for leads', () {
      expect(
        rdSideExtraFor('/settings/org-plans', manage: true, team: false),
        RdSideExtra.orgPlans,
      );
      expect(
        rdSideExtraFor('/settings/org-plans/planung', manage: true, team: false),
        RdSideExtra.orgPlans,
      );
      expect(
        rdSideExtraFor('/settings/planung', manage: true, team: false),
        RdSideExtra.orgPlans,
      );
      expect(
        rdSideExtraFor('/settings/org-plans', manage: false, team: false),
        isNull,
      );
    });
  });

  group('P6 unified Ablaufpläne unit & flow tests', () {
    test('splitMyFreePlans excludes org plans, sorts upcoming asc + undated last, past desc', () {
      final now = DateTime(2026, 12, 11, 10, 0);
      final plans = [
        SharedPlan(id: 'org', editKey: 'k', planTitle: 'Org', date: '2026-12-12', orgId: 9),
        SharedPlan(id: 'undated', editKey: 'k', planTitle: 'Ohne Datum', date: ''),
        SharedPlan(id: 'future', editKey: 'k', planTitle: 'Zukunft', date: '2026-12-20'),
        SharedPlan(id: 'today', editKey: 'k', planTitle: 'Heute', date: '2026-12-11'),
        SharedPlan(id: 'past-old', editKey: 'k', planTitle: 'Alt', date: '2026-11-01'),
        SharedPlan(id: 'past-new', editKey: 'k', planTitle: 'Gestern', date: '2026-12-10'),
      ];
      final split = splitMyFreePlans(plans, now: now);
      expect(split.upcoming.map((p) => p.id), ['today', 'future', 'undated']);
      expect(split.past.map((p) => p.id), ['past-new', 'past-old']);
    });

    test('rdTodayFreePlans picks published free plans today, sorts live first, skips org & unpublished', () {
      final now = DateTime(2026, 12, 11, 10, 15);
      final plans = [
        SharedPlan(
          id: 'later',
          editKey: 'k',
          planTitle: 'Nachmittag',
          date: '2026-12-11',
          time: '15:00',
          fields: const [PlanField(id: '1', name: 'Start', time: '30')],
        ),
        SharedPlan(
          id: 'live',
          editKey: 'k',
          planTitle: 'Gastdienst',
          date: '2026-12-11',
          time: '10:00',
          fields: const [
            PlanField(id: '1', name: 'Begrüßung', time: '10'),
            PlanField(id: '2', name: 'Predigt', time: '30'),
          ],
        ),
        SharedPlan(
          id: 'org-plan',
          editKey: 'k',
          planTitle: 'Org',
          date: '2026-12-11',
          time: '10:00',
          orgId: 9,
          fields: const [PlanField(id: '1', name: 'X', time: '30')],
        ),
        SharedPlan(
          id: 'draft',
          editKey: 'k',
          planTitle: 'Entwurf',
          date: '2026-12-11',
          time: '10:00',
          unpublished: true,
          fields: const [PlanField(id: '1', name: 'X', time: '30')],
        ),
      ];
      final items = rdTodayFreePlans(plans, now: now);
      expect(items.map((i) => i.plan.id), ['live', 'later']);
      expect(items.first.isLive, isTrue);
      expect(items.first.currentItem, 'Predigt');
      expect(items.last.isLive, isFalse);
    });

    testWidgets('Free plan Card -> Viewer -> rd-plan-view-edit -> Editor (no double-pop crash)', (tester) async {
      final today = _isoDay(DateTime.now());
      final freePlan = SharedPlan(
        id: 'ext-edit-1',
        editKey: 'ek-1',
        planTitle: 'Gast-Gottesdienst Neustadt',
        date: today,
        time: '10:00',
        fields: const [PlanField(id: 'f1', name: 'Begrüßung', time: '15')],
      );
      SharedPlan? openedForEdit;

      final router = GoRouter(
        initialLocation: '/termine',
        routes: [
          GoRoute(
            path: '/termine',
            builder: (_, __) => const RdEventsPage(initialSegment: RdEventsSegment.orgPlans),
          ),
          GoRoute(
            path: '/settings/planung',
            builder: (_, state) {
              openedForEdit = state.extra is SharedPlan ? state.extra! as SharedPlan : null;
              return Scaffold(body: Text('editor:${openedForEdit?.planTitle ?? 'fresh'}'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(ProviderScope(
        overrides: [
          currentTenantProvider.overrideWith(_FixedTenant.new),
          effectiveRoleProvider.overrideWithValue(Role.admin),
          canCreateAttendanceProvider.overrideWithValue(true),
          currentOrganisationProvider.overrideWith((_) async => null),
          orgPlansProvider.overrideWith((_) async => const []),
          mySharedPlansProvider.overrideWith((_) async => [freePlan]),
          realtimeAttendanceListProvider.overrideWith((_) async => const []),
          attendanceTypesProvider.overrideWith((_) async => const []),
        ],
        child: MaterialApp.router(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
          routerConfig: router,
        ),
      ));
      await tester.pumpAndSettle();

      // 1. Tap free plan card -> opens PlanViewerPage.
      await tester.tap(find.byKey(const ValueKey('rd-free-plan-ext-edit-1')));
      await tester.pumpAndSettle();
      expect(find.byType(PlanViewerPage), findsOneWidget);
      expect(find.byKey(const Key('rd-plan-view-edit')), findsOneWidget);

      // 2. Tap edit button -> closes Viewer cleanly (single pop) & pushes Editor with extra.
      await tester.tap(find.byKey(const Key('rd-plan-view-edit')));
      await tester.pumpAndSettle();
      expect(find.text('editor:Gast-Gottesdienst Neustadt'), findsOneWidget);
      expect(openedForEdit?.id, 'ext-edit-1');

      // 3. Back from Editor returns to /termine cleanly (root route was NOT popped!).
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rd-free-plan-ext-edit-1')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PublicPlanningPage(initialPlan) loads saved fields without synchronous setState or song overwrite',
        (tester) async {
      final saved = SharedPlan(
        id: 'ext-saved',
        editKey: 'ek',
        planTitle: 'Trauung Familie Weber',
        date: '2026-12-24',
        time: '2026-12-24T14:30',
        fields: const [PlanField(id: 'f1', name: 'Chor/Orchester', time: '12')],
      );
      await tester.pumpWidget(_wrap(
        PublicPlanningPage(inApp: true, initialPlan: saved),
        overrides: [
          currentTenantProvider.overrideWith(_FixedTenant.new),
          currentOrganisationProvider.overrideWith((_) async => null),
          mySharedPlansProvider.overrideWith((_) async => [saved]),
        ],
      ));
      await tester.pumpAndSettle();

      expect(find.text('Trauung Familie Weber'), findsOneWidget);
      expect(find.text('Chor/Orchester'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('RdOrgPlansSegmentBody handles partial error without showing conflicting empty card & 320px/1.6x safe',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final today = _isoDay(DateTime.now());
      final freeToday = SharedPlan(
        id: 'ext-320',
        editKey: 'ek',
        planTitle: 'Gast-Gottesdienst Neustadt',
        date: today,
        time: '2026-12-11T10:00',
        fields: const [PlanField(id: 'f1', name: 'Begrüßung', time: '10')],
      );

      await tester.pumpWidget(ProviderScope(
        overrides: [
          currentTenantProvider.overrideWith(_FixedTenant.new),
          currentOrganisationProvider.overrideWith((_) async => _org),
          mySharedPlansProvider.overrideWith((_) async => [freeToday]),
          orgPlansProvider.overrideWith((_) async => throw Exception('offline')),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  RdTodayOrgPlansCard(),
                  RdOrgPlansSegmentBody(query: ''),
                ],
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Free plan renders cleanly (with formatted time "10:00–10:10", not raw ISO)
      expect(find.text('Gast-Gottesdienst Neustadt'), findsWidgets);
      expect(find.textContaining('2026-12-11T'), findsNothing);
      // Org error card renders, and NO duplicate empty-state card appears.
      expect(find.byKey(const Key('rd-events-org-plans-error')), findsOneWidget);
      expect(find.text('Keine bevorstehenden Org-Pläne'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
