import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/theme/app_theme.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/features/team_organization/presentation/widgets/task_form_sheet.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final beta in [false, true]) {
    testWidgets('Neue Aufgabe öffnet ohne Person (beta=$beta)', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [playersProvider.overrideWith((ref) async => [])],
          child: MaterialApp(
            theme: beta ? buildRdTheme(RdFarbwelt.values.first, Brightness.light) : AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('de'),
            home: Builder(
              builder:
                  (c) => Scaffold(body: TextButton(onPressed: () => showTaskFormSheet(c), child: const Text('go'))),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      expect(find.text('Neue Aufgabe'), findsOneWidget);
    });
  }

  testWidgets('Verantwortlich: mehrere Personen auswählbar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playersProvider.overrideWith((ref) async => const [
                Person(id: 1, firstName: 'Anna', lastName: 'Muster'),
                Person(id: 2, firstName: 'Ben', lastName: 'Beispiel'),
                Person(id: 3, firstName: 'Clara', lastName: 'Chor'),
              ]),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('de'),
          home: Builder(
            builder: (c) => Scaffold(body: TextButton(onPressed: () => showTaskFormSheet(c), child: const Text('go'))),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Niemand'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('rd-task-assignees')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anna Muster'));
    await tester.pump();
    await tester.tap(find.text('Clara Chor'));
    await tester.pump();
    expect(find.text('2 Personen ausgewählt'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rd-task-assignees-done')));
    await tester.pumpAndSettle();

    expect(find.text('Anna Muster, Clara Chor'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Tapping again removes a person.
    await tester.tap(find.byKey(const ValueKey('rd-task-assignees')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anna Muster'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('rd-task-assignees-done')));
    await tester.pumpAndSettle();
    expect(find.text('Clara Chor'), findsOneWidget);
    expect(find.text('Anna Muster, Clara Chor'), findsNothing);
  });
}
