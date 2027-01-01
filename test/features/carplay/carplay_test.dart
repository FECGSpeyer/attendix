import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/providers/attendance_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/services/audio_player/audio_player_service.dart';
import 'package:attendix/core/services/audio_player/audio_player_state.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/data/models/tenant/tenant.dart';
import 'package:attendix/features/carplay/data/carplay_bridge.dart';
import 'package:attendix/features/carplay/data/carplay_library.dart';
import 'package:attendix/features/self_service/data/providers/upcoming_songs_provider.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../factories/test_factories.dart';
import '../../mocks/supabase_mocks.dart';

const _rec = SongFile(fileName: 'sopran.mp3', fileType: 'audio/mpeg', url: 'https://x/sopran.mp3', instrumentId: 1);
const _pdf = SongFile(fileName: 'noten.pdf', fileType: 'application/pdf', url: 'https://x/noten.pdf', instrumentId: 1);
const _otherAudio = SongFile(fileName: 'geige.mp3', fileType: 'audio/mpeg', url: 'https://x/geige.mp3', instrumentId: 7);

const _withRec = Song(id: 1, name: 'Halleluja', number: 12, prefix: 'G', files: [_pdf, _rec], composer: 'Händel');
const _noRec = Song(id: 2, name: 'Ohne', number: 3, files: [_pdf, _otherAudio]);
const _second = Song(id: 3, name: 'Amen', files: [_rec]);

final _home = TestFactories.createTenant(id: 7, shortName: 'SO', longName: 'Stadtorchester');
final _other = TestFactories.createTenant(id: 8, shortName: 'JC', longName: '');

/// Starts in [start]; switching only sets the state (no SharedPreferences,
/// no Supabase). The fake Ref keeps the restore in the constructor offline.
class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(Tenant? start, this._prefs) : super(_FakeRef()) {
    state = start;
  }

  final _Prefs _prefs;

  @override
  Future<void> setTenantLocal(Tenant? tenant) async => state = tenant;

  @override
  Future<void> setTenant(Tenant? tenant) async {
    await setTenantLocal(tenant);
    if (tenant?.id != null) _prefs.updateCurrentTenantId(tenant!.id!);
  }
}

class _FakeRef extends Fake implements Ref<Object?> {
  @override
  T read<T>(ProviderListenable<T> provider) {
    if (identical(provider, supabaseAuthProvider)) return MockGoTrueClient() as T;
    throw UnimplementedError('$provider');
  }
}

class _Prefs {
  final saved = <int>[];
  void updateCurrentTenantId(int tenantId) => saved.add(tenantId);
}

class _Player extends AudioPlayerService {
  List<AudioQueueItem>? queue;
  int? start;

  @override
  AudioPlayerState build() => const AudioPlayerState();

  @override
  Future<void> playQueue(List<AudioQueueItem> items, [int startIndex = 0]) async {
    queue = items;
    start = startIndex;
  }
}

ProviderContainer _container({
  String? userId = 'u1',
  Tenant? tenant,
  List<Song> songs = const [_withRec, _noRec, _second],
  List<UpcomingSongGroup> upcoming = const [],
  _Player? player,
}) {
  final c = ProviderContainer(overrides: [
    currentAuthUserIdProvider.overrideWithValue(userId),
    currentTenantProvider.overrideWith((ref) => _TenantNotifier(tenant, _Prefs())),
    userTenantsProvider.overrideWith((ref) async => [_home, _other]),
    songsProvider.overrideWith((ref) async => songs),
    upcomingSongsProvider.overrideWith((ref) async => upcoming),
    upcomingAttendancesProvider.overrideWith((ref) async => []),
    if (player != null) audioPlayerServiceProvider.overrideWith(() => player),
  ]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('de_DE'));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('CarPlay library', () {
    test('only Werke with an audio recording, titled with number and name', () {
      final works = carPlayWorks(const [_withRec, _noRec, _second]);
      expect(works.map((t) => t.title), ['G12 Halleluja', 'Amen']);
      expect(works.first.url, 'https://x/sopran.mp3');
      expect(works.first.subtitle, 'Händel');
      expect(works.last.subtitle, isNull);
    });

    test('signed out: one tab asking to sign in', () async {
      final lib = await loadCarPlayLibrary(_container(userId: null));
      final tabs = lib.toChannel()['tabs']! as List;
      expect(tabs, hasLength(1));
      expect((tabs.single as Map)['empty'], 'Melde dich in der Attendix-App an');
    });

    test('next Termin, Werke of the group and the group switch', () async {
      final lib = await loadCarPlayLibrary(_container(
        tenant: _home,
        upcoming: [
          UpcomingSongGroup(date: '2027-01-03T19:00:00', typeInfo: 'Probe', songs: const [SongHistory(songId: 2, song: _noRec)]),
          UpcomingSongGroup(
            date: '2027-01-05T19:00:00',
            typeInfo: 'Konzert',
            songs: const [SongHistory(songId: 3, song: _second), SongHistory(songId: 1, song: _withRec)],
          ),
        ],
      ));
      // The first Termin has no recording: the next one with recordings.
      expect(lib.next!.title, 'Konzert');
      expect(lib.next!.tracks.map((t) => t.title), ['Amen', 'G12 Halleluja']);
      final tabs = (lib.toChannel()['tabs']! as List).cast<Map>();
      expect(tabs.map((t) => t['id']), ['next', 'works', 'groups']);
      expect(tabs[1]['header'], 'Stadtorchester');
      expect((tabs[1]['items'] as List).first, {
        'title': 'G12 Halleluja',
        'subtitle': 'Händel',
        'action': 'play',
        'args': {'section': 'works', 'index': 0},
      });
      final groups = (tabs[2]['items'] as List).cast<Map>();
      expect(groups.map((g) => g['title']), ['Stadtorchester', 'JC']);
      expect(groups.first['subtitle'], 'Aktuelle Gruppe');
      expect(groups.last['args'], {'tenantId': 8});
    });

    test('no group chosen yet: texts ask to choose one', () async {
      final lib = await loadCarPlayLibrary(_container());
      final tabs = (lib.toChannel()['tabs']! as List).cast<Map>();
      expect(tabs.first['empty'], 'Wähle eine Gruppe');
      expect(tabs.last['id'], 'groups');
    });

    test('a single group has no groups tab', () {
      const lib = CarPlayLibrary(
        signedIn: true,
        texts: CarPlayTexts(
          next: 'N', works: 'W', groups: 'G', noNext: '', noWorks: '', chooseGroup: '', signIn: '', currentGroup: ''),
        groupName: 'Chor',
        groups: [CarPlayGroup(id: 1, name: 'Chor', current: true)],
      );
      expect((lib.toChannel()['tabs']! as List).map((t) => (t as Map)['id']), ['next', 'works']);
    });
  });

  group('CarPlay bridge', () {
    test('play starts the tapped list as a queue at the tapped Werk', () async {
      final player = _Player();
      final bridge = CarPlayBridge(_container(tenant: _home, player: player));
      await bridge.handle(const MethodCall('library'));
      final ok = await bridge.handle(const MethodCall('play', {'section': 'works', 'index': 1}));
      expect(ok, isTrue);
      expect(player.start, 1);
      expect(player.queue!.map((q) => q.title), ['G12 Halleluja', 'Amen']);
      expect(await player.queue![1].resolveUrl(), 'https://x/sopran.mp3');
      expect(await bridge.handle(const MethodCall('play', {'section': 'works', 'index': 5})), isFalse);
    });

    test('selectGroup switches the group of the app', () async {
      final c = _container(tenant: _home);
      final bridge = CarPlayBridge(c, channel: const MethodChannel('test/carplay'));
      expect(await bridge.handle(const MethodCall('selectGroup', {'tenantId': 8})), isTrue);
      expect(c.read(currentTenantIdProvider), 8);
      expect(await bridge.handle(const MethodCall('selectGroup', {'tenantId': 99})), isFalse);
    });

    test('listens for changes only while CarPlay is connected', () async {
      final bridge = CarPlayBridge(_container(tenant: _home), channel: const MethodChannel('test/carplay'));
      expect(bridge.isListening, isFalse);
      await bridge.handle(const MethodCall('connect'));
      expect(bridge.isListening, isTrue);
      await bridge.handle(const MethodCall('disconnect'));
      expect(bridge.isListening, isFalse);
    });
  });
}
