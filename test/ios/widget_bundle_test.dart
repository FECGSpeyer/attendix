import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The iOS widget extension is not compiled in CI (only in Xcode Cloud after a
/// release), so guard the Swift pitfalls that already broke a TestFlight build.
void main() {
  group('iOS widget bundle', () {
    final bundle =
        File('ios/AttendixLiveActivity/AttendixLiveActivityBundle.swift').readAsStringSync();
    final body = bundle.substring(
      bundle.indexOf('var body: some Widget {'),
      bundle.indexOf('\n}', bundle.indexOf('var body: some Widget {')),
    );

    test('WidgetBundleBuilder body uses no else (builder has no buildEither)', () {
      expect(RegExp(r'\belse\b').hasMatch(body), isFalse);
      expect(body, isNot(contains('switch')));
    });

    test('registers the Ablaufplan activity exactly once per iOS version', () {
      expect(body, contains('PlanLiveActivityWithSmall()'));
      expect(body, contains('if #unavailable(iOS 18.0) {'));
      expect(body, contains('PlanLiveActivity()'));
    });

    test('every if in the body is an availability check (no runtime if)', () {
      final code = body.split('\n').where((l) => !l.trim().startsWith('//')).join('\n');
      for (final m in RegExp(r'\bif\s+(\S+)').allMatches(code)) {
        expect(m.group(1), anyOf(startsWith('#available'), startsWith('#unavailable')));
      }
    });
  });
}
