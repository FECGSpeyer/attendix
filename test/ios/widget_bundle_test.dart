import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the Swift pitfalls of the iOS widget bundle that already broke a
/// TestFlight build: WidgetBundleBuilder takes no runtime if, no #unavailable
/// and no else, so there is one bundle per system without any condition.
void main() {
  group('iOS widget bundle', () {
    final source =
        File('ios/AttendixLiveActivity/AttendixLiveActivityBundle.swift').readAsStringSync();

    List<String> widgetsOf(String bundle) {
      final start = source.indexOf('struct $bundle: WidgetBundle {');
      expect(start, greaterThan(0), reason: bundle);
      final body = source.substring(start, source.indexOf('\n}', start));
      final lines = body.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty && !l.startsWith('//'));
      final widgets = lines.skip(2).where((l) => l != '}').toList();
      // Only widgets: no condition of any kind.
      for (final line in widgets) {
        expect(line, matches(RegExp(r'^\w+\(\)$')), reason: bundle);
      }
      return widgets;
    }

    test('one entry point picks the bundle by system', () {
      expect('@main'.allMatches(source).length, 1);
      expect(source, contains('AttendixWidgetBundle.main()'));
      expect(source, contains('AttendixWidgetBundleBeforeIOS18.main()'));
    });

    test('each bundle has one Ablaufplan activity and the same widgets', () {
      final current = widgetsOf('AttendixWidgetBundle');
      final older = widgetsOf('AttendixWidgetBundleBeforeIOS18');
      expect(current, contains('PlanLiveActivityWithSmall()'));
      expect(current, isNot(contains('PlanLiveActivity()')));
      expect(older, contains('PlanLiveActivity()'));
      expect(older, isNot(contains('PlanLiveActivityWithSmall()')));
      bool shared(String w) => !w.startsWith('PlanLive') && !w.endsWith('Control()');
      expect(older.where(shared), current.where(shared));
    });
  });
}
