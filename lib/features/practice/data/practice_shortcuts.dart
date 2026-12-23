import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quick_actions/quick_actions.dart';

import '../../../core/router/app_routes.dart';
import '../../../l10n/l10n.dart';
import 'practice_visibility.dart';

/// Quick access to the practice tools from outside the app: app icon
/// shortcuts (long press), home screen widgets, Control Center / Quick
/// Settings. All of them open `attendix://tools/<tool>`, the app icon
/// shortcuts use their type instead.

/// Shortcut types and link paths, shared with the native widgets.
const practiceShortcutMetronome = 'metronom';
const practiceShortcutTuner = 'stimmgeraet';

/// In-app location for a practice tool link (`attendix://tools/metronom`,
/// `attendix://tools/stimmgeraet`), or null when the link is not one.
String? practiceToolLocation(Uri uri) {
  if (uri.scheme != 'attendix' || uri.host != 'tools') return null;
  final tool = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first;
  return practiceToolRoute(tool);
}

/// Route of a shortcut type, or null.
String? practiceToolRoute(String? type) => switch (type) {
      practiceShortcutMetronome => RedesignRoutes.metronome,
      practiceShortcutTuner => RedesignRoutes.tuner,
      _ => null,
    };

/// Platform access, replaceable in tests.
abstract class PracticeShortcutPlatform {
  Future<void> initialize(void Function(String type) onTap);
  Future<void> setItems(List<ShortcutItem> items);
}

class _QuickActionsPlatform implements PracticeShortcutPlatform {
  final QuickActions _quickActions = const QuickActions();

  @override
  Future<void> initialize(void Function(String type) onTap) => _quickActions.initialize(onTap);

  @override
  Future<void> setItems(List<ShortcutItem> items) =>
      items.isEmpty ? _quickActions.clearShortcutItems() : _quickActions.setShortcutItems(items);
}

final practiceShortcutPlatformProvider = Provider<PracticeShortcutPlatform>((_) => _QuickActionsPlatform());

/// App icon shortcuts exist only on iOS and Android.
bool get practiceShortcutsSupported =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

/// The app icon shortcuts for the current visibility of "Üben".
List<ShortcutItem> practiceShortcutItems(AppLocalizations l10n, {required bool visible}) => !visible
    ? const []
    : [
        ShortcutItem(type: practiceShortcutTuner, localizedTitle: l10n.practiceTuner, icon: 'shortcut_tuner'),
        ShortcutItem(
          type: practiceShortcutMetronome,
          localizedTitle: l10n.practiceMetronome,
          icon: 'shortcut_metronome',
        ),
      ];

/// Registers the app icon shortcuts and keeps them in step with "Üben":
/// people who don't play an instrument (and did not switch it on) don't get
/// them. Call once after the first frame.
void initPracticeShortcuts(WidgetRef ref, GoRouter router) {
  if (!practiceShortcutsSupported) return;
  final platform = ref.read(practiceShortcutPlatformProvider);
  try {
    unawaited(platform.initialize((type) {
      final route = practiceToolRoute(type);
      if (route != null) router.go(route);
    }).catchError((Object e) => debugPrint('[QuickActions] init failed: $e')));
  } catch (e) {
    debugPrint('[QuickActions] not available: $e');
    return;
  }
  void apply(bool visible) {
    unawaited(platform
        .setItems(practiceShortcutItems(l10nWithoutContext, visible: visible))
        .catchError((Object e) => debugPrint('[QuickActions] update failed: $e')));
  }

  apply(ref.read(practiceToolsVisibleProvider));
  ref.listenManual<bool>(practiceToolsVisibleProvider, (prev, next) {
    if (prev != next) apply(next);
  });
}
