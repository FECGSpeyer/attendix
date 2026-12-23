import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/app_icon_service.dart';
import '../theme/app_palette.dart';

/// REDESIGN: settings of the app design (Farbwelt, brightness, app icon). Stored
/// only on this device (SharedPreferences), never in the database.

const redesignFarbweltStorageKey = 'redesign.farbwelt';
const redesignModeStorageKey = 'redesign.mode';
/// Old switch "App-Symbol in Farbwelt" (bool); only read to migrate.
const redesignAppIconStorageKey = 'redesign.appIcon';

/// Farbwelt of the home screen icon, chosen apart from the app's Farbwelt.
const redesignAppIconWorldStorageKey = 'redesign.appIconWorld';

/// Hell / Dunkel / Automatisch of the app design.
enum RdBrightnessMode {
  auto('auto'),
  light('light'),
  dark('dark');

  const RdBrightnessMode(this.key);
  final String key;

  static RdBrightnessMode fromKey(String? key) => RdBrightnessMode.values
      .firstWhere((m) => m.key == key, orElse: () => RdBrightnessMode.auto);
}

@immutable
class RedesignSettings {
  const RedesignSettings({
    this.world = RdFarbwelt.petrol,
    this.mode = RdBrightnessMode.auto,
    this.appIcon = RdFarbwelt.petrol,
  });

  final RdFarbwelt world;
  final RdBrightnessMode mode;

  /// Farbwelt of the home screen icon (iOS). Chosen on its own: changing
  /// [world] never switches the icon, because iOS shows a notice after
  /// every icon change. Petrol is the default icon.
  final RdFarbwelt appIcon;

  /// Alternate app icon for these settings; null uses the default icon.
  String? get appIconName => appIcon.appIconName;

  /// Bühne is always dark; otherwise the chosen mode.
  ThemeMode get themeMode {
    if (world.alwaysDark) return ThemeMode.dark;
    return switch (mode) {
      RdBrightnessMode.auto => ThemeMode.system,
      RdBrightnessMode.light => ThemeMode.light,
      RdBrightnessMode.dark => ThemeMode.dark,
    };
  }

  RedesignSettings copyWith({
    RdFarbwelt? world,
    RdBrightnessMode? mode,
    RdFarbwelt? appIcon,
  }) =>
      RedesignSettings(
        world: world ?? this.world,
        mode: mode ?? this.mode,
        appIcon: appIcon ?? this.appIcon,
      );

  @override
  bool operator ==(Object other) =>
      other is RedesignSettings &&
      other.world == world &&
      other.mode == mode &&
      other.appIcon == appIcon;

  @override
  int get hashCode => Object.hash(world, mode, appIcon);
}

/// Reads the stored settings. Called in main() before runApp so the first
/// frame already has the right shell and colours.
Future<RedesignSettings> loadInitialRedesignSettings() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final world = RdFarbwelt.fromKey(prefs.getString(redesignFarbweltStorageKey));
    final iconKey = prefs.getString(redesignAppIconWorldStorageKey);
    final RdFarbwelt appIcon;
    if (iconKey != null) {
      appIcon = RdFarbwelt.fromKey(iconKey);
    } else {
      // Before the icon was chosen on its own it followed the Farbwelt
      // (switch on by default): keep the icon the device shows now, so the
      // update triggers no iOS notice. Stored right away, so a later
      // Farbwelt change cannot move the icon on the next start.
      appIcon = (prefs.getBool(redesignAppIconStorageKey) ?? true) ? world : RdFarbwelt.petrol;
      try {
        await prefs.setString(redesignAppIconWorldStorageKey, appIcon.key);
      } catch (_) {
        // Not stored: migrated again on the next start, same result.
      }
    }
    return RedesignSettings(
      world: world,
      mode: RdBrightnessMode.fromKey(prefs.getString(redesignModeStorageKey)),
      appIcon: appIcon,
    );
  } catch (_) {
    // Storage can be unavailable (private mode): defaults apply.
    return const RedesignSettings();
  }
}

/// Settings loaded in main(); overridden in the root ProviderScope.
final initialRedesignSettingsProvider =
    Provider<RedesignSettings>((ref) => const RedesignSettings());

final redesignSettingsProvider =
    NotifierProvider<RedesignSettingsNotifier, RedesignSettings>(
  RedesignSettingsNotifier.new,
);

class RedesignSettingsNotifier extends Notifier<RedesignSettings> {
  @override
  RedesignSettings build() => ref.watch(initialRedesignSettingsProvider);

  /// Changes only the app; the home screen icon stays (see [setAppIcon]).
  Future<void> setWorld(RdFarbwelt world) async {
    state = state.copyWith(world: world);
    // The icon is stored with it, so the next start never takes the old
    // "icon follows the Farbwelt" default for it.
    // Read after the first write, so a quick setAppIcon in between wins.
    await _store((p) async =>
        await p.setString(redesignFarbweltStorageKey, world.key) &&
        await p.setString(redesignAppIconWorldStorageKey, state.appIcon.key));
  }

  /// Switches the home screen icon to the logo of [icon] (iOS shows its own
  /// short notice afterwards).
  Future<void> setAppIcon(RdFarbwelt icon) async {
    final before = state.appIconName;
    state = state.copyWith(appIcon: icon);
    if (state.appIconName != before) unawaited(AppIconService.setIcon(state.appIconName));
    await _store((p) => p.setString(redesignAppIconWorldStorageKey, icon.key));
  }

  Future<void> setMode(RdBrightnessMode mode) async {
    state = state.copyWith(mode: mode);
    await _store((p) => p.setString(redesignModeStorageKey, mode.key));
  }

  Future<void> _store(Future<bool> Function(SharedPreferences) write) async {
    try {
      await write(await SharedPreferences.getInstance());
    } catch (_) {
      // Not stored (private mode): the choice still applies until restart.
    }
  }
}
