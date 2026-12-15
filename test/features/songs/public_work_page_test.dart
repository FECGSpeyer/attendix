import 'dart:async';
import 'dart:io';

import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/logic/words.dart';
import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/providers/branding_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/organisation_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/router/app_routes.dart';
import 'package:attendix/core/services/audio_player/audio_player_service.dart';
import 'package:attendix/core/services/audio_player/media_session.dart';
import 'package:attendix/core/services/song_file_service.dart';
import 'package:attendix/core/services/tracking/tracking_event.dart';
import 'package:attendix/core/services/tracking/tracking_service.dart';
import 'package:attendix/core/services/zip_service_io.dart' as saver;
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/instrument/instrument.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/data/repositories/public_song_repository.dart';
import 'package:attendix/features/songs/data/providers/shared_library.dart';
import 'package:attendix/features/songs/data/works_logic.dart';
import 'package:attendix/features/songs/presentation/pages/work_page.dart';
import 'package:attendix/features/songs/presentation/widgets/work/work_file_actions.dart' show rdDownloadsInFlight;
import 'package:attendix/l10n/l10n.dart';
import 'package:attendix/shared/widgets/audio_player/audio_player_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../factories/test_factories.dart';
import '../../helpers/source_reader.dart';

const _sharing = '0f8fad5b-d9cb-469f-a165-70867728950e';

/// Groups of the shared group (ids above Aufnahme/Liedtext).
final _groups = <Group>[
  TestFactories.createGroup(id: 11, tenantId: 7, name: 'Violine', index: 0),
  TestFactories.createGroup(id: 12, tenantId: 7, name: 'Flöte', index: 1),
  TestFactories.createGroup(id: 13, tenantId: 7, name: 'Trompete', index: 2),
];

const _work = Song(
  id: 5,
  difficulty: 3,
  name: 'Festliche Ouvertüre',
  number: 12,
  composer: 'D. Schostakowitsch',
  categoryIds: ['k'],
  withChoir: true,
  link: 'https://www.youtube.com/watch?v=abc',
  files: [
    SongFile(fileName: 'violine.pdf', fileType: 'application/pdf', url: 'https://x/violine.pdf', instrumentId: 11),
    SongFile(fileName: 'floete.pdf', fileType: 'application/pdf', url: 'https://x/floete.pdf', instrumentId: 12),
    SongFile(fileName: 'partitur.pdf', fileType: 'application/pdf', url: 'https://x/partitur.pdf', note: 'Partitur'),
    SongFile(fileName: 'probe.mp3', fileType: 'audio/mpeg', url: 'https://x/probe.mp3', instrumentId: 1),
  ],
);

SongDetailData _public(Song song) => SongDetailData(
      song: song,
      tenantType: 'orchestra',
      instruments: _groups,
      categories: const [SongCategory(id: 'k', name: 'Konzert', index: 0)],
      additionalFields: const [],
      history: const [],
      readOnly: true,
      publicTenant: TestFactories.createTenant(id: 7, shortName: 'SO', longName: 'Stadtorchester'),
      songSharingId: _sharing,
    );

/// Records every provider the page brings to life.
class _Reads extends ProviderObserver {
  final added = <ProviderBase<Object?>>[];

  @override
  void didAddProvider(ProviderBase<Object?> provider, Object? value, ProviderContainer container) =>
      added.add(provider);
}

Widget _app({
  String location = '/$_sharing/5',
  Song? song = _work,
  List<Override> overrides = const [],
  ProviderObserver? observer,
  Future<SongDetailData?> Function()? load,
}) {
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const Scaffold(body: Text('page login'))),
      GoRoute(
        path: '/:songSharingId',
        builder: (_, s) => Scaffold(body: Text('page list ${s.pathParameters['songSharingId']}')),
        routes: [
          GoRoute(
            path: ':songId',
            builder:
                (_, s) => RdPublicWorkPage(
                  sharingId: s.pathParameters['songSharingId']!,
                  songId: s.pathParameters['songId']!,
                ),
          ),
        ],
      ),
    ],
  );
  return ProviderScope(
    observers: [if (observer != null) observer],
    overrides: [
      initialRedesignSettingsProvider.overrideWithValue(const RedesignSettings(world: RdFarbwelt.petrol)),
      songDetailDataProvider((songId: 5, sharingId: _sharing)).overrideWith(
        (ref) => load?.call() ?? Future.value(song == null ? null : _public(song)),
      ),
      ...overrides,
    ],
    child: MaterialApp.router(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
      routerConfig: router,
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

class _ForeignTenant extends CurrentTenantNotifier {
  _ForeignTenant(super.ref) {
    state = TestFactories.createTenant(id: 99, shortName: 'FG', longName: 'Fremde Gruppe')
        .copyWith(songSharingId: '11111111-2222-3333-4444-555555555555');
  }
}

/// Tracking without a backend: records event and group.
class _Tracking extends TrackingService {
  _Tracking(super.ref, this.events);

  final List<(TrackingEvent, int?)> events;

  @override
  void track(TrackingEvent event, {Map<String, dynamic> properties = const {}, int? tenantId}) =>
      events.add((event, tenantId));
}

/// The shared choir behind a link (no database).
class _ChoirRepo extends Fake implements PublicSongRepository {
  @override
  Future<SharedSongTenant?> getTenantBySongSharingId(String sharingId) async => SharedSongTenant(
        tenant: TestFactories.createTenant(id: 8, shortName: 'KC', longName: 'Kammerchor', type: 'choir'),
        sharingId: sharingId,
      );

  @override
  Future<Song?> getSong(int songId, SharedSongTenant shared) async => _work;

  @override
  Future<List<Group>> getGroups(SharedSongTenant shared) async => [
        TestFactories.createGroup(id: 20, tenantId: 8, name: 'Leitung', index: 0).copyWith(maingroup: true),
        TestFactories.createGroup(id: 21, tenantId: 8, name: 'Sopran', index: 1),
      ];

  @override
  Future<List<SongCategory>> getSongCategories(SharedSongTenant shared) async => const [];
}

/// Only the download (by URL) is used by the public page.
class _PublicFiles implements SongFileService {
  final downloads = <String>[];

  @override
  int? get tenantId => null;

  @override
  Future<Uint8List?> downloadFileBytes(String url) async {
    downloads.add(url);
    return Uint8List.fromList([1, 2, 3]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A player that plays without a device.
class _FakePlayer implements AudioPlayer {
  final _playing = StreamController<bool>.broadcast();

  @override
  bool playing = false;
  @override
  Duration position = Duration.zero;
  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Stream<Duration?> get durationStream => const Stream.empty();
  @override
  Stream<ProcessingState> get processingStateStream => const Stream.empty();
  @override
  Future<Duration?> setUrl(String url, {Map<String, String>? headers, Duration? initialPosition, bool preload = true, dynamic tag}) async =>
      const Duration(minutes: 3);
  @override
  Future<void> setWebCrossOrigin(WebCrossOrigin? webCrossOrigin) async {}
  @override
  Future<void> play() async {
    playing = true;
    _playing.add(true);
  }

  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> stop() async => playing = false;
  @override
  Future<void> dispose() async => _playing.close();
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(invocation.memberName.toString());
}

/// The system player (lock screen): records the cover.
class _Session implements MediaSessionBridge {
  final covers = <String?>[];

  @override
  bool get isSupported => true;
  @override
  void setMetadata(String title, String artist, {String? coverUrl}) => covers.add(coverUrl);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Desktop app and desktop browser on Mac and Windows behave the same.
final _desktops = TargetPlatformVariant(const {TargetPlatform.macOS, TargetPlatform.windows});

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('RdPublicWorkPage', () {
    testWidgets('shows the shared Werk read-only, like a member sees it', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app());
      await _settle(tester);

      // The group of the link leads the line (visitors may not know it).
      expect(find.text('Stadtorchester · Nr. 12 · Konzert'), findsOneWidget);
      expect(find.text('Festliche Ouvertüre'), findsOneWidget);
      expect(find.text('D. Schostakowitsch'), findsOneWidget);
      // The recording on top, the other files below.
      expect(find.text('Noten & Dateien · 3'), findsOneWidget);
      expect(find.text('Partitur'), findsOneWidget);
      expect(find.text('Violine'), findsOneWidget);
      expect(find.text('Flöte'), findsOneWidget);
      expect(find.text('Über das Werk'), findsOneWidget);
      expect(find.text('Mit Chor'), findsOneWidget);
      expect(find.text('Link'), findsOneWidget);
      // Share link of the Werk.
      expect(find.byKey(const Key('rd-work-share-link')), findsOneWidget);
      // Nothing to change here.
      expect(find.text('Bearbeiten'), findsNothing);
      expect(find.text('Hinzufügen'), findsNothing);
      expect(find.text('DEINE STIMME'), findsNothing);
      // The page brings its own player bar (outside the app's tabs).
      expect(find.byType(AudioPlayerWidget), findsOneWidget);
      // Inside the group only: difficulty and extra fields.
      expect(find.text('Schwierigkeit'), findsNothing);
    }, variant: _desktops);

    testWidgets('Besetzung of a Werk without Noten comes from its instruments', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(song: _work.copyWith(files: const [], instrumentIds: const [11, 13])));
      await _settle(tester);

      final row = find.byKey(const Key('rd-work-instrumentation'));
      expect(row, findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('2 Instrumente · Violine, Trompete')), findsOneWidget);
    });

    testWidgets('a malformed link says "Link ungültig" without asking the database', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(location: '/kein-link/5'));
      await _settle(tester);

      final l10n = lookupAppLocalizations(const Locale('de'));
      expect(find.byKey(const Key('rd-public-work-invalid')), findsOneWidget);
      expect(find.text(l10n.songsInvalidShareLink), findsOneWidget);
      expect(find.text(l10n.redesignWorkPublicInvalidHint), findsOneWidget);
      expect(find.text('Festliche Ouvertüre'), findsNothing);
      // No Werkliste behind a wrong link: no "Werke", the app's start instead.
      expect(find.text('Werke'), findsNothing);
      await tester.tap(find.text('Zur Startseite'));
      await _settle(tester);
      expect(find.text('page login'), findsOneWidget);
    }, variant: _desktops);

    testWidgets('a switched-off link or a deleted Werk is no valid link either', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(song: null));
      await _settle(tester);

      expect(find.byKey(const Key('rd-public-work-invalid')), findsOneWidget);
    });

    testWidgets('a failed load offers "Erneut versuchen"', (tester) async {
      _phone(tester);
      var calls = 0;
      await tester.pumpWidget(_app(
        load: () async {
          calls++;
          throw Exception('offline');
        },
      ));
      await _settle(tester);

      expect(find.text('Erneut versuchen'), findsOneWidget);
      await tester.tap(find.text('Erneut versuchen'));
      await _settle(tester);
      expect(calls, 2);
    });

    testWidgets('a choir: files named by their voice, in voice order', (tester) async {
      _phone(tester);
      final voices = [
        TestFactories.createGroup(id: 21, tenantId: 7, name: 'Sopran', index: 0),
        TestFactories.createGroup(id: 22, tenantId: 7, name: 'Alt', index: 1),
      ];
      await tester.pumpWidget(_app(
        load: () async => SongDetailData(
          song: _work.copyWith(
            withChoir: false,
            files: const [
              SongFile(fileName: 'alt.pdf', fileType: 'application/pdf', url: 'https://x/alt.pdf', instrumentId: 22),
              SongFile(fileName: 'sopran.pdf', fileType: 'application/pdf', url: 'https://x/sopran.pdf', instrumentId: 21),
            ],
          ),
          tenantType: 'choir',
          instruments: const [],
          partGroups: voices,
          categories: const [],
          additionalFields: const [],
          history: const [],
          readOnly: true,
          publicTenant: TestFactories.createTenant(id: 7, shortName: 'KC', longName: 'Kammerchor', type: 'choir'),
          songSharingId: _sharing,
        ),
      ));
      await _settle(tester);

      expect(find.text('Unbekannt'), findsNothing);
      final sopran = tester.getTopLeft(find.text('Sopran')).dy;
      final alt = tester.getTopLeft(find.text('Alt')).dy;
      expect(sopran, lessThan(alt));
    }, variant: _desktops);

    testWidgets('only web links open from "Link"', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(song: _work.copyWith(link: 'javascript:alert(1)')));
      await _settle(tester);

      // No host: the link itself stands there.
      expect(find.text('javascript:alert(1)'), findsOneWidget);
      await tester.tap(find.text('javascript:alert(1)'));
      await _settle(tester);
      expect(find.text(lookupAppLocalizations(const Locale('de')).songsFlutterOpenFileFailed), findsOneWidget);
    }, variant: _desktops);

    testWidgets('sharing the link counts for the shared group', (tester) async {
      _phone(tester);
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => 'dev.fluttercommunity.plus/share/unavailable');
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
      final tracking = <(TrackingEvent, int?)>[];
      await tester.pumpWidget(_app(overrides: [trackingServiceProvider.overrideWith((ref) => _Tracking(ref, tracking))]));
      await _settle(tester);

      await tester.tap(find.byKey(const Key('rd-work-share-link')));
      await _settle(tester);
      expect(tracking, [(TrackingEvent.songShared, 7)]);
    });

    testWidgets('"Werke" leads back to the public Werkliste of the link', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app());
      await _settle(tester);

      await tester.tap(find.text('Werke'));
      await _settle(tester);
      expect(find.text('page list $_sharing'), findsOneWidget);
    }, variant: _desktops);
  });

  group('Multi-Tenant Security: public Werk page', () {
    testWidgets('a visitor signed in to another group sees only the shared group', (tester) async {
      _phone(tester);
      final reads = _Reads();
      await tester.pumpWidget(_app(
        observer: reads,
        overrides: [
          // Everything of the visitor's own group: must not show up.
          currentTenantProvider.overrideWith((ref) => _ForeignTenant(ref)),
          currentTenantIdProvider.overrideWithValue(99),
          effectiveRoleProvider.overrideWithValue(Role.admin),
          groupsProvider.overrideWith((ref) async => [
                TestFactories.createGroup(id: 11, tenantId: 99, name: 'Fremd-Violine', index: 0),
              ]),
          songsProvider.overrideWith((ref) async => [_work.copyWith(name: 'Fremdes Werk')]),
          currentSelfServicePlayerProvider.overrideWith(
            (ref) async => TestFactories.createPerson(id: 1, tenantId: 99, instrument: 11),
          ),
          rdLibraryEditableProvider.overrideWithValue(true),
          rdGroupKindProvider.overrideWithValue('choir'),
          songCollectionsProvider.overrideWith((ref) async => null),
          linkedTenantsProvider.overrideWith((ref) async => const []),
        ],
      ));
      await _settle(tester);

      expect(find.text('Festliche Ouvertüre'), findsOneWidget);
      expect(find.text('Violine'), findsOneWidget);
      expect(find.text('Fremd-Violine'), findsNothing);
      expect(find.text('DEINE STIMME'), findsNothing);
      expect(find.text('Bearbeiten'), findsNothing);
      expect(find.text('Hinzufügen'), findsNothing);

      // Not one provider of the signed-in group was read.
      final forbidden = <ProviderOrFamily>{
        currentTenantProvider,
        currentTenantIdProvider,
        effectiveRoleProvider,
        groupsProvider,
        songsProvider,
        currentSelfServicePlayerProvider,
        rdLibraryEditableProvider,
        rdGroupKindProvider,
        songCollectionsProvider,
        linkedTenantsProvider,
        userTenantsProvider,
        currentTenantUserProvider,
        currentOrganisationProvider,
        missingGroupsPlayerCountsProvider,
        songTenantSettingsProvider,
        currentRoleProvider,
        songCategoriesProvider,
        songByIdProvider,
        songHistoryProvider,
      };
      final hits = [
        for (final p in reads.added)
          if (forbidden.contains(p) || forbidden.contains(p.from)) p.name ?? p.runtimeType.toString(),
      ];
      expect(hits, isEmpty);
      // The observer sees the page's own data (so it would see the rest).
      expect(reads.added.where((p) => p.from == songDetailDataProvider), isNotEmpty);
    });

    testWidgets('playing, sharing and downloading read nothing of the signed-in group', (tester) async {
      _phone(tester);
      final downloadsDir = Directory.systemTemp.createTempSync('public_work');
      addTearDown(() => downloadsDir.deleteSync(recursive: true));
      final original = saver.downloadsDirectoryLookup;
      saver.downloadsDirectoryLookup = () async => downloadsDir;
      addTearDown(() => saver.downloadsDirectoryLookup = original);
      const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathChannel, (call) async => downloadsDir.path);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathChannel, null));
      const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        shareChannel,
        (call) async => 'net.whatsapp.WhatsApp.ShareExtension',
      );
      addTearDown(rdDownloadsInFlight.clear);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(shareChannel, null));

      final reads = _Reads();
      final files = _PublicFiles();
      final session = _Session();
      final tracking = <(TrackingEvent, int?)>[];
      await tester.pumpWidget(_app(
        song: _work.copyWith(files: [
          ..._work.files!,
          const SongFile(fileName: 'alt.mp3', fileType: 'audio/mpeg', url: 'https://x/alt.mp3', note: 'Alt'),
        ]),
        observer: reads,
        overrides: [
          currentTenantProvider.overrideWith((ref) => _ForeignTenant(ref)),
          currentTenantIdProvider.overrideWithValue(99),
          effectiveRoleProvider.overrideWithValue(Role.admin),
          // The visitor's group has its own logo and song settings.
          brandingSourceProvider.overrideWith((ref) async => (logoUrl: 'https://x/fremd-logo.png', text: null)),
          songFileServiceProvider.overrideWith((ref) => throw StateError('song files of the own group')),
          publicSongFileServiceProvider.overrideWithValue(files),
          audioPlayerFactoryProvider.overrideWithValue(_FakePlayer.new),
          mediaSessionBridgeProvider.overrideWithValue(session),
          trackingServiceProvider.overrideWith((ref) => _Tracking(ref, tracking)),
        ],
      ));
      await _settle(tester);

      // Play the recording, then a second audio file from the file list:
      // the system player gets no group logo.
      await tester.tap(find.bySemanticsLabel('Abspielen').first);
      await _settle(tester);
      await tester.tap(find.text('Alt'));
      // Closing the first player takes real time.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await _settle(tester);
      expect(session.covers, [null, null]);

      // Download a part.
      await tester.tap(find.byTooltip('Mehr zu Violine'));
      await _settle(tester);
      await tester.tap(find.text('Herunterladen'));
      // Real file IO: let it run until the download is done.
      for (var i = 0; i < 50 && (files.downloads.isEmpty || rdDownloadsInFlight.isNotEmpty); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await _settle(tester);
      // Share another one (the app sends the file itself).
      await tester.tap(find.byTooltip('Mehr zu Flöte'));
      await _settle(tester);
      await tester.runAsync(() async {
        await tester.tap(find.text('Teilen'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await _settle(tester);
      expect(files.downloads, ['https://x/violine.pdf', 'https://x/floete.pdf']);
      expect(rdDownloadsInFlight, isEmpty);
      // Share the link to the Werk.
      await tester.tap(find.byKey(const Key('rd-work-share-link')));
      await _settle(tester);
      expect(tracking, [(TrackingEvent.songShared, 7)]);

      final forbidden = <ProviderOrFamily>{
        currentTenantProvider,
        currentTenantIdProvider,
        effectiveRoleProvider,
        currentRoleProvider,
        brandingSourceProvider,
        songFileServiceProvider,
        readySongFileServiceProvider,
        songTenantSettingsProvider,
        currentTenantUserProvider,
        rdLibraryEditableProvider,
        rdGroupKindProvider,
      };
      final hits = [
        for (final p in reads.added)
          if (forbidden.contains(p) || forbidden.contains(p.from)) p.name ?? p.runtimeType.toString(),
      ];
      expect(hits, isEmpty);
      expect(reads.added, contains(publicSongFileServiceProvider));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 7));
    }, variant: _desktops);

    test('the public page reads no provider of the signed-in group (source)', () {
      final source = readDartLibrary('lib/features/songs/presentation/pages/work_page_public.dart');
      final providers = RegExp(r'\b([a-z]\w*Provider)\b').allMatches(source).map((m) => m.group(1)!).toSet();
      expect(providers, {'songDetailDataProvider', 'trackingServiceProvider'});
      // The share link carries the sharing id; the page loads with it.
      expect(source, contains('(songId: id ?? 0, sharingId: sharingId)'));
    });

    test('the public share route builds the public page, the old song page is gone', () {
      final routes = readDartLibrary('lib/core/router/app_router_public_routes.dart');
      expect(routes, contains('RdPublicWorkPage('));
      expect(routes, isNot(contains('SongDetailPage')));
      expect(File('lib/features/songs/presentation/pages/song_detail_page.dart').existsSync(), isFalse);
    });
  });

  group('sharedWorkTarget', () {
    String? target(String? own, Role role, {String songId = '5', String link = _sharing}) =>
        RedesignRoutes.sharedWorkTarget(sharingId: link, songId: songId, groupSharingId: own, role: role);

    test('signed in to the group of the link: the Werk in the app', () {
      expect(target(_sharing, Role.player), '/werke/5');
      expect(target(_sharing, Role.admin), '/werke/5');
      // uuid: any letter case, like the database.
      expect(target(_sharing.toUpperCase(), Role.admin), '/werke/5');
    });

    test('another group, no sharing id or no Werke tab: the public page', () {
      expect(target('11111111-2222-3333-4444-555555555555', Role.admin), isNull);
      expect(target(null, Role.admin), isNull);
      expect(target('', Role.admin), isNull);
      expect(target(_sharing, Role.none), isNull);
      expect(target(_sharing, Role.player, songId: '0'), isNull);
      expect(target(_sharing, Role.player, songId: '-1'), isNull);
      expect(target(_sharing, Role.parent), isNull);
      expect(target(_sharing, Role.player, songId: 'x'), isNull);
      expect(target(_sharing, Role.applicant), isNull);
    });

    test('only a plain positive id redirects', () {
      for (final id in ['05', '+5', ' 5', '5 ', '5.0', '0x5', '', '99999999999999999999']) {
        expect(target(_sharing, Role.admin, songId: id), isNull, reason: id);
      }
      expect(target(_sharing, Role.admin, songId: '12'), '/werke/12');
    });
  });

  test('public data of a choir has its voices (file names), not only orchestras', () async {
    final container = ProviderContainer(overrides: [
      publicSongRepositoryProvider.overrideWithValue(_ChoirRepo()),
      currentAuthUserIdProvider.overrideWithValue(null),
    ]);
    addTearDown(container.dispose);
    final data = await container.read(songDetailDataProvider((songId: 5, sharingId: _sharing)).future);
    expect(data!.isChoir, isTrue);
    expect(data.isPublic, isTrue);
    expect(data.partGroups.map((g) => g.name), ['Sopran']);
    expect(data.instruments, isEmpty);
    expect(data.songSharingId, _sharing);
  });

  group('Multi-Tenant Security: public Werke data', () {
    test('a Werk of a Sammlung outside the public link is not shown', () {
      expect(PublicSongRepository.isPublicWerkRow({'id': 1}), isTrue);
      expect(PublicSongRepository.isPublicWerkRow({'id': 1, 'collection_id': null}), isTrue);
      expect(PublicSongRepository.isPublicWerkRow({'id': 1, 'collection_id': 4, 'collection_public': true}), isTrue);
      expect(PublicSongRepository.isPublicWerkRow({'id': 1, 'collection_id': 4, 'collection_public': false}), isFalse);
    });

    test('public pages read through the public functions, never select *', () {
      final repo = readDartLibrary('lib/data/repositories/public_song_repository.dart');
      for (final fn in [
        'public_song_share_tenant',
        'public_song_share_songs',
        'public_song_share_groups',
        'public_song_share_song_categories',
        'public_song_share_group_categories',
        'public_song_share_current',
      ]) {
        expect(repo, contains("'$fn'"));
      }
      expect(repo, isNot(contains(".select('*')")));
      for (final secret in ['register_id', 'removed_files', 'copied_from', 'auto_approve', 'notes']) {
        expect(repo, isNot(contains(secret)), reason: '$secret must stay inside the group');
      }
      final registration = readDartLibrary('lib/features/registration/data/providers/registration_providers.dart');
      expect(registration, contains("'public_register_tenant'"));
      final lookup = registration.substring(
        registration.indexOf('final tenantByRegisterIdProvider'),
        registration.indexOf('final registrationGroupsProvider'),
      );
      expect(lookup, isNot(contains(".select('*')")));
    });

    test('the direct fallback queries name their columns (no select(*), no select())', () {
      final repo = readDartLibrary('lib/data/repositories/public_song_repository.dart');
      // Every select with its argument, in any spelling ('*', "*", ' * ',
      // 'a, *', an empty select() that also reads all columns).
      final selects = RegExp(r'\.select\(([^)]*)\)').allMatches(repo).map((m) => m.group(1)!.trim()).toList();
      expect(selects, isNotEmpty);
      const named = {'publicTenantColumns', 'publicSongColumns', 'publicGroupColumns'};
      for (final arg in selects) {
        expect(arg, isNotEmpty, reason: 'select() reads every column');
        expect(arg, isNot(contains('*')), reason: 'select($arg)');
        expect(
          named.contains(arg) || RegExp(r"^'[A-Za-z_, ]+'$").hasMatch(arg),
          isTrue,
          reason: 'select($arg): only fixed column lists',
        );
      }
      // The column constants themselves are plain lists without the secrets.
      for (final columns in [publicTenantColumns, publicSongColumns, publicGroupColumns]) {
        expect(columns, isNot(contains('*')));
        expect(columns, matches(RegExp(r'^[A-Za-z_, ]+$')));
        for (final secret in ['register_id', 'removed_files', 'copied_from', 'auto_approve', 'notes']) {
          expect(columns, isNot(contains(secret)));
        }
      }
    });

    test('the SQL functions return only public columns and check the Sammlung', () {
      final sql = File('supabase/sql/public_song_sharing.sql').readAsStringSync();
      for (final fn in [
        'public_song_share_tenant',
        'public_song_share_songs',
        'public_song_share_groups',
        'public_song_share_current',
        'public_register_tenant',
      ]) {
        expect(sql, contains('function public.$fn('));
        expect(sql, contains('on function public.$fn('));
      }
      expect(sql, contains('security definer'));
      // Only Werke of the public link, for every visitor.
      expect(sql, contains('and public.public_song_collection_public(s.collection_id);'));
      // Aktuelle Werke: Werk, conductor and Termin only of the shared group,
      // a Werk outside the public link is left out, no old history.
      expect(sql, contains('left join songs s on s.id = h."songId" and s."tenantId" = h."tenantId"'));
      expect(sql, contains('left join player p on p.id = h.person_id and p."tenantId" = h."tenantId"'));
      expect(sql, contains('left join attendance a on a.id = h.attendance_id and a."tenantId" = h."tenantId"'));
      expect(sql, contains('(s.id is not null and public.public_song_collection_public(s.collection_id))'));
      expect(sql, contains("h.date > greatest(coalesce(p_from, now()), now() - interval '2 days')"));
      // The app passes the start of the visitor's day under that name.
      expect(sql, contains('public_song_share_current(p_sharing_id text, p_from timestamptz)'));
      expect(readDartLibrary('lib/data/repositories/public_song_repository.dart'), contains("'p_from': from"));
      expect(sql, isNot(contains("'register_id'")));
      expect(sql, isNot(contains("'removed_files'")));
      expect(sql, contains('tu.role not in (6, 7, 99)'));
      // Applicants (pending) see no Sammlung of their groups yet.
      expect(sql, contains('not coalesce(p.pending, false)'));
      final stage2 = File('supabase/sql/public_song_sharing_stufe2.sql').readAsStringSync();
      expect(stage2, contains('revoke all on public.tenants from anon;'));
      expect(stage2, contains('revoke all on public.songs from anon;'));
      expect(File('supabase/sql/song_collections.sql').readAsStringSync(), contains('tu.role not in (6, 7, 99)'));
      expect(File('supabase/sql/song_collections_stufe1.sql').readAsStringSync(), contains('tu.role not in (6, 7, 99)'));
      // How to check whether song_collections_stufe2.sql is live.
      expect(sql, contains("policyname = 'songs_collection_visibility'"));
    });
  });

  test('rdGivenGroups keeps the group order and skips the main group', () {
    final groups = [
      ..._groups,
      TestFactories.createGroup(id: 14, tenantId: 7, name: 'Dirigent', index: 3).copyWith(maingroup: true),
    ];
    final song = _work.copyWith(instrumentIds: const [13, 14, 11]);
    expect(rdGivenGroups(song, groups).map((g) => g.name), ['Violine', 'Trompete']);
  });
}
