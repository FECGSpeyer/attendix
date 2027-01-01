import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/providers/attendance_providers.dart';
import '../../../core/providers/song_providers.dart';
import '../../../core/providers/tenant_providers.dart';
import '../../../core/services/audio_player/audio_player_service.dart';
import '../../../core/utils/attendance_songs.dart';
import '../../../data/models/attendance/attendance.dart';
import '../../../data/models/song/song.dart';
import '../../../data/models/tenant/tenant.dart';
import '../../../l10n/l10n.dart';
import '../../self_service/data/providers/upcoming_songs_provider.dart';
import 'carplay_library.dart';

/// CARPLAY_AUDIO: channel between Dart and the native CarPlay scene
/// (CarPlaySceneDelegate in ios/Runner/AppDelegate.swift).
///
/// Native → Dart: `connect` / `library` (returns [CarPlayLibrary.toChannel]),
/// `play` ({section, index} → bool), `selectGroup` ({tenantId} → bool),
/// `disconnect`. Dart → native: `changed` (group, Werke or account changed,
/// the native side asks for the library again).
///
/// CarPlay can start the app without its phone screen, so the bridge works
/// on the [ProviderContainer] from main() and never on widgets.
const carPlayChannel = MethodChannel('de.attendix/carplay');

/// Whether this platform has CarPlay (the iPhone app, not web/Android/Mac).
bool get carPlaySupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

class CarPlayBridge {
  CarPlayBridge(this._container, {MethodChannel channel = carPlayChannel}) : _channel = channel;

  final ProviderContainer _container;
  final MethodChannel _channel;

  /// The library CarPlay shows right now: `play` plays from it, so the
  /// index always means the entry the driver tapped.
  CarPlayLibrary? _shown;
  final List<ProviderSubscription<Object?>> _subscriptions = [];
  Timer? _changedDebounce;

  /// Registers the channel handler (iOS only). Call once in main().
  void install() {
    if (!carPlaySupported) return;
    _channel.setMethodCallHandler(handle);
  }

  @visibleForTesting
  bool get isListening => _subscriptions.isNotEmpty;

  @visibleForTesting
  Future<Object?> handle(MethodCall call) async {
    switch (call.method) {
      case 'connect':
        _startListening();
        return (await _load()).toChannel();
      case 'library':
        return (await _load()).toChannel();
      case 'disconnect':
        _stopListening();
        return null;
      case 'play':
        final args = call.arguments as Map?;
        return _play(args?['section'] as String? ?? '', (args?['index'] as num?)?.toInt() ?? -1);
      case 'selectGroup':
        final args = call.arguments as Map?;
        return _selectGroup((args?['tenantId'] as num?)?.toInt());
      default:
        throw MissingPluginException('CarPlay: ${call.method}');
    }
  }

  Future<CarPlayLibrary> _load() async {
    final library = await loadCarPlayLibrary(_container);
    _shown = library;
    return library;
  }

  Future<bool> _play(String section, int index) async {
    final tracks = (_shown ?? await _load()).tracksOf(section);
    if (index < 0 || index >= tracks.length) return false;
    final queue = [
      for (final t in tracks)
        AudioQueueItem(fileName: t.fileName, title: t.title, resolveUrl: () async => t.url),
    ];
    try {
      await _container.read(audioPlayerServiceProvider.notifier).playQueue(queue, index);
      return true;
    } catch (e) {
      debugPrint('CarPlay play failed: $e');
      return false;
    }
  }

  Future<bool> _selectGroup(int? tenantId) async {
    if (tenantId == null) return false;
    try {
      final tenants = await _container.read(userTenantsProvider.future);
      final tenant = tenants.where((t) => t.id == tenantId).firstOrNull;
      if (tenant == null) return false;
      // Like the group switch on the phone: CarPlay and the app show the
      // same group.
      await _container.read(currentTenantProvider.notifier).setTenant(tenant);
      _notifyChanged();
      return true;
    } catch (e) {
      debugPrint('CarPlay group switch failed: $e');
      return false;
    }
  }

  void _startListening() {
    if (_subscriptions.isNotEmpty) return;
    void changed(Object? previous, Object? next) => _notifyChanged();
    _subscriptions
      ..add(_container.listen<String?>(currentAuthUserIdProvider, changed))
      ..add(_container.listen<int?>(currentTenantIdProvider, changed))
      ..add(_container.listen<AsyncValue<List<Song>>>(songsProvider, (previous, next) {
        // Only a finished load is news (not the loading state in between).
        if (next.hasValue && !next.isLoading) _notifyChanged();
      }));
  }

  void _stopListening() {
    for (final s in _subscriptions) {
      s.close();
    }
    _subscriptions.clear();
    _changedDebounce?.cancel();
  }

  void _notifyChanged() {
    _changedDebounce?.cancel();
    _changedDebounce = Timer(const Duration(milliseconds: 400), () {
      unawaited(_channel.invokeMethod<void>('changed').catchError((Object _) {}));
    });
  }
}

CarPlayTexts carPlayTexts(AppLocalizations l10n) => CarPlayTexts(
      next: l10n.carplayNext,
      works: l10n.carplayWorks,
      groups: l10n.carplayGroups,
      noNext: l10n.carplayNoNext,
      noWorks: l10n.carplayNoWorks,
      chooseGroup: l10n.carplayChooseGroup,
      signIn: l10n.carplaySignIn,
      currentGroup: l10n.carplayCurrentGroup,
    );

/// Builds what CarPlay shows from the current account and group.
/// Network failures leave the affected part empty instead of failing.
Future<CarPlayLibrary> loadCarPlayLibrary(ProviderContainer container) async {
  final texts = carPlayTexts(l10nWithoutContext);
  if (container.read(currentAuthUserIdProvider) == null) {
    return CarPlayLibrary(signedIn: false, texts: texts);
  }
  final tenant = container.read(currentTenantProvider);
  final tenantsFuture = _orEmpty(container.read(userTenantsProvider.future));
  if (tenant?.id == null) {
    return CarPlayLibrary(signedIn: true, texts: texts, groups: _groups(await tenantsFuture, null));
  }
  final worksFuture = _orEmpty(container.read(songsProvider.future));
  final nextFuture = _nextEvent(container).catchError((Object _) => null);
  final songs = await worksFuture;
  return CarPlayLibrary(
    signedIn: true,
    texts: texts,
    groupName: carPlayGroupName(tenant!),
    next: await nextFuture,
    works: carPlayWorks(songs),
    groups: _groups(await tenantsFuture, tenant.id),
  );
}

List<CarPlayGroup> _groups(List<Tenant> tenants, int? currentId) => [
      for (final t in tenants)
        if (t.id != null) CarPlayGroup(id: t.id!, name: carPlayGroupName(t), current: t.id == currentId),
    ];

Future<List<T>> _orEmpty<T>(Future<List<T>> future) =>
    future.timeout(const Duration(seconds: 20)).catchError((Object e) {
      debugPrint('CarPlay load failed: $e');
      return <T>[];
    });

/// The next Termin with recordings: from the person's own Termine ("Aktuelle
/// Werke" of "Meine Termine"); for leaders without an own entry from the
/// group's upcoming Termine.
Future<CarPlayNextEvent?> _nextEvent(ProviderContainer container) async {
  final own = await _orEmpty(container.read(upcomingSongsProvider.future));
  for (final group in own) {
    final tracks = [
      for (final his in group.songs)
        if (his.song != null) ...carPlayWorks([his.song!]),
    ];
    if (tracks.isNotEmpty) {
      return CarPlayNextEvent(title: group.typeInfo ?? '', date: group.date, tracks: tracks);
    }
  }
  if (own.isNotEmpty) return null;

  final upcoming = (await _orEmpty(container.read(upcomingAttendancesProvider.future)))
      .where((a) => a.id != null)
      .take(5)
      .toList();
  if (upcoming.isEmpty) return null;
  final repo = container.read(songRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return null;
  final history = await repo.getHistoryForAttendances([for (final a in upcoming) a.id!]);
  final songs = await _orEmpty(container.read(songsProvider.future));
  final byAttendance = songsByAttendance(history, songs);
  for (final att in upcoming) {
    final tracks = carPlayTracksOf(byAttendance[att.id] ?? const []);
    if (tracks.isNotEmpty) {
      return CarPlayNextEvent(title: att.displayTitle, date: att.date, tracks: tracks);
    }
  }
  return null;
}
