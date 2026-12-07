import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/features/attendance/presentation/widgets/event/absence_sheet.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:attendix/shared/widgets/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../factories/test_factories.dart';

class _TestTenantNotifier extends CurrentTenantNotifier {
  _TestTenantNotifier(super.ref) {
    state = TestFactories.createTenant(id: 7, shortName: 'SO').copyWith(
      absenceReasons: const [
        'Krankheitsbedingt',
        'Urlaubsbedingt',
        'Arbeitsbedingt',
        'Familienbedingt',
      ],
    );
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _runCapturingFlutterErrors(Future<void> Function() body) async {
  final errors = <FlutterErrorDetails>[];
  final previousOnError = FlutterError.onError;
  FlutterError.onError = errors.add;
  Object? bodyError;
  StackTrace? bodyStack;
  try {
    await body();
  } catch (error, stack) {
    bodyError = error;
    bodyStack = stack;
  } finally {
    FlutterError.onError = previousOnError;
  }
  if (errors.isNotEmpty) {
    final details = errors.map((e) => e.toString()).join('\n---\n');
    final cause = bodyError == null ? '' : '\n\nTest also threw:\n$bodyError\n$bodyStack';
    fail('Captured ${errors.length} FlutterError(s):\n$details$cause');
  }
  if (bodyError != null) Error.throwWithStackTrace(bodyError, bodyStack!);
}

Future<void> _openInputSheet(
  WidgetTester tester, {
  required Size size,
  FakeViewPadding padding = FakeViewPadding.zero,
  FakeViewPadding viewInsets = FakeViewPadding.zero,
  double textScale = 1.0,
  List<({String? date, String title})> affected = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  tester.view.viewInsets = viewInsets;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentTenantProvider.overrideWith(_TestTenantNotifier.new),
        rdOtherAbsenceTermineProvider.overrideWith((ref, key) async => affected),
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
        builder: (context, child) {
          if (textScale == 1.0) return child!;
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          );
        },
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showRdAbsenceInputSheet(
                  context,
                  personId: 1,
                  title: 'Abwesenheit für Eric',
                  hint: context.l10n.personLongAbsenceHint,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
  await tester.tap(find.text('open'));
  await _settle(tester);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('de_DE');
    await initializeDateFormatting('de');
  });

  group('AbsenceSheet layout stability', () {
    for (final entry in <(String, Size, FakeViewPadding, List<({String? date, String title})>)>[
      (
        'iPhone 390x844 with 0 affected Termine',
        const Size(390, 844),
        const FakeViewPadding(top: 59, bottom: 34),
        const [],
      ),
      (
        'Tall iPhone 430x932 with 2 affected Termine',
        const Size(430, 932),
        const FakeViewPadding(top: 59, bottom: 34),
        const [
          (date: '2026-12-10', title: 'Probe'),
          (date: '2026-12-12', title: 'Konzert'),
        ],
      ),
    ]) {
      testWidgets('no vertical shift during date selection & reset (${entry.$1})', (tester) async {
        await _runCapturingFlutterErrors(() async {
          await _openInputSheet(
            tester,
            size: entry.$2,
            padding: entry.$3,
            affected: entry.$4,
          );

          final titleFinder = find.text('Abwesenheit für Eric');
          final nextMonthFinder = find.byTooltip('Nächster Monat');
          final periodRowFinder = find.ancestor(
            of: find.text('Zeitraum'),
            matching: find.byType(RdGroupedList),
          );

          final initialTitleTop = tester.getTopLeft(titleFinder).dy;
          final initialNextMonthTop = tester.getTopLeft(nextMonthFinder).dy;
          final initialPeriodRect = tester.getRect(periodRowFinder);

          void expectUnshifted(String phase) {
            expect(tester.getTopLeft(titleFinder).dy, initialTitleTop, reason: '$phase: title shifted');
            expect(tester.getTopLeft(nextMonthFinder).dy, initialNextMonthTop, reason: '$phase: calendar shifted');
            final periodRect = tester.getRect(periodRowFinder);
            expect(periodRect.top, initialPeriodRect.top, reason: '$phase: Zeitraum row top shifted');
            expect(periodRect.height, initialPeriodRect.height, reason: '$phase: Zeitraum row height changed');
          }

          // 1. Tap start day -> "Zeitraum" must stay single-line & unshifted.
          await tester.tap(find.text('10'));
          await _settle(tester);
          expectUnshifted('after start day tap');

          // 2. Tap end day -> affected card appears, layout above must not shift.
          await tester.tap(find.text('12'));
          await _settle(tester);
          expectUnshifted('after end day tap');

          // 3. Tap 3rd day -> restarts range (until == null), must not shift.
          await tester.tap(find.text('15'));
          await _settle(tester);
          expectUnshifted('after third day tap');

          // 4. Tap reset button -> clears range & removes button, height stays constant.
          await tester.tap(find.byTooltip('Zeitraum zurücksetzen'));
          await _settle(tester);
          expectUnshifted('after reset');
        });
      });
    }

    testWidgets('no vertical shift across 12 consecutive months', (tester) async {
      await _runCapturingFlutterErrors(() async {
        await _openInputSheet(
          tester,
          size: const Size(390, 844),
          padding: const FakeViewPadding(top: 59, bottom: 34),
        );

        final titleFinder = find.text('Abwesenheit für Eric');
        final periodRowFinder = find.ancestor(
          of: find.text('Zeitraum'),
          matching: find.byType(RdGroupedList),
        );
        final nextMonthFinder = find.byTooltip('Nächster Monat');

        final initialTitleTop = tester.getTopLeft(titleFinder).dy;
        final initialPeriodTop = tester.getTopLeft(periodRowFinder).dy;

        for (var i = 1; i <= 12; i++) {
          await tester.tap(nextMonthFinder);
          await _settle(tester);
          expect(tester.getTopLeft(titleFinder).dy, initialTitleTop, reason: 'month +$i: title shifted');
          expect(tester.getTopLeft(periodRowFinder).dy, initialPeriodTop, reason: 'month +$i: Zeitraum shifted');
        }
      });
    });

    for (final scenario in <(String, Size, double, FakeViewPadding)>[
      ('narrowPhone 1.0x', const Size(320, 640), 1.0, FakeViewPadding.zero),
      ('narrowPhone 1.6x', const Size(320, 640), 1.6, FakeViewPadding.zero),
      ('desktop 1280x800', const Size(1280, 800), 1.0, FakeViewPadding.zero),
      ('keyboard inset 300', const Size(390, 844), 1.0, const FakeViewPadding(bottom: 300)),
    ]) {
      testWidgets('renders without overflow (${scenario.$1})', (tester) async {
        await _runCapturingFlutterErrors(() async {
          await _openInputSheet(
            tester,
            size: scenario.$2,
            textScale: scenario.$3,
            viewInsets: scenario.$4,
          );

          await tester.tap(find.text('10'));
          await _settle(tester);
          await tester.tap(find.text('12'));
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: scenario.$1);
        });
      });
    }
  });
}
