import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_providers.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/role_permission_providers.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/attendance/attendance.dart';
import 'package:attendix/data/models/person/person.dart';
import 'package:attendix/features/today/data/providers/today_providers.dart';
import 'package:attendix/features/today/presentation/widgets/remind_open_sheet.dart';
import 'package:attendix/l10n/generated/app_localizations_de.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../factories/test_factories.dart';
import '../../mocks/repository_mocks.dart';

/// REDESIGN: review fixes of the UX package 2 (D2 duty detection, partial
/// send failures, shared text).
void main() {
  final l10n = AppLocalizationsDe();

  setUpAll(() async {
    await initializeDateFormatting('de_DE');
    await initializeDateFormatting('de');
  });

  group('D2: duty Termin is detected from the current list', () {
    final tim = TestFactories.createPerson(id: 1, firstName: 'Tim');
    final eva = TestFactories.createPerson(id: 2, firstName: 'Eva');
    const rows = [
      PersonAttendance(personId: 1, status: AttendanceStatus.neutral, dutyState: 'requested'),
      PersonAttendance(personId: 2, status: AttendanceStatus.neutral),
    ];

    Future<List<int?>> openFor(
      List<Attendance> list, {
      AttendanceGroupScope scope = const AttendanceGroupScope.all(),
      List<Person>? people,
    }) async {
      final repo = MockAttendanceRepository();
      when(() => repo.hasTenantId).thenReturn(true);
      when(() => repo.getPersonAttendancesForAttendances(any())).thenAnswer((_) async => rows);
      final container = ProviderContainer(overrides: [
        attendanceRepositoryWithTenantProvider.overrideWithValue(repo),
        realtimePlayersProvider.overrideWith((ref) => Stream.value(people ?? [tim, eva])),
        attendanceGroupScopeProvider.overrideWith((ref) async => scope),
        attendanceTypesProvider.overrideWith((ref) async => [
              TestFactories.createAttendanceType(id: 'd', name: 'Dienst').copyWith(dutyMode: true),
              TestFactories.createAttendanceType(id: 'p', name: 'Probe'),
            ]),
        realtimeAttendanceListProvider.overrideWith((ref) async => list),
      ]);
      addTearDown(container.dispose);
      final sub = container.listen(rdOpenPersonsProvider(5), (_, __) {});
      addTearDown(sub.close);
      final open = await container.read(rdOpenPersonsProvider(5).future);
      return open.map((p) => p.id).toList();
    }

    test('duty type: stand-ins are left out', () async {
      expect(await openFor([TestFactories.createAttendance(id: 5, date: '2026-11-02', typeId: 'd')]), [1]);
    });

    test('normal type and Termine without a type: everybody open', () async {
      expect(await openFor([TestFactories.createAttendance(id: 5, date: '2026-11-02', typeId: 'p')]), [2, 1]);
      expect(await openFor([TestFactories.createAttendance(id: 5, date: '2026-11-02')]), [2, 1]);
    });

    test('Helfer limited to the own group: only that group is open (and reminded)', () async {
      final list = [TestFactories.createAttendance(id: 5, date: '2026-11-02', typeId: 'p')];
      final people = [tim.copyWith(instrument: 7), eva.copyWith(instrument: 8)];
      expect(await openFor(list, scope: const AttendanceGroupScope.group(7), people: people), [1]);
      expect(await openFor(list, scope: const AttendanceGroupScope.denied(), people: people), isEmpty);
    });

    test('unknown Termin or type counts as duty', () async {
      expect(await openFor(const []), [1]);
      expect(await openFor([TestFactories.createAttendance(id: 5, date: '2026-11-02', typeId: 'x')]), [1]);
    });
  });

  group('D2: shared text', () {
    const defaultBody = 'für „Probe“ am Mo 2.11. fehlt noch deine Antwort.';

    test('standard text while the message is unchanged', () {
      expect(
        rdRemindShareText(l10n, body: '$defaultBody ', defaultBody: defaultBody, title: 'Probe', when: 'Mo 2.11.'),
        l10n.redesignRemindShareText('Probe', 'Mo 2.11.'),
      );
    });

    test('the edited message after "Hallo zusammen,"', () {
      expect(
        rdRemindShareText(l10n, body: 'Bitte bis Freitag antworten.', defaultBody: defaultBody, title: 'Probe', when: ''),
        'Hallo zusammen,\nBitte bis Freitag antworten.',
      );
    });
  });

  /// Opens the sheet for [title] on a phone [width] wide; the pushes sent
  /// land in the returned list as (title, message).
  Future<List<(String, String)>> openRemind(
    WidgetTester tester,
    String title, {
    double width = 390,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final tim = TestFactories.createPerson(id: 1, firstName: 'Tim', lastName: 'Maurer', appId: 'a1');
    final repo = MockAttendanceRepository();
    final pushes = <(String, String)>[];
    when(() => repo.sendAdHocReminder(
          attendanceId: any(named: 'attendanceId'),
          title: any(named: 'title'),
          message: any(named: 'message'),
          playerAppId: any(named: 'playerAppId'),
        )).thenAnswer((inv) async {
      pushes.add((inv.namedArguments[#title] as String, inv.namedArguments[#message] as String));
    });

    await tester.pumpWidget(ProviderScope(
      overrides: [
        attendanceRepositoryWithTenantProvider.overrideWithValue(repo),
        rdOpenPersonsProvider.overrideWith((ref, id) async => <Person>[tim]),
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.values.first, Brightness.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showRdRemindOpenSheet(context, attendanceId: 5, title: title, when: 'So 13.12., 10:00'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return pushes;
  }

  Future<void> sendPush(WidgetTester tester) async {
    await tester.tap(find.text('Push an 1 Person senden'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  String bodyText(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField)).controller!.text;

  testWidgets('D2: a line break in the Termin title is left out of header, text and push', (tester) async {
    final pushes = await openRemind(tester, ' Vortrag in\nSchwegenheim\n');

    expect(find.text('Vortrag in Schwegenheim\u00A0· So\u00A013.12., 10:00'), findsOneWidget);
    final body = bodyText(tester);
    expect(body, l10n.redesignRemindBody('Vortrag in Schwegenheim', 'So 13.12., 10:00'));
    expect(body, startsWith('für „Vortrag in Schwegenheim“ am So 13.12., 10:00'));

    await sendPush(tester);
    expect(pushes, hasLength(1));
    expect(pushes.single.$1, l10n.attendanceReminderTitle('Vortrag in Schwegenheim · So 13.12., 10:00'));
    expect(pushes.single.$2, isNot(contains('Schwegenheim\n')));
    expect(tester.takeException(), isNull);
  });

  group('D2: a long title keeps "· So 13.12." with the title', () {
    const long = 'Vortrag mit Chor und Orchester in der Stadthalle am Rhein';
    final head = find.text('$long\u00A0· So\u00A013.12., 10:00');

    testWidgets('320 px, text size 1.6x: only protected spaces around the dot', (tester) async {
      await openRemind(tester, long, width: 320, textScale: 1.6);
      expect(head, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // Test text is drawn in the block font (one square per letter), so the
    // breaks are measured at 1x: at 1.6x not even "am · So 13.12.," fits a line.
    testWidgets('320 px: the line breaks after "· ", never before the dot or inside the date', (tester) async {
      await openRemind(tester, long, width: 320);
      final paragraph = tester.renderObject<RenderParagraph>(head);
      final text = paragraph.text.toPlainText();
      double lineOf(int offset) => paragraph.getOffsetForCaret(TextPosition(offset: offset), Rect.zero).dy;

      expect(lineOf(text.length - 1), greaterThan(lineOf(0)), reason: 'the long title wraps at all');
      final dot = text.indexOf('\u00A0·');
      expect(lineOf(dot + 1), lineOf(dot - 1), reason: 'no break before the dot');
      final day = text.indexOf('So\u00A0');
      expect(lineOf(day + 3), lineOf(day), reason: 'no break inside "So 13.12."');
      expect(tester.takeException(), isNull);
    });
  });

  group('Ticket 4: 320 px with text size 1.6x cuts nothing off', () {
    const long = 'Vortrag mit Chor und Orchester in der Stadthalle am Rhein';

    RenderParagraph paragraphOf(WidgetTester tester, String text) =>
        tester.renderObject<RenderParagraph>(find.text(text));

    testWidgets('head title wraps instead of "1 noch …" and stays on screen', (tester) async {
      await openRemind(tester, long, width: 320, textScale: 1.6);
      final title = paragraphOf(tester, l10n.redesignRemindTitle(1));
      expect(title.didExceedMaxLines, isFalse);
      final titleRect = tester.getRect(find.text(l10n.redesignRemindTitle(1)));
      final cancelRect = tester.getRect(find.text(l10n.redesignCommonCancel));
      // Ends on the 16 px grid of the cards and buttons below.
      expect(titleRect.right, lessThanOrEqualTo(320 - 16));
      expect(titleRect.left, greaterThan(cancelRect.right));
      // Only the button's own padding between "Abbrechen" and the title.
      final cancelButton = tester.getRect(find.byKey(const Key('rd-remind-cancel')));
      expect(cancelButton.right - cancelRect.right, lessThanOrEqualTo(8));
      expect(tester.takeException(), isNull);
    });

    testWidgets('"Push an 1 Person senden" wraps and the button grows with it', (tester) async {
      await openRemind(tester, long, width: 320, textScale: 1.6);
      final label = find.text(l10n.redesignRemindPush(1));
      expect(paragraphOf(tester, l10n.redesignRemindPush(1)).didExceedMaxLines, isFalse);
      final button = find.ancestor(of: label, matching: find.byType(FilledButton));
      final labelRect = tester.getRect(label);
      final buttonRect = tester.getRect(button);
      expect(labelRect.top, greaterThanOrEqualTo(buttonRect.top));
      expect(labelRect.bottom, lessThanOrEqualTo(buttonRect.bottom));
      // Icon, 8 px and the text block are centered together.
      final iconRect = tester.getRect(find.descendant(of: button, matching: find.byType(Icon)));
      expect(labelRect.left - iconRect.right, 8);
      expect(iconRect.left - buttonRect.left, closeTo(buttonRect.right - labelRect.right, 0.5));
      // The text block is only as wide as its longest line, not the whole
      // room beside the icon (padding 16 on both sides).
      final room = buttonRect.width - 2 * 16 - iconRect.width - 8;
      expect(labelRect.width, lessThan(room - 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('short field label, the "Hallo Vorname," hint as help text', (tester) async {
      await openRemind(tester, long, width: 320, textScale: 1.6);
      expect(find.text(l10n.redesignRemindMessageLabel), findsOneWidget);
      expect(paragraphOf(tester, l10n.redesignRemindMessageLabel).didExceedMaxLines, isFalse);
      expect(find.text(l10n.redesignRemindMessageHelper), findsOneWidget);
      expect(paragraphOf(tester, l10n.redesignRemindMessageHelper).didExceedMaxLines, isFalse);
    });
  });

  testWidgets('Ticket 4: 1x: "Abbrechen" on the 16 px grid', (tester) async {
    await openRemind(tester, 'Probe');
    expect(tester.getRect(find.text(l10n.redesignCommonCancel)).left, 16);
  });

  // Test text is drawn in the block font (one square per letter, wider than
  // the app font), so centering is checked on a sheet with room for it.
  testWidgets('Ticket 4: 1x: a title that fits stays centered on the sheet', (tester) async {
    await openRemind(tester, 'Probe', width: 600);
    expect(tester.getRect(find.text(l10n.redesignRemindTitle(1))).center.dx, closeTo(300, 0.5));
    expect(tester.renderObject<RenderParagraph>(find.text(l10n.redesignRemindTitle(1))).didExceedMaxLines, isFalse);
  });

  testWidgets('D2: an empty title leaves the title part out of header, text and push', (tester) async {
    final pushes = await openRemind(tester, ' \n ');

    expect(find.text('So\u00A013.12., 10:00'), findsOneWidget);
    final body = bodyText(tester);
    expect(body, l10n.redesignRemindBodyNoTitle('So 13.12., 10:00'));
    expect(body, isNot(contains('„“')));

    await sendPush(tester);
    expect(pushes.single.$1, l10n.attendanceReminderTitle('So 13.12., 10:00'));
    expect(pushes.single.$1, isNot(contains('·')));
    expect(tester.takeException(), isNull);
  });

  test('D2: shared text without a title has no empty quotes', () {
    final defaultBody = l10n.redesignRemindBodyNoTitle('So 13.12.');
    final text = rdRemindShareText(l10n, body: defaultBody, defaultBody: defaultBody, title: '', when: 'So 13.12.');
    expect(text, l10n.redesignRemindShareTextNoTitle('So 13.12.'));
    expect(text, isNot(contains('„“')));
  });

  test('D2: rdRemindEventTitle trims and joins lines of the Termin title', () {
    expect(rdRemindEventTitle('Vortrag in Schwegenheim\n'), 'Vortrag in Schwegenheim');
    expect(rdRemindEventTitle('  Vortrag\r\n in   Schwegenheim \n'), 'Vortrag in Schwegenheim');
    expect(rdRemindEventTitle('Probe'), 'Probe');
    expect(rdRemindEventTitle(' \n '), '');
  });

  testWidgets('D2: after a partial failure only the others are offered again', (tester) async {
    tester.view.physicalSize = const Size(393, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final tim = TestFactories.createPerson(id: 1, firstName: 'Tim', lastName: 'Maurer', appId: 'a1');
    final eva = TestFactories.createPerson(id: 2, firstName: 'Eva', lastName: 'Kurz', appId: 'a2');
    final repo = MockAttendanceRepository();
    final sentTo = <String?>[];
    when(() => repo.sendAdHocReminder(
          attendanceId: any(named: 'attendanceId'),
          title: any(named: 'title'),
          message: any(named: 'message'),
          playerAppId: any(named: 'playerAppId'),
        )).thenAnswer((inv) async {
      final appId = inv.namedArguments[#playerAppId] as String?;
      sentTo.add(appId);
      if (appId == 'a2' && sentTo.where((id) => id == 'a2').length == 1) throw Exception('push down');
    });

    await tester.pumpWidget(ProviderScope(
      overrides: [
        attendanceRepositoryWithTenantProvider.overrideWithValue(repo),
        rdOpenPersonsProvider.overrideWith((ref, id) async => <Person>[eva, tim]),
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildRdTheme(RdFarbwelt.values.first, Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showRdRemindOpenSheet(context, attendanceId: 5, title: 'Probe', when: 'Mo 2.11.'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(find.text('Push an 2 Personen senden'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(sentTo, ['a2', 'a1']);
    expect(find.text('1 gesendet, 1 fehlgeschlagen'), findsOneWidget);
    expect(find.text('erinnert'), findsOneWidget, reason: 'Tim was reached');
    expect(find.text('Push an 1 Person senden'), findsOneWidget);

    await tester.tap(find.text('Push an 1 Person senden'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(sentTo, ['a2', 'a1', 'a2'], reason: 'Tim is not reminded twice');
    expect(tester.takeException(), isNull);
  });
}
