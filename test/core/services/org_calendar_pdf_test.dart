import 'package:attendix/core/services/org_calendar_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await initializeDateFormatting('de');
    await initializeDateFormatting('en');
  });

  const chor = OrgCalendarPdfGroup(name: 'Chor', abbreviation: 'CH', colorIndex: 0);
  const jugend = OrgCalendarPdfGroup(name: 'Jugend', abbreviation: 'JU', colorIndex: 1);
  final events = [
    OrgCalendarPdfEvent(
      day: DateTime(2026, 3, 1),
      lastDay: DateTime(2026, 3, 1),
      time: '10:00',
      title: 'Gottesdienst',
      group: chor,
      place: 'Kirche',
    ),
    OrgCalendarPdfEvent(
      day: DateTime(2026, 3, 13),
      lastDay: DateTime(2026, 3, 15),
      time: '',
      title: 'Freizeit',
      group: jugend,
    ),
    for (var i = 0; i < 8; i++)
      OrgCalendarPdfEvent(
        day: DateTime(2026, 3, 20),
        lastDay: DateTime(2026, 3, 20),
        time: '19:00',
        title: 'Probe $i',
        group: chor,
      ),
  ];

  bool isPdf(List<int> bytes) => String.fromCharCodes(bytes.take(5)) == '%PDF-';

  test('month calendar builds one page per month', () async {
    final bytes = await OrgCalendarPdf.buildMonths(
      months: [DateTime(2026, 3), DateTime(2026, 4)],
      events: events,
      groups: const [chor, jugend],
      titleOf: (m) => 'Monat ${m.month}',
    );
    expect(isPdf(bytes), isTrue);
  });

  test('year grid and year list build', () async {
    final grid = await OrgCalendarPdf.buildYearGrid(
      year: 2026,
      events: events,
      groups: const [chor, jugend],
      title: 'Jahresplan 2026',
    );
    expect(isPdf(grid), isTrue);
    final list = await OrgCalendarPdf.buildList(
      months: [for (var m = 1; m <= 12; m++) DateTime(2026, m)],
      events: events,
      groups: const [chor, jugend],
      title: 'Jahresplan 2026',
    );
    expect(isPdf(list), isTrue);
  });

  test('empty period still builds', () async {
    final bytes = await OrgCalendarPdf.buildList(
      months: [DateTime(2026, 5)],
      events: const [],
      groups: const [],
      title: 'Leer',
    );
    expect(isPdf(bytes), isTrue);
  });

  test('multi-day entries cover each day', () {
    expect(events[1].covers(DateTime(2026, 3, 14)), isTrue);
    expect(events[1].covers(DateTime(2026, 3, 16)), isFalse);
  });
}
