import 'package:attendix/core/utils/event_list_utils.dart';
import 'package:attendix/core/utils/date_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DateHelper.localDayStartUtcIso', () {
    final expected = DateTime(2026, 11, 10).toUtc().toIso8601String();

    test('calendar day → local midnight as UTC ISO', () {
      expect(DateHelper.localDayStartUtcIso('2026-11-10'), expected);
    });

    test('UTC string of local midnight stays on the same local day', () {
      // Archive modal passes local midnight as UTC (e.g. 2026-11-09T23:00Z
      // in Germany) – must not fall back to the previous day.
      final leftDate = DateTime(2026, 11, 10).toUtc().toIso8601String();
      expect(DateHelper.localDayStartUtcIso(leftDate), expected);
    });

    test('later time of the day → start of that local day', () {
      final iso = DateTime(2026, 11, 10, 18, 30).toUtc().toIso8601String();
      expect(DateHelper.localDayStartUtcIso(iso), expected);
    });

    test('unparsable value → null', () {
      expect(DateHelper.localDayStartUtcIso('kein Datum'), isNull);
    });
  });

  group('DateHelper.hhmm', () {
    test('DB time → HH:mm', () {
      expect(DateHelper.hhmm('19:00:00'), '19:00');
      expect(DateHelper.hhmm('9:00'), '9:00');
    });

    test('old Termin types store a whole timestamp: the time of day is used', () {
      expect(DateHelper.hhmm('2025-11-25T18:30:00'), '18:30');
      expect(DateHelper.hhmm('2025-11-25 07:05:00'), '07:05');
      expect(EventListUtils.timeRange('2025-11-25T18:30:00', '2025-11-25T20:00:00'), '18:30–20:00');
    });

    test('timestamp with zone → local time', () {
      final utc = DateTime.utc(2025, 11, 25, 17, 30).toLocal();
      final expected = '${utc.hour.toString().padLeft(2, '0')}:${utc.minute.toString().padLeft(2, '0')}';
      expect(DateHelper.hhmm('2025-11-25T17:30:00Z'), expected);
    });
  });
}
