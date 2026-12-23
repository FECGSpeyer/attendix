import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stored on the device: "Noten & Dateien" on the Werk page is folded up.
const rdWorkFilesCollapsedPrefsKey = 'rdWorkFilesCollapsed';

/// "Noten & Dateien" on the Werk page is folded up (tap on the heading).
/// One choice for all Werke and groups, kept on the device: who folds the
/// long list away once finds it folded on the next Werk too. Open by default.
final rdWorkFilesCollapsedProvider = StateNotifierProvider<RdWorkFilesCollapsedNotifier, bool>(
  (ref) => RdWorkFilesCollapsedNotifier(),
);

class RdWorkFilesCollapsedNotifier extends StateNotifier<bool> {
  RdWorkFilesCollapsedNotifier({bool loadPersisted = true}) : super(false) {
    if (loadPersisted) _load();
  }

  /// A tap before the stored value arrived wins over it.
  bool _touched = false;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getBool(rdWorkFilesCollapsedPrefsKey);
      if (stored != null && mounted && !_touched) state = stored;
    } catch (_) {
      // Open as before.
    }
  }

  void set(bool collapsed) {
    _touched = true;
    if (state == collapsed) return;
    state = collapsed;
    _save(collapsed);
  }

  void toggle() => set(!state);

  Future<void> _save(bool collapsed) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(rdWorkFilesCollapsedPrefsKey, collapsed);
    } catch (_) {
      // Only this session then.
    }
  }
}
