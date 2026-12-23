import 'dart:io';

import 'package:attendix/core/router/app_routes.dart';
import 'package:attendix/features/practice/data/practice_shortcuts.dart';
import 'package:attendix/l10n/generated/app_localizations_de.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('attendix://tools links', () {
    test('open the practice tools', () {
      expect(practiceToolLocation(Uri.parse('attendix://tools/metronom')), RedesignRoutes.metronome);
      expect(practiceToolLocation(Uri.parse('attendix://tools/stimmgeraet')), RedesignRoutes.tuner);
    });

    test('ignore other links', () {
      expect(practiceToolLocation(Uri.parse('attendix://tools/unknown')), isNull);
      expect(practiceToolLocation(Uri.parse('attendix://tools')), isNull);
      expect(practiceToolLocation(Uri.parse('attendix://live-plan?attendance=1')), isNull);
      expect(practiceToolLocation(Uri.parse('https://attendix.de/tools/metronom')), isNull);
    });
  });

  test('app icon shortcuts only while "Üben" is shown', () {
    final l10n = AppLocalizationsDe();
    expect(practiceShortcutItems(l10n, visible: false), isEmpty);
    final items = practiceShortcutItems(l10n, visible: true);
    expect(items.map((i) => i.localizedTitle), ['Stimmgerät', 'Metronom']);
    expect(items.map((i) => practiceToolRoute(i.type)), [RedesignRoutes.tuner, RedesignRoutes.metronome]);
  });

  group('native entries use the same links and icons', () {
    test('iOS widgets and controls', () {
      final swift = File('ios/AttendixLiveActivity/PracticeWidgets.swift').readAsStringSync();
      expect(swift, contains('attendix://tools/'));
      expect(swift, contains('case tuner = "$practiceShortcutTuner"'));
      expect(swift, contains('case metronome = "$practiceShortcutMetronome"'));
      expect(File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
          contains('PracticeWidgets.swift in Sources'));
      for (final icon in ['shortcut_tuner', 'shortcut_metronome']) {
        expect(File('ios/Runner/Assets.xcassets/$icon.imageset/$icon.svg').existsSync(), isTrue, reason: icon);
      }
    });

    test('Android widget, tiles and link filter', () {
      final kotlin = File('android/app/src/main/kotlin/de/attendix/attendix/practice/PracticeLinks.kt').readAsStringSync();
      expect(kotlin, contains('METRONOME = "$practiceShortcutMetronome"'));
      expect(kotlin, contains('TUNER = "$practiceShortcutTuner"'));
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:scheme="attendix" android:host="tools"'));
      expect(manifest, contains('.practice.PracticeWidgetProvider'));
      expect(manifest, contains('.practice.TunerTileService'));
      expect(manifest, contains('.practice.MetronomeTileService'));
      for (final icon in ['shortcut_tuner', 'shortcut_metronome']) {
        expect(File('android/app/src/main/res/drawable/$icon.xml').existsSync(), isTrue, reason: icon);
      }
    });
  });
}
