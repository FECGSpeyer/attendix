import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/organisation_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/router/app_routes.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/features/people/presentation/pages/handover_detail_page.dart';
import 'package:attendix/features/people/presentation/pages/handover_page.dart';
import 'package:attendix/features/settings/data/handover_logic.dart' show HandoverData;
import 'package:attendix/l10n/l10n.dart';
import 'package:attendix/shared/widgets/components/components.dart' show RdPrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show GoTrueClient;

import '../../factories/test_factories.dart';
import '../../mocks/repository_mocks.dart';

class _MockGoTrueClient extends Mock implements GoTrueClient {}

class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(super.ref) {
    state = TestFactories.createTenant(
      id: 7,
      shortName: 'SO',
      longName: 'Stadtorchester',
      type: 'orchestra',
    );
  }
}

HandoverData? _opened;

/// Beta "Mitglieder übertragen", steps 1–3 for an Admin of "Stadtorchester";
/// [roleInTarget]: the viewer's role in the target "Jugendorchester" (null:
/// no member there).
Widget handoverApp({
  Role? roleInTarget,
  TextButtonThemeData? textButtons,
  MockPlayerRepository? playerRepo,
  String initialLocation = '/settings/handover',
  List<int>? initialSelectedIds,
}) {
  final target = TestFactories.createTenant(
    id: 8,
    shortName: 'JO',
    longName: 'Jugendorchester',
    type: 'choir',
  );
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/settings/handover',
        builder: (_, state) => RdHandoverPage(
          initialSelectedIds:
              initialSelectedIds ?? (state.extra is List<int> ? state.extra as List<int> : null),
        ),
      ),
      GoRoute(
        path: '/settings/handover/detail',
        builder: (_, state) {
          _opened = state.extra as HandoverData?;
          return RdHandoverDetailPage(data: _opened);
        },
      ),
    ],
  );
  final auth = _MockGoTrueClient();
  when(() => auth.currentUser).thenReturn(null);
  return ProviderScope(
    overrides: [
      supabaseAuthProvider.overrideWithValue(auth),
      initialRedesignSettingsProvider.overrideWithValue(
        const RedesignSettings(world: RdFarbwelt.petrol),
      ),
      effectiveRoleProvider.overrideWithValue(Role.admin),
      currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref)),
      userTenantsProvider.overrideWith(
        (ref) async => [
          TestFactories.createTenant(
            id: 7,
            longName: 'Stadtorchester',
            type: 'orchestra',
          ).copyWith(role: Role.admin.value),
          if (roleInTarget != null) target.copyWith(role: roleInTarget.value),
        ],
      ),
      linkedTenantsProvider.overrideWith((ref) async => [target]),
      groupsProvider.overrideWith(
        (ref) async => [
          TestFactories.createGroup(id: 1, name: 'Flöte'),
          TestFactories.createGroup(id: 2, name: 'Klarinette'),
          TestFactories.createGroup(id: 3, name: 'Dirigenten', maingroup: true),
        ],
      ),
      mainGroupProvider.overrideWith(
        (ref) async => TestFactories.createGroup(id: 3, name: 'Dirigenten', maingroup: true),
      ),
      playersProvider.overrideWith(
        (ref) async => [
          TestFactories.createPerson(
            id: 31,
            firstName: 'Anna',
            lastName: 'Berg',
            instrument: 1,
            birthday: '2010-03-04',
          ),
          TestFactories.createPerson(
            id: 32,
            firstName: 'Ben',
            lastName: 'Krause',
            instrument: 1,
            birthday: '2011-07-19',
          ),
          TestFactories.createPerson(
            id: 33,
            firstName: 'Carla',
            lastName: 'Wolf',
            instrument: 2,
            birthday: '2009-11-02',
          ),
          TestFactories.createPerson(
            id: 34,
            firstName: 'Karl',
            lastName: 'Chef',
            instrument: 3,
            birthday: '1985-05-12',
          ),
        ],
      ),
      if (playerRepo != null) playerRepositoryWithTenantProvider.overrideWithValue(playerRepo),
    ],
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light)
          .copyWith(textButtonTheme: textButtons),
      routerConfig: router,
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// REDESIGN: 3-step handover flow with explicit "Bleiben die Mitglieder in ...?"
/// question, full instance member selection (including main group), search
/// preserving selection, and Step 3 bulk voice/instrument assignment.
void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('de_DE');
    await initializeDateFormatting('de');
  });

  testWidgets(
    'non-lead of target: Step 1 -> Step 2 (all members incl. Dirigenten & search) -> Step 3 request flow',
    (tester) async {
      tester.view.physicalSize = const Size(393, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repo = MockPlayerRepository();
      when(() => repo.getTargetTenantGroups(8)).thenAnswer(
        (_) async => [
          TestFactories.createGroup(id: 10, name: 'Sopran'),
          TestFactories.createGroup(id: 11, name: 'Tenor'),
        ],
      );

      _opened = null;
      await tester.pumpWidget(handoverApp(roleInTarget: Role.player, playerRepo: repo));
      await _settle(tester);

      // Step 1: Ziel & Art
      expect(find.text('Schritt 1 von 3'), findsOneWidget);
      expect(find.text('Mitglieder übertragen'), findsOneWidget);
      expect(
        find.textContaining('Du bist bei „Jugendorchester“ keine Leitung'),
        findsOneWidget,
      );
      expect(find.text('Bleiben die Mitglieder in Stadtorchester?'), findsOneWidget);
      expect(
        find.text('Werden hier archiviert, sobald Jugendorchester bestätigt.'),
        findsOneWidget,
      );
      expect(find.text('Hauptgruppe einbeziehen'), findsNothing);

      RdPrimaryButton stepBtn() =>
          tester.widget<RdPrimaryButton>(find.byType(RdPrimaryButton));
      expect(stepBtn().label, 'Mitglieder auswählen');
      expect(stepBtn().onPressed, isNull, reason: 'nothing chosen yet');

      await tester.tap(find.byKey(const Key('rd-handover-stay')));
      await _settle(tester);
      expect(stepBtn().onPressed, isNotNull);

      await tester.tap(find.byType(RdPrimaryButton));
      await _settle(tester);

      // Step 2: Mitglieder auswählen (all 4 members including Dirigenten, no main-group toggle)
      expect(find.text('Schritt 2 von 3'), findsOneWidget);
      expect(find.text('Inkl. Dirigenten'), findsNothing);
      expect(find.text('4 MITGLIEDER'), findsOneWidget);
      expect(find.text('Karl Chef'), findsOneWidget);
      expect(find.text('Anna Berg'), findsOneWidget);

      // Toggle select all / deselect all
      await tester.tap(find.text('Alle auswählen'));
      await _settle(tester);
      expect(find.text('4 ausgewählt'), findsOneWidget);
      expect(find.text('Auswahl aufheben'), findsOneWidget);

      await tester.tap(find.text('Auswahl aufheben'));
      await _settle(tester);
      expect(find.text('0 ausgewählt'), findsOneWidget);
      expect(stepBtn().onPressed, isNull);

      // Pick Anna Berg, then search for Karl Chef and pick him too -> keeps both selected
      await tester.tap(find.text('Anna Berg'));
      await _settle(tester);
      expect(find.text('1 ausgewählt'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('rd-handover-search')), 'Karl');
      await _settle(tester);
      expect(find.text('Anna Berg'), findsNothing);
      expect(find.text('Karl Chef'), findsOneWidget);
      expect(find.text('1 ausgewählt'), findsOneWidget);

      await tester.tap(find.text('Karl Chef'));
      await _settle(tester);
      expect(find.text('2 ausgewählt'), findsOneWidget);

      // Proceed to Step 3
      await tester.tap(find.byType(RdPrimaryButton));
      await _settle(tester);

      expect(_opened?.stayInInstance, isTrue);
      expect(_opened?.sourceTenantName, 'Stadtorchester');
      expect(_opened?.persons.map((p) => p.id).toList(), [34, 31]);

      // Step 3: Stimmen zuordnen + summary banner + "Alle zuordnen"
      expect(find.text('Schritt 3 von 3'), findsOneWidget);
      expect(find.text('Stimmen zuordnen'), findsOneWidget);
      expect(
        find.text(
          'Anfrage an Jugendorchester: Die 2 Mitglieder bleiben zusätzlich in Stadtorchester aktiv.',
        ),
        findsOneWidget,
      );
      expect(stepBtn().label, '2 Anfragen senden');

      // Bulk-assign Tenor to all selected members
      await tester.tap(find.text('Alle zuordnen'));
      await _settle(tester);
      await tester.tap(find.text('Tenor').last);
      await _settle(tester);

      expect(find.text('Tenor'), findsNWidgets(2));
    },
  );

  testWidgets(
    'Admin of target: no request note, direct archive hint and Step 3 warning banner',
    (tester) async {
      tester.view.physicalSize = const Size(393, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repo = MockPlayerRepository();
      when(() => repo.getTargetTenantGroups(8)).thenAnswer(
        (_) async => [TestFactories.createGroup(id: 10, name: 'Sopran')],
      );

      await tester.pumpWidget(handoverApp(roleInTarget: Role.admin, playerRepo: repo));
      await _settle(tester);

      expect(find.textContaining('keine Leitung'), findsNothing);
      expect(find.text('Werden nach der Übertragung hier archiviert.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('rd-handover-move')));
      await _settle(tester);
      await tester.tap(find.byType(RdPrimaryButton));
      await _settle(tester);

      await tester.tap(find.text('Anna Berg'));
      await _settle(tester);
      await tester.tap(find.byType(RdPrimaryButton));
      await _settle(tester);

      expect(find.text('Schritt 3 von 3'), findsOneWidget);
      expect(
        find.text(
          'Kompletter Wechsel: Das Mitglied wird nach der Übertragung in Stadtorchester archiviert.',
        ),
        findsOneWidget,
      );
      final btn = tester.widget<RdPrimaryButton>(find.byType(RdPrimaryButton));
      expect(btn.label, '1 Mitglied übertragen');
      expect(_opened?.doneRoute, '/settings/org-settings');
    },
  );

  testWidgets(
    'opened from Mitglieder tab: back link reads "Mitglieder" and doneRoute returns to members tab',
    (tester) async {
      tester.view.physicalSize = const Size(393, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repo = MockPlayerRepository();
      when(() => repo.getTargetTenantGroups(8)).thenAnswer(
        (_) async => [TestFactories.createGroup(id: 10, name: 'Sopran')],
      );

      _opened = null;
      await tester.pumpWidget(
        handoverApp(
          roleInTarget: Role.admin,
          playerRepo: repo,
          initialLocation: '/settings/handover?from=mitglieder',
        ),
      );
      await _settle(tester);

      expect(find.text('Mitglieder'), findsOneWidget);
      expect(find.text('Organisation'), findsNothing);

      await tester.tap(find.byKey(const Key('rd-handover-stay')));
      await _settle(tester);
      await tester.tap(find.byType(RdPrimaryButton));
      await _settle(tester);

      await tester.tap(find.text('Anna Berg'));
      await _settle(tester);
      await tester.tap(find.byType(RdPrimaryButton));
      await _settle(tester);

      expect(_opened?.doneRoute, RedesignRoutes.members);
    },
  );

  testWidgets(
    'pre-selected IDs from multiselect survive Step 1 -> Step 2 transition',
    (tester) async {
      tester.view.physicalSize = const Size(393, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repo = MockPlayerRepository();
      when(() => repo.getTargetTenantGroups(8)).thenAnswer(
        (_) async => [TestFactories.createGroup(id: 10, name: 'Sopran')],
      );

      await tester.pumpWidget(
        handoverApp(
          roleInTarget: Role.admin,
          playerRepo: repo,
          initialLocation: '/settings/handover?from=mitglieder',
          initialSelectedIds: const [31],
        ),
      );
      await _settle(tester);

      await tester.tap(find.byKey(const Key('rd-handover-stay')));
      await _settle(tester);
      await tester.tap(find.byType(RdPrimaryButton));
      await _settle(tester);

      expect(find.text('Schritt 2 von 3'), findsOneWidget);
      expect(find.text('1 ausgewählt'), findsOneWidget);
    },
  );
}
