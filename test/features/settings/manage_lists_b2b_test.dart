import 'dart:async';

import 'package:attendix/core/config/supabase_config.dart' show currentAuthUserIdProvider;
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/admin_providers.dart';
import 'package:attendix/core/providers/parent_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/viewer_providers.dart';
import 'package:attendix/core/router/app_routes.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/core/utils/parent_registration.dart' show kParentRegistrationKey;
import 'package:attendix/data/models/parent/parent_model.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/data/models/viewer/viewer.dart';
import 'package:attendix/data/repositories/admin_repository.dart' show TenantAdmin;
import 'package:attendix/features/settings/presentation/pages/admins_page.dart';
import 'package:attendix/features/people/presentation/pages/archive_page.dart';
import 'package:attendix/features/people/presentation/pages/parents_page.dart';
import 'package:attendix/features/people/presentation/pages/pending_page.dart';
import 'package:attendix/features/settings/presentation/widgets/manage/manage_list.dart' show rdLoadedValue;
import 'package:attendix/features/settings/data/left_players_actions.dart' show leftPlayersProvider;
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../factories/test_factories.dart';

/// Bounded pumps: loading spinners never settle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _app(Widget child, List<Override> overrides) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(
    locale: const Locale('de'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
    home: child,
  ),
);

void main() {
  group('Routes', () {
    test('Admins only for super admins, the other lists for leads', () {
      for (final route in [
        RedesignRoutes.parents,
        RedesignRoutes.viewers,
        RedesignRoutes.archive,
        RedesignRoutes.approvals,
      ]) {
        expect(RedesignRoutes.roleRedirect(route, Role.admin), isNull, reason: route);
        expect(RedesignRoutes.roleRedirect(route, Role.responsible), isNull, reason: route);
        expect(RedesignRoutes.roleRedirect(route, Role.helper), RedesignRoutes.me, reason: route);
        expect(RedesignRoutes.roleRedirect(route, Role.player), RedesignRoutes.me, reason: route);
        expect(RedesignRoutes.roleRedirect('$route/x', Role.viewer), RedesignRoutes.me, reason: route);
        expect(RedesignRoutes.roleRedirect(route, Role.parent), RedesignRoutes.me, reason: route);
      }
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.admins, Role.admin), isNull);
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.admins, Role.responsible), RedesignRoutes.manage);
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.admins, Role.helper), RedesignRoutes.me);
      expect(RedesignRoutes.admins, '/ich/verwaltung/admins');
      expect(RedesignRoutes.parents, '/ich/verwaltung/eltern');
      expect(RedesignRoutes.viewers, '/ich/verwaltung/beobachter');
      expect(RedesignRoutes.archive, '/ich/verwaltung/archiv');
      expect(RedesignRoutes.approvals, '/ich/verwaltung/freigaben');
    });
  });

  testWidgets('Admins: list, own entry marked, a tap offers "Admin entfernen"', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(const RdAdminsPage(), [
        adminsProvider.overrideWith(
          (ref) async => [
            TenantAdmin(userId: 'me', email: 'ich@test.de', createdAt: DateTime(2025, 3, 4)),
            const TenantAdmin(userId: 'u2', email: 'anna@test.de'),
          ],
        ),
        currentAuthUserIdProvider.overrideWithValue('me'),
      ]),
    );
    await _settle(tester);

    expect(find.text('Admins'), findsOneWidget);
    expect(find.text('ich@test.de'), findsOneWidget);
    expect(find.textContaining('Das bist du'), findsOneWidget);
    expect(find.text('anna@test.de'), findsOneWidget);
    expect(find.byKey(const Key('rd-manage-list-add')), findsOneWidget);

    await tester.tap(find.text('anna@test.de'));
    await _settle(tester);
    expect(find.text('Admin entfernen'), findsOneWidget);
  });

  testWidgets('Eltern: list and "Elternteil entfernen"', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(const RdParentsPage(), [
        parentsProvider.overrideWith(
          (ref) async => const [
            ParentModel(id: 1, appId: 'a', email: 'eva@test.de', firstName: 'Eva', lastName: 'Muster'),
          ],
        ),
      ]),
    );
    await _settle(tester);
    expect(find.text('Eltern'), findsWidgets);
    expect(find.text('Eva Muster'), findsOneWidget);
    expect(find.text('eva@test.de'), findsOneWidget);
    await tester.tap(find.text('Eva Muster'));
    await _settle(tester);
    expect(find.text('Elternteil entfernen'), findsOneWidget);
  });

  group('Eltern without a switch', () {
    final eva = const ParentModel(id: 1, appId: 'a', email: 'eva@test.de', firstName: 'Eva', lastName: 'Muster');
    final mia = TestFactories.createPerson(id: 90, firstName: 'Mia', lastName: 'Klein', tenantId: 7).copyWith(
      pending: true,
      additionalFields: {
        kParentRegistrationKey: {'appId': 'p9', 'firstName': 'Sara', 'lastName': 'Klein', 'email': 'sara@test.de'},
      },
    );
    // Waits as well, but registered herself: not a child of Eltern.
    final self = TestFactories.createPerson(id: 91, firstName: 'Lea', lastName: 'Selbst', tenantId: 7).copyWith(pending: true);

    Widget page(List<ParentModel> parents, {List<Person> pending = const [], Stream<List<Person>>? pendingStream}) {
      final router = GoRouter(
        initialLocation: RedesignRoutes.parents,
        routes: [
          GoRoute(path: RedesignRoutes.parents, builder: (_, _) => const RdParentsPage()),
          GoRoute(path: '/:rest(.*)', builder: (_, s) => Scaffold(body: Text('page ${s.uri}'))),
        ],
      );
      addTearDown(router.dispose);
      return ProviderScope(
        overrides: [
          parentsProvider.overrideWith((ref) async => parents),
          realtimePendingPlayersProvider.overrideWith((ref) => pendingStream ?? Stream.value(pending)),
          tenantUsersProvider.overrideWith((ref) async => const <TenantUser>[]),
        ],
        child: MaterialApp.router(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
          routerConfig: router,
        ),
      );
    }

    testWidgets('no "Eltern-Zugang" switch; empty: the link as main action, e-mail as second, no "+"', (tester) async {
      _phone(tester);
      await tester.pumpWidget(page(const []));
      await _settle(tester);
      expect(find.text('Eltern-Zugang'), findsNothing);
      expect(find.byType(Switch), findsNothing);
      expect(find.text('Eltern sehen die Anwesenheit ihrer Kinder und melden sie ab.'), findsOneWidget);
      expect(find.text('Noch keine Eltern angemeldet'), findsOneWidget);
      expect(
        find.text('Eltern melden sich über den Link an und wählen „Mein Kind“. Danach schaltest du sie frei.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('rd-parents-share')), findsOneWidget);
      expect(find.text('Anmeldelink teilen'), findsOneWidget);
      expect(find.byKey(const Key('rd-parents-invite')), findsOneWidget);
      expect(find.text('Per E-Mail einladen'), findsOneWidget);
      expect(find.byKey(const Key('rd-manage-list-add')), findsNothing);
      expect(find.byKey(const Key('rd-manage-list-more')), findsNothing);

      await tester.tap(find.byKey(const Key('rd-parents-invite')));
      await _settle(tester);
      expect(find.text('Elternteil hinzufügen'), findsOneWidget);
    });

    testWidgets('with Eltern: waiting children on top, then "Eltern"; a waiting child opens its review', (tester) async {
      _phone(tester);
      await tester.pumpWidget(page([eva], pending: [mia, self]));
      await _settle(tester);
      expect(find.text('Noch keine Eltern angemeldet'), findsNothing);
      expect(find.text('Wartet auf Freigabe · 1'), findsOneWidget);
      expect(find.text('Mia Klein'), findsOneWidget);
      expect(find.text('von Sara Klein'), findsOneWidget);
      expect(find.text('Lea Selbst'), findsNothing);
      expect(find.text('Eltern · 1'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Mia Klein')).dy,
        lessThan(tester.getTopLeft(find.text('Eva Muster')).dy),
      );
      // Inviting moved from "•••" to "+".
      expect(find.byKey(const Key('rd-manage-list-more')), findsNothing);

      await tester.tap(find.text('Mia Klein'));
      await _settle(tester);
      expect(find.text('page ${RedesignRoutes.approvalReview(90)}'), findsOneWidget);
    });

    testWidgets('only waiting children (no Eltern yet): no empty card, the child waits', (tester) async {
      _phone(tester);
      await tester.pumpWidget(page(const [], pending: [mia]));
      await _settle(tester);
      expect(find.text('Noch keine Eltern angemeldet'), findsNothing);
      expect(find.text('Mia Klein'), findsOneWidget);
      expect(find.byKey(const Key('rd-manage-list-add')), findsOneWidget);
    });

    testWidgets('"+" offers the sign-up link and the invitation by e-mail', (tester) async {
      _phone(tester);
      await tester.pumpWidget(page([eva]));
      await _settle(tester);
      expect(find.byTooltip('Eltern hinzufügen'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rd-manage-list-add')));
      await _settle(tester);
      expect(find.text('Anmeldelink teilen'), findsOneWidget);
      expect(find.text('Per E-Mail einladen'), findsOneWidget);

      await tester.tap(find.text('Per E-Mail einladen'));
      await _settle(tester);
      expect(find.text('Elternteil hinzufügen'), findsOneWidget);
    });

    testWidgets('no Eltern yet: no empty card until the waiting children are loaded', (tester) async {
      _phone(tester);
      final controller = StreamController<List<Person>>();
      addTearDown(controller.close);
      await tester.pumpWidget(page(const [], pendingStream: controller.stream));
      await _settle(tester);
      expect(find.text('Noch keine Eltern angemeldet'), findsNothing);
      expect(find.byKey(const Key('rd-manage-list-add')), findsNothing);
      controller.add([mia]);
      await _settle(tester);
      expect(find.text('Noch keine Eltern angemeldet'), findsNothing);
      expect(find.text('Mia Klein'), findsOneWidget);
    });

    testWidgets('a waiting child without parent name shows the e-mail', (tester) async {
      _phone(tester);
      final noName = mia.copyWith(additionalFields: {
        kParentRegistrationKey: {'appId': 'p9', 'email': 'sara@test.de'},
      });
      await tester.pumpWidget(page([eva], pending: [noName]));
      await _settle(tester);
      expect(find.text('von sara@test.de'), findsOneWidget);
    });

    test('waiting children: only pending persons with a parent marker', () {
      expect(rdWaitingChildren(AsyncData([mia, self])), [mia]);
      expect(rdWaitingChildren(AsyncData([mia.copyWith(pending: false)])), isEmpty);
      expect(rdWaitingChildren(const AsyncLoading()), isEmpty);
    });
  });

  testWidgets('Beobachter: empty state with invite', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(const RdViewersPage(), [viewersProvider.overrideWith((ref) async => const <Viewer>[])]),
    );
    await _settle(tester);
    expect(find.text('Beobachter'), findsWidgets);
    expect(find.text('Noch keine Beobachter eingeladen.'), findsOneWidget);
    // Only the "+" adds (no second button in the empty card).
    expect(find.byKey(const Key('rd-manage-list-add')), findsOneWidget);
  });

  testWidgets('Archiv: group, leave date and the restore button', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(const RdArchivePage(), [
        leftPlayersProvider.overrideWith(
          (ref) async => const [
            Person(id: 7, firstName: 'Max', lastName: 'Alt', groupName: 'Violine', left: '2024-05-01'),
          ],
        ),
      ]),
    );
    await _settle(tester);
    expect(find.text('Max Alt'), findsOneWidget);
    expect(find.textContaining('Violine · Ausgetreten: '), findsOneWidget);
    expect(find.byKey(const ValueKey('rd-archive-restore-7')), findsOneWidget);
    // Nothing to add to the archive.
    expect(find.byKey(const Key('rd-manage-list-add')), findsNothing);
  });

  testWidgets('Freigaben: waiting persons; back to the Verwaltung once the list is empty', (tester) async {
    _phone(tester);
    final controller = StreamController<List<Person>>();
    addTearDown(controller.close);
    final router = GoRouter(
      initialLocation: RedesignRoutes.manage,
      routes: [
        GoRoute(
          path: RedesignRoutes.manage,
          builder: (_, _) => const Scaffold(body: Text('Verwaltung-Start')),
          routes: [GoRoute(path: 'freigaben', builder: (_, _) => const RdPendingPage())],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [realtimePendingPlayersProvider.overrideWith((ref) => controller.stream)],
        child: MaterialApp.router(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
          routerConfig: router,
        ),
      ),
    );
    router.push(RedesignRoutes.approvals);
    await _settle(tester);
    controller.add(const [Person(id: 3, firstName: 'Neu', lastName: 'Ling', email: 'neu@test.de')]);
    await _settle(tester);
    expect(find.text('Freigaben'), findsOneWidget);
    expect(find.text('Neu Ling'), findsOneWidget);
    expect(find.text('neu@test.de'), findsOneWidget);

    controller.add(const []);
    await _settle(tester);
    expect(find.text('Verwaltung-Start'), findsOneWidget);
    expect(find.byType(RdPendingPage), findsNothing);
  });

  test('rdLoadedValue: no value of the old group while reloading after a switch', () {
    const data = AsyncData<List<int>>([1]);
    expect(rdLoadedValue(data), [1]);
    // Pull-to-refresh / invalidate of the same list: the list stays.
    expect(rdLoadedValue(const AsyncLoading<List<int>>().copyWithPrevious(data)), [1]);
    // Rebuild after a dependency change (group/account switch): hidden.
    expect(rdLoadedValue(const AsyncLoading<List<int>>().copyWithPrevious(data, isRefresh: false)), isNull);
    // An error may carry the old value: hidden as well.
    expect(rdLoadedValue(AsyncError<List<int>>('x', StackTrace.empty).copyWithPrevious(data)), isNull);
    expect(rdLoadedValue(const AsyncLoading<List<int>>()), isNull);
  });

  testWidgets('Eltern: after a group switch no list and no "+" until the new group is loaded', (tester) async {
    _phone(tester);
    final tenant = StateProvider<int>((_) => 1);
    final second = Completer<List<ParentModel>>();
    await tester.pumpWidget(
      _app(const RdParentsPage(), [
        parentsProvider.overrideWith((ref) async {
          if (ref.watch(tenant) == 1) {
            return const [ParentModel(id: 1, appId: 'a', email: 'eva@test.de', firstName: 'Eva', lastName: 'Alt')];
          }
          return second.future;
        }),
      ]),
    );
    await _settle(tester);
    expect(find.text('Eva Alt'), findsOneWidget);
    expect(find.byKey(const Key('rd-manage-list-add')), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(find.byType(RdParentsPage)));
    container.read(tenant.notifier).state = 2;
    await _settle(tester);
    expect(find.text('Eva Alt'), findsNothing);
    expect(find.byKey(const Key('rd-manage-list-add')), findsNothing);

    second.complete(const [ParentModel(id: 2, appId: 'b', email: 'neu@test.de', firstName: 'Nina', lastName: 'Neu')]);
    await _settle(tester);
    expect(find.text('Nina Neu'), findsOneWidget);
    expect(find.byKey(const Key('rd-manage-list-add')), findsOneWidget);
  });

  testWidgets('Freigaben: leaving does not close a sheet of the root navigator', (tester) async {
    _phone(tester);
    final controller = StreamController<List<Person>>();
    addTearDown(controller.close);
    final rootKey = GlobalKey<NavigatorState>();
    final router = GoRouter(
      navigatorKey: rootKey,
      initialLocation: RedesignRoutes.manage,
      routes: [
        ShellRoute(
          builder: (_, _, child) => child,
          routes: [
            GoRoute(
              path: RedesignRoutes.manage,
              builder: (_, _) => const Scaffold(body: Text('Verwaltung-Start')),
              routes: [GoRoute(path: 'freigaben', builder: (_, _) => const RdPendingPage())],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [realtimePendingPlayersProvider.overrideWith((ref) => controller.stream)],
        child: MaterialApp.router(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
          routerConfig: router,
        ),
      ),
    );
    router.push(RedesignRoutes.approvals);
    await _settle(tester);
    controller.add(const [Person(id: 3, firstName: 'Neu', lastName: 'Ling')]);
    await _settle(tester);
    expect(find.text('Neu Ling'), findsOneWidget);

    // E.g. the group switcher, above the shell.
    showModalBottomSheet<void>(
      context: rootKey.currentContext!,
      builder: (_) => const SizedBox(height: 200, child: Text('Gruppenwechsler')),
    );
    await _settle(tester);
    controller.add(const []);
    await _settle(tester);
    expect(find.text('Gruppenwechsler'), findsOneWidget);
    expect(find.byType(RdPendingPage), findsNothing);
  });
}
