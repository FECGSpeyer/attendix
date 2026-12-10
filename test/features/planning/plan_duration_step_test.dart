import 'package:flutter_test/flutter_test.dart';

import '../../helpers/source_reader.dart';

/// The +/- buttons next to a Ablaufplan item's duration change it by exactly
/// one minute; larger steps come from the preset chips (5, 10, 15, …).
void main() {
  const files = [
    'lib/features/planning/presentation/widgets/plan_field_form.dart',
    'lib/features/planning/presentation/pages/planning_page_widgets.dart',
  ];

  for (final path in files) {
    group('Plan duration stepper ($path)', () {
      final source = readDartLibrary(path);

      test('minus lowers by one minute', () {
        expect(source, contains('step(Icons.remove, l10n.redesignPlanLess1, m - 1)'));
      });

      test('plus raises by one minute', () {
        expect(source, contains('step(Icons.add, l10n.redesignPlanMore1, m + 1)'));
      });

      test('no more rounding to steps of five', () {
        expect(source, isNot(contains('m % 5')));
      });

      test('value stays clamped at zero', () {
        expect(source, contains('clamp(0, 999)'));
      });
    });
  }
}
