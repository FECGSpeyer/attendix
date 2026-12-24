import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/providers/assistant_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/player_absence_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/tenant/tenant.dart';
import 'package:attendix/features/practice/data/practice_visibility.dart';
import 'package:attendix/features/settings/data/manage_logic.dart';
import 'package:attendix/features/settings/presentation/widgets/manage/manage_entries.dart';
import 'package:attendix/features/welcome/data/welcome_tour_logic.dart';
import 'package:attendix/features/welcome/presentation/pages/welcome_tour_page.dart';
import 'package:attendix/features/welcome/presentation/widgets/welcome_tour_gate.dart';
import 'package:attendix/shared/widgets/dialogs/native_app_ad.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../factories/test_factories.dart';
import '../../mocks/supabase_mocks.dart';

final _auth = () {
  final auth = MockGoTrueClient();
  when(() => auth.currentUser).thenReturn(null);
  when(() => auth.onAuthStateChange).thenAnswer((_) => const Stream.empty());
  return auth;
}();

class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(super.ref, Tenant tenant) {
    state = tenant;
  }
}

final _tenant = TestFactories.createTenant(id: 7, shortName: 'SO', longName: 'Stadtorchester', type: 'orchestra');

List<Override> _overrides({
  Role role = Role.player,
  bool multipleGroups = false,
  bool assistant = false,
  String? userId,
}) =>
    [
      supabaseAuthProvider.overrideWithValue(_auth),
      if (userId != null) currentAuthUserIdProvider.overrideWithValue(userId),
      initialRedesignSettingsProvider.overrideWithValue(const RedesignSettings()),
      currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref, _tenant)),
      userTenantsProvider.overrideWith((ref) async => [
            _tenant,
            if (multipleGroups) TestFactories.createTenant(id: 8, shortName: 'JC', longName: 'Jugendchor', type: 'choir'),
          ]),
      effectiveRoleProvider.overrideWithValue(role),
      assistantEnabledProvider.overrideWithValue(assistant),
      practiceToolsVisibleProvider.overrideWithValue(false),
      currentSelfServicePlayerProvider.overrideWith(
        (ref) async => TestFactories.createPerson(id: 1, firstName: 'Anna', lastName: 'Berg', tenantId: 7),
      ),
      canSelfReportAbsenceProvider.overrideWithValue(true),
      rdManageAccessProvider.overrideWithValue(
        RdManageAccess(
          isAdmin: role.isAdmin || role.isResponsible,
          isSuperAdmin: role.isAdmin,
          isGeneral: false,
          isOrchestra: true,
          showTeam: false,
        ),
      ),
    ];

Widget _app(Widget home, List<Override> overrides) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
        home: home,
      ),
    );

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('welcomeIntroFor', () {
    final now = DateTime(2027, 1, 10, 12);

    test('older accounts moved over from the old app', () {
      expect(welcomeIntroFor(DateTime(2025, 5, 1), now), WelcomeIntro.moved);
      expect(welcomeIntroFor(now.subtract(const Duration(days: 3)), now), WelcomeIntro.moved);
    });

    test('accounts of the last days get the plain welcome', () {
      expect(welcomeIntroFor(now.subtract(const Duration(hours: 2)), now), WelcomeIntro.fresh);
      expect(welcomeIntroFor(now.subtract(const Duration(days: 2)), now), WelcomeIntro.fresh);
    });

    test('an unknown creation date counts as moved', () {
      expect(welcomeIntroFor(null, now), WelcomeIntro.moved);
    });
  });

  group('welcomeTourSteps', () {
    test('member: Heute, Termine, Mehr', () {
      expect(welcomeTourSteps(const WelcomeTourContext(intro: WelcomeIntro.moved)), [
        WelcomeTourStep.intro,
        WelcomeTourStep.today,
        WelcomeTourStep.events,
        WelcomeTourStep.more,
        WelcomeTourStep.done,
      ]);
    });

    test('leadership with several groups also gets Mein Orchester and the group switch', () {
      expect(
        welcomeTourSteps(const WelcomeTourContext(
          intro: WelcomeIntro.moved,
          isLead: true,
          showManage: true,
          multipleGroups: true,
        )),
        [
          WelcomeTourStep.intro,
          WelcomeTourStep.today,
          WelcomeTourStep.events,
          WelcomeTourStep.manage,
          WelcomeTourStep.groups,
          WelcomeTourStep.more,
          WelcomeTourStep.done,
        ],
      );
    });

    test('without a Termine tab there is no Termine page', () {
      expect(
        welcomeTourSteps(const WelcomeTourContext(intro: WelcomeIntro.fresh, hasEventsTab: false)),
        isNot(contains(WelcomeTourStep.events)),
      );
    });
  });

  group('seen flag', () {
    test('is stored per account', () async {
      expect(await welcomeTourSeen('a'), isFalse);
      await markWelcomeTourSeen('a');
      expect(await welcomeTourSeen('a'), isTrue);
      expect(await welcomeTourSeen('b'), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(welcomeTourSeenKey('a')), isTrue);
    });

    test('the E2E switch counts as seen for everybody', () async {
      SharedPreferences.setMockInitialValues({welcomeTourOffKey: true});
      expect(await welcomeTourSeen('c'), isTrue);
    });
  });

  group('WelcomeTourPage', () {
    testWidgets('leadership walks through all pages and closes with „Los geht’s“', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(onPressed: () => showWelcomeTour(context), child: const Text('open')),
          ),
        ),
        _overrides(role: Role.admin, multipleGroups: true, assistant: true),
      ));
      await _settle(tester);
      await tester.tap(find.text('open'));
      await _settle(tester);

      expect(find.text('Attendix ist komplett neu gebaut'), findsOneWidget);
      expect(find.text('Rundgang starten'), findsOneWidget);
      expect(find.text('Überspringen'), findsOneWidget);

      final expectedTitles = [
        '„Heute“ ist deine Startseite',
        'Alle Termine in einem Reiter',
        'Die Verwaltung heißt jetzt „Mein Orchester“',
        'Gruppe wechseln mit einem Tipp',
        'Unter „Mehr“ gibt es Neues',
        'Alles bereit',
      ];
      for (final title in expectedTitles) {
        await tester.tap(find.byKey(const Key('welcome-tour-next')));
        await _settle(tester);
        expect(find.text(title), findsOneWidget, reason: title);
      }
      // Leadership texts and the assistant appear for this role.
      expect(find.text('Los geht’s'), findsOneWidget);
      expect(find.text('Überspringen'), findsNothing);

      await tester.tap(find.byKey(const Key('welcome-tour-next')));
      await _settle(tester);
      expect(find.byKey(const Key('welcome-tour')), findsNothing);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('member: no Verwaltung page, absence hint on Termine', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(
        const WelcomeTourPage(tourContext: WelcomeTourContext(intro: WelcomeIntro.fresh)),
        _overrides(),
      ));
      await _settle(tester);
      expect(find.text('Schön, dass du da bist'), findsOneWidget);

      await tester.tap(find.byKey(const Key('welcome-tour-next')));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('welcome-tour-next')));
      await _settle(tester);
      expect(find.text('Alle Termine in einem Reiter'), findsOneWidget);
      expect(find.textContaining('Abwesenheit eintragen'), findsOneWidget);

      await tester.tap(find.byKey(const Key('welcome-tour-next')));
      await _settle(tester);
      expect(find.text('Unter „Mehr“ gibt es Neues'), findsOneWidget);
      expect(find.text('Chat-Assistent: einfach fragen'), findsNothing);

      await tester.tap(find.byKey(const Key('welcome-tour-back')));
      await _settle(tester);
      expect(find.text('Alle Termine in einem Reiter'), findsOneWidget);
    });

    for (final size in const [Size(320, 568), Size(1280, 800)]) {
      testWidgets('no overflow at ${size.width.toInt()} px with large text', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(_app(
          const WelcomeTourPage(
            tourContext: WelcomeTourContext(intro: WelcomeIntro.moved, isLead: true, showManage: true, multipleGroups: true),
          ),
          _overrides(role: Role.admin, multipleGroups: true, assistant: true),
        ));
        await _settle(tester);
        for (var i = 0; i < 6; i++) {
          expect(tester.takeException(), isNull);
          await tester.tap(find.byKey(const Key('welcome-tour-next')));
          await _settle(tester);
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('WelcomeTourGate', () {
    testWidgets('opens the tour once per account', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(
        const WelcomeTourGate(child: Scaffold(body: Text('shell'))),
        _overrides(userId: 'user-1'),
      ));
      await _settle(tester);
      expect(find.byKey(const Key('welcome-tour')), findsOneWidget);
      expect(find.text('Willkommen in der neuen App'.toUpperCase()), findsOneWidget);
      expect(await welcomeTourSeen('user-1'), isTrue);

      await tester.tap(find.byKey(const Key('welcome-tour-skip')));
      await _settle(tester);
      expect(find.text('shell'), findsOneWidget);

      // Next start: already seen.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(
        const WelcomeTourGate(child: Scaffold(body: Text('shell'))),
        _overrides(userId: 'user-1'),
      ));
      await _settle(tester);
      expect(find.byKey(const Key('welcome-tour')), findsNothing);
    });

    testWidgets('waits until the web hint „Attendix als App verfügbar“ is closed', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(overrides: _overrides(userId: 'user-3'));
      addTearDown(container.dispose);
      container.read(nativeAppAdShowingProvider.notifier).state = true;

      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
          home: const WelcomeTourGate(child: Scaffold(body: Text('shell'))),
        ),
      ));
      await _settle(tester);
      expect(find.byKey(const Key('welcome-tour')), findsNothing);

      container.read(nativeAppAdShowingProvider.notifier).state = false;
      await _settle(tester);
      expect(find.byKey(const Key('welcome-tour')), findsOneWidget);
    });

    testWidgets('not without a signed-in account or for applicants', (tester) async {
      await tester.pumpWidget(_app(
        const WelcomeTourGate(child: Scaffold(body: Text('shell'))),
        _overrides(),
      ));
      await _settle(tester);
      expect(find.byKey(const Key('welcome-tour')), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(
        const WelcomeTourGate(child: Scaffold(body: Text('shell'))),
        _overrides(userId: 'user-2', role: Role.applicant),
      ));
      await _settle(tester);
      expect(find.byKey(const Key('welcome-tour')), findsNothing);
    });
  });
}
