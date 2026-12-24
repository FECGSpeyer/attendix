import 'dart:async';
import 'dart:io';

import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/attendance_type_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/organisation_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/realtime_providers.dart';
import 'package:attendix/core/providers/role_permission_providers.dart' show canAccessFilesProvider;
import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/providers/history_providers.dart' show planSongsProviderHistory;
import 'package:attendix/core/providers/conductor_providers.dart' show conductorsProvider;
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/router/app_routes.dart';
import 'package:attendix/core/services/audio_player/audio_player_service.dart';
import 'package:attendix/core/services/song_file_service.dart';
import 'package:attendix/core/services/tracking/tracking_event.dart';
import 'package:attendix/core/services/tracking/tracking_service.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/attendance/attendance.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/data/models/song/song_filter.dart';
import 'package:attendix/data/repositories/song_repository.dart' show SongTenantSettings;
import 'package:attendix/features/songs/data/providers/shared_library.dart';
import 'package:attendix/features/songs/data/providers/work_files_collapsed.dart';
import 'package:attendix/core/logic/dates.dart';
import 'package:attendix/core/logic/words.dart';
import 'package:attendix/features/songs/data/works_logic.dart';
import 'package:attendix/features/settings/presentation/pages/folder_page.dart';
import 'package:attendix/features/songs/presentation/pages/work_page.dart';
import 'package:attendix/features/songs/presentation/pages/works_page.dart';
import 'package:attendix/shared/widgets/components/overview.dart';
import 'package:attendix/shared/widgets/components/components.dart';
import 'package:attendix/features/songs/presentation/widgets/works/current_works.dart';
import 'package:attendix/features/songs/presentation/widgets/works/works_filter_sheet.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:attendix/features/songs/presentation/utils/song_utils.dart';
import 'package:attendix/core/config/supabase_config.dart' show supabaseAuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show GoTrueClient;
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendix/core/services/song_file_removed.dart';
import 'package:attendix/features/songs/data/removed_files.dart';
import 'package:attendix/features/songs/presentation/widgets/work/removed_files_sheet.dart';

import '../../factories/test_factories.dart';
import '../../helpers/source_reader.dart';

/// Tracking without a backend: records the events.
class _Tracking extends TrackingService {
  _Tracking(super.ref);

  static final events = <TrackingEvent>[];

  @override
  void track(TrackingEvent event, {Map<String, dynamic> properties = const {}, int? tenantId}) => events.add(event);
}

class _TenantNotifier extends CurrentTenantNotifier {
  _TenantNotifier(super.ref) {
    state = TestFactories.createTenant(id: 7, shortName: 'SO', longName: 'Stadtorchester');
  }
}

/// Player without a platform: records the URL, plays at once.
class _FakePlayer implements AudioPlayer {
  final _playing = StreamController<bool>.broadcast();
  String? url;
  final speeds = <double>[];

  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Stream<Duration?> get durationStream => const Stream.empty();
  @override
  Stream<ProcessingState> get processingStateStream => const Stream.empty();
  @override
  Duration get position => Duration.zero;

  @override
  Future<Duration?> setUrl(String url,
      {Map<String, String>? headers, Duration? initialPosition, bool preload = true, dynamic tag}) async {
    this.url = url;
    return const Duration(minutes: 3, seconds: 28);
  }

  @override
  Future<void> play() async => _playing.add(true);
  @override
  Future<void> pause() async => _playing.add(false);
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
  @override
  Future<void> setSpeed(double speed) async => speeds.add(speed);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

const _konzert = SongCategory(id: 'k', name: 'Konzert', index: 0);
const _kirche = SongCategory(id: 'c', name: 'Kirche', index: 1);

final _groups = [
  TestFactories.createGroup(id: 11, name: 'Klarinette'),
  TestFactories.createGroup(id: 12, name: 'Flöte'),
  TestFactories.createGroup(id: 13, name: 'Dirigent', maingroup: true),
];

const _pdf = 'application/pdf';

/// Only the download is used by "teilen".
class _BytesFiles implements SongFileService {
  _BytesFiles(this.bytes, {this.gate});

  final Uint8List? bytes;

  /// Holds the download until completed.
  final Completer<void>? gate;
  final downloads = <String>[];

  @override
  Future<Uint8List?> downloadFileBytes(String url) async {
    downloads.add(url);
    await gate?.future;
    return bytes;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records the calls on the share_plus channel.
List<MethodCall> _mockShare(WidgetTester tester) {
  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  final calls = <MethodCall>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
    calls.add(call);
    return 'net.whatsapp.WhatsApp.ShareExtension';
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
  return calls;
}

final _ouverture = Song(
  id: 5,
  name: 'Festliche Ouvertüre',
  number: 12,
  composer: 'D. Schostakowitsch',
  categoryIds: const ['k'],
  files: const [
    SongFile(fileName: 'klar.pdf', fileType: _pdf, url: 'https://x/klar.pdf', instrumentId: 11),
    SongFile(fileName: 'floete.pdf', fileType: _pdf, url: 'https://x/floete.pdf', instrumentId: 12),
    SongFile(fileName: 'partitur.pdf', fileType: _pdf, url: 'https://x/partitur.pdf', note: 'Partitur'),
    SongFile(
      fileName: 'probe.mp3',
      fileType: 'audio/mpeg',
      url: 'https://x/probe.mp3',
      instrumentId: 1,
      createdAt: '2026-10-23T19:00:00Z',
    ),
  ],
);
const _ave = Song(id: 6, name: 'Ave verum corpus', number: 41, composer: 'W. A. Mozart', categoryIds: ['c']);
const _abend = Song(
  id: 7,
  name: 'Abendlied',
  number: 3,
  composer: 'J. Rheinberger',
  categoryIds: ['c'],
  files: [SongFile(fileName: 'abend.pdf', fileType: _pdf, url: 'https://x/abend.pdf', instrumentId: 12)],
);

/// Bounded pumps: loading spinners never settle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// A number tile of the overview, by its spoken label.
Finder _stat(String label) => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label);

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

MaterialApp _material(GoRouter router) => MaterialApp.router(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
      routerConfig: router,
    );

List<Override> _common(Role role, {List<SongCollection>? collections}) => [
      initialRedesignSettingsProvider.overrideWithValue(
        const RedesignSettings(world: RdFarbwelt.petrol),
      ),
      effectiveRoleProvider.overrideWithValue(role),
      trackingServiceProvider.overrideWith(_Tracking.new),
      currentTenantProvider.overrideWith((ref) => _TenantNotifier(ref)),
      // The group chip above the title watches the group, whose restore reads
      // the (signed-out) account.
      supabaseAuthProvider.overrideWithValue(GoTrueClient(url: 'https://example.invalid', autoRefreshToken: false)),
      rdGroupKindProvider.overrideWithValue('orchestra'),
      // Own Werke (the group shows no other group's).
      songTenantSettingsProvider.overrideWith((ref) async => const SongTenantSettings()),
      // Without Sammlungen in the database (null) the Werke tab as before.
      songCollectionsProvider.overrideWith((ref) async => collections),
    ];

/// The two coming Termine of [_worksApp], relative to today: "Als Nächstes"
/// leaves out Termine already over, so fixed dates would expire.
final _soon = rdAddDays(DateTime.now(), 1);
final _later = rdAddDays(DateTime.now(), 8);

/// "2026-11-05T19:00:00" for [day].
String _evening(DateTime day) => '${DateFormat('yyyy-MM-dd').format(day)}T19:00:00';


Widget _worksApp(
  Role role, {
  List<Song>? songs,
  bool twoLists = false,
  bool overview = false,
  int? instrument = 11,
  Map<int, int>? counts,
  bool folder = false,
  List<SongCollection>? collections,
  List<Override> overrides = const [],
}) {
  final router = GoRouter(
    initialLocation: folder ? '/werke/mappe' : '/werke',
    routes: [
      GoRoute(
        path: '/werke',
        builder: (_, __) => overview
            ? const RdWorksOverviewPanel()
            : twoLists
            ? const Row(children: [
                Expanded(child: RdWorksPage(key: ValueKey('first'))),
                Expanded(child: RdWorksPage(key: ValueKey('second'))),
              ])
            : const RdWorksPage(),
        routes: [
          GoRoute(path: 'neu', builder: (_, __) => const Scaffold(body: Text('page new'))),
          GoRoute(
            path: 'mappe',
            builder: (_, __) => folder ? const RdFolderPage() : const Scaffold(body: Text('page folder')),
          ),
          GoRoute(path: ':id', builder: (_, s) => Scaffold(body: Text('page work ${s.pathParameters['id']}'))),
        ],
      ),
    ],
  );
  final list = songs ?? [_ouverture, _ave, _abend];
  return ProviderScope(
    overrides: [
      ..._common(role, collections: collections),
      songsRealtimeProvider.overrideWith((ref) {}),
      songsListDataProvider(null).overrideWith((ref) async => SongsListData(
            tenantId: 7,
            tenantType: 'orchestra',
            songs: list,
            categories: const [_kirche, _konzert],
            groups: _groups,
            groupCategories: const [],
            currentSongs: [
              (
                date: '${DateFormat('dd.MM.yyyy').format(_later)} | Probe',
                history: [SongHistory(songId: 6, attendanceId: 32, attendanceDate: _evening(_later))],
              ),
              (
                date: '${DateFormat('dd.MM.yyyy').format(_soon)} | Probe',
                history: [
                  SongHistory(songId: 5, attendanceId: 31, attendanceDate: _evening(_soon)),
                  SongHistory(songId: 6, attendanceId: 31, attendanceDate: _evening(_soon)),
                ],
              ),
            ],
            additionalFields: const [],
          )),
      currentSelfServicePlayerProvider.overrideWith(
        (ref) async => TestFactories.createPerson(id: 3, tenantId: 7, instrument: instrument),
      ),
      missingGroupsPlayerCountsProvider.overrideWithValue(counts),
      currentOrganisationProvider.overrideWith((ref) async => null),
      currentTenantIdProvider.overrideWithValue(7),
      // No times of the Termine: "Als Nächstes" keeps them until midnight.
      realtimeAttendanceListProvider.overrideWith((ref) async => const <Attendance>[]),
      attendanceTypesProvider.overrideWith((ref) async => const <AttendanceType>[]),
      ...overrides,
    ],
    child: _material(router),
  );
}

Widget _workApp(
  Role role, {
  Song? song,
  int? instrument = 11,
  _FakePlayer? player,
  List<SongHistory> history = const [],
  List<Override> overrides = const [],
}) {
  final router = GoRouter(
    initialLocation: '/werke/5',
    routes: [
      GoRoute(
        path: '/werke',
        builder: (_, __) => const Scaffold(body: Text('page works')),
        routes: [
          GoRoute(path: ':id', builder: (_, s) => RdWorkPage(songId: int.parse(s.pathParameters['id']!))),
          GoRoute(path: ':id/bearbeiten', builder: (_, s) => Scaffold(body: Text('page edit ${s.pathParameters['id']}'))),
        ],
      ),
    ],
  );
  final readOnly = !(role.isAdmin || role.isResponsible);
  return ProviderScope(
    overrides: [
      ..._common(role),
      audioPlayerFactoryProvider.overrideWithValue(() => player ?? _FakePlayer()),
      songDetailDataProvider((songId: 5, sharingId: null)).overrideWith((ref) async => song == null
          ? null
          : SongDetailData(
              song: song,
              tenantType: 'orchestra',
              instruments: _groups,
              categories: const [_konzert, _kirche],
              additionalFields: const [],
              history: history,
              readOnly: readOnly,
              songSharingId: 'abc',
            )),
      songsProvider.overrideWith((ref) async => [
            if (song != null) song.copyWith(lastSung: '2026-10-20', conductor: 'Lea Berg', nextPlanned: '2026-11-03'),
          ]),
      groupsProvider.overrideWith((ref) async => _groups),
      currentSelfServicePlayerProvider.overrideWith(
        (ref) async => TestFactories.createPerson(id: 3, tenantId: 7, instrument: instrument),
      ),
      linkedTenantsProvider.overrideWith((ref) async => const []),
      userTenantsProvider.overrideWith((ref) async => const []),
      currentOrganisationProvider.overrideWith((ref) async => null),
      missingGroupsPlayerCountsProvider.overrideWithValue(null),
      currentTenantIdProvider.overrideWithValue(7),
      ...overrides,
    ],
    child: _material(router),
  );
}

/// REDESIGN: tab "Werke" and the work page (canvas "WerkeListe",
/// "WerkDetail").
void main() {
  setUpAll(() async {
    await initializeDateFormatting('de_DE');
    await initializeDateFormatting('de');
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('logic', () {
    test('search over title, composer and number', () {
      expect(rdWorkMatches(_ave, 'mozart'), isTrue);
      expect(rdWorkMatches(_ave, 'ave corpus'), isTrue);
      expect(rdWorkMatches(_ave, '41'), isTrue);
      expect(rdWorkMatches(_ave, 'rheinberger'), isFalse);
    });

    test('current works: soonest Termin first, each once', () {
      final current = rdCurrentWorks([
        (date: '2026-11-05', history: const [SongHistory(songId: 6), SongHistory(songId: 7)]),
        (date: '2026-11-03', history: const [SongHistory(songId: 5), SongHistory(songId: 6)]),
      ], [_ouverture, _ave, _abend]);
      expect(current.map((s) => s.id), [5, 6, 7]);
    });

    test('files: own part, recording, score, categories', () {
      expect(rdPartFiles(_ouverture, 11).single.fileName, 'klar.pdf');
      expect(rdPartFiles(_ouverture, 1), isEmpty);
      expect(rdPartFiles(_ouverture, null), isEmpty);
      expect(rdRecording(_ouverture)?.fileName, 'probe.mp3');
      expect(rdScore(_ouverture)?.fileName, 'partitur.pdf');
      expect(rdCategoryNames(_ouverture, const [_kirche, _konzert]), ['Konzert']);
      // Chips under the Sammlungen: only used ones, the selected one stays.
      expect(rdUsedCategories(const [_kirche, _konzert], [_ouverture]), [_konzert]);
      expect(rdUsedCategories(const [_kirche, _konzert], [_ouverture], selected: 'c'), [_konzert, _kirche]);
      expect(rdUsedCategories(const [_kirche, _konzert], const []), isEmpty);
      expect(rdFileKind(_ouverture.files![3]), 'MP3');
      expect(rdFileKind(_ouverture.files![0]), 'PDF');
    });

    test('top card: own part, else score or all parts for conductors', () {
      expect(rdWorkLead(_ouverture, 11, isMainGroup: false), RdWorkLead.part);
      expect(rdWorkLead(_ouverture, 99, isMainGroup: false), RdWorkLead.noPart);
      // Main group (Dirigent) and persons without a group: never "no part".
      expect(rdWorkLead(_ouverture, 13, isMainGroup: true), RdWorkLead.score);
      expect(rdWorkLead(_ouverture, null, isMainGroup: false), RdWorkLead.score);
      expect(rdWorkLead(_abend, 13, isMainGroup: true), RdWorkLead.allParts);
      expect(rdWorkLead(_abend, null, isMainGroup: false), RdWorkLead.allParts);
      expect(rdWorkLead(_ave, 13, isMainGroup: true), RdWorkLead.none);
      expect(rdWorkLead(_ave, 11, isMainGroup: false), RdWorkLead.none);
    });

    test('Besetzung and missing parts come from the files', () {
      final files = _abend.files!;
      expect(rdFileGroups(files, _groups).map((g) => g.name), ['Flöte']);
      expect(rdMissingGroups(files, _groups, {11: 2, 12: 1}).map((g) => g.name), ['Klarinette']);
      // Nobody plays Klarinette: nothing missing; the main group never is.
      expect(rdMissingGroups(files, _groups, {12: 1, 13: 1}), isEmpty);
      // No parts at all: the page asks for Noten instead.
      expect(rdMissingGroups(const [], _groups, null), isEmpty);
    });

    test('members see their part and the shared files, other parts behind Alle Stimmen', () {
      final files = _ouverture.files!;
      final split = rdMemberFiles(files, 11, rdRecording(_ouverture));
      expect(split.shown.map((f) => f.fileName), ['klar.pdf', 'partitur.pdf']);
      expect(split.others.map((f) => f.fileName), ['floete.pdf']);
    });

    test('files group into PDF, audio and other, each keeping its order', () {
      const a = SongFile(fileName: 'sopran.mp3', fileType: 'audio/mpeg', url: 'https://x/s.mp3', instrumentId: 11);
      const p1 = SongFile(fileName: 'partitur.pdf', fileType: _pdf, url: 'https://x/p.pdf', note: 'Partitur');
      const sib = SongFile(fileName: 'satz.sib', fileType: '', url: 'https://x/satz.sib', note: 'Sibelius');
      const p2 = SongFile(fileName: 'sopran.pdf', fileType: _pdf, url: 'https://x/sp.pdf', instrumentId: 11);
      const m4a = SongFile(fileName: 'alt.M4A', fileType: '', url: 'https://x/alt.m4a', instrumentId: 12);
      final grouped = rdGroupFiles([a, p1, sib, p2, m4a]);
      expect(grouped.map((g) => g.group), [RdFileGroup.pdf, RdFileGroup.audio, RdFileGroup.other]);
      expect(grouped.map((g) => g.files), [
        [p1, p2],
        [a, m4a],
        [sib],
      ]);
      expect(rdFilesInGroupOrder([a, p1, sib, p2, m4a]), [p1, p2, a, m4a, sib]);
      // Only PDFs: one group, no labels on the page.
      expect(rdGroupFiles([p1, p2]).map((g) => g.group), [RdFileGroup.pdf]);
      expect(rdGroupFiles(const []), isEmpty);
    });

    test('Termine of one day stay apart; a recording is no Noten; Chor (alle) is everyone\'s part', () {
      final events = rdNextEvents([
        (
          date: '05.11.2026 | Probe',
          history: const [
            SongHistory(songId: 5, attendanceId: 31, attendanceDate: '2026-11-05T10:00:00Z'),
            SongHistory(songId: 6, attendanceId: 32, attendanceDate: '2026-11-05T18:00:00Z'),
          ],
        ),
      ], [_ouverture, _ave]);
      expect(events.map((e) => '${e.attendanceId}: ${e.songs.map((s) => s.id).join(',')}'), ['31: 5', '32: 6']);

      const mp3 = SongFile(fileName: 'take.mp3', fileType: 'audio/mpeg', url: 'https://x/take.mp3', instrumentId: 1);
      const recordingOnly = Song(id: 8, name: 'Nur Aufnahme', files: [mp3]);
      expect(rdWorkLacksNotes(recordingOnly, _groups, null, orchestra: false), isTrue);
      expect(rdWorkLacksNotes(_abend, _groups, {12: 1}, orchestra: true), isFalse);

      const choirAll = SongFile(fileName: 'chor.pdf', fileType: _pdf, url: 'https://x/chor.pdf', note: 'Chor');
      // An own practice recording is no Noten: Chor (alle) still comes.
      const practice = SongFile(fileName: 'sopran.mp3', fileType: 'audio/mpeg', url: 'https://x/s.mp3', instrumentId: 11);
      const choirWork = Song(id: 9, name: 'Chorsatz', files: [practice, choirAll, mp3]);
      expect(rdMemberPartFiles(choirWork, 11, choir: true), [choirAll, practice]);
      expect(rdMemberPartFiles(choirWork, 11, choir: false), [practice]);
      expect(
        rdApplyOnly(
          [choirWork, recordingOnly],
          {RdWorksOnly.myPart},
          groupId: 11,
          groups: _groups,
          playerCounts: null,
          orchestra: false,
          choir: true,
        ).map((s) => s.id),
        [9],
      );
    });

    test('Aktuell: only the Werke of the coming Termine, each once', () {
      final events = [
        RdNextEvent(date: DateTime(2026, 11, 12), type: 'Probe', attendanceId: 1, songs: [_ave, _ouverture]),
        RdNextEvent(
          date: DateTime(2026, 11, 15),
          type: 'Probe',
          attendanceId: 2,
          songs: [_ave, const Song(name: 'Ohne id'), _abend],
        ),
      ];
      final cards = rdCurrentWorkCards(events, visible: const []);
      // Played lately but not planned: no card (only coming Werke).
      expect(cards.map((c) => c.song.id), [6, 5, 7]);
      expect(cards[0].event.attendanceId, 1);
      expect(cards[2].event.attendanceId, 2);
      expect(rdCurrentWorkCards(events, visible: const [], max: 2).length, 2);
      // Planned Werke of a hidden Sammlung stay out too (a card opens the file).
      final hidden = [
        RdNextEvent(date: DateTime(2026, 11, 12), type: 'Probe', attendanceId: 3, songs: [_ave.copyWith(collectionId: 9)]),
      ];
      expect(rdCurrentWorkCards(hidden, visible: const []), isEmpty);
      expect(
        rdCurrentWorkCards(hidden, visible: const [SongCollection(id: 9, name: 'Einspielen')]).length,
        1,
      );
    });

    test('start time of a Termin: its own, else its type (not the stored date)', () {
      const types = [AttendanceType(id: 't', name: 'Probe', startTime: '19:30:00')];
      const attendances = [
        Attendance(id: 1, date: '2026-11-12T12:00:00', startTime: '17:00'),
        Attendance(id: 2, date: '2026-11-12T12:00:00', typeId: 't'),
        Attendance(id: 3, date: '2026-11-12T12:00:00'),
      ];
      expect(rdEventStartTime(1, attendances, types), '17:00');
      expect(rdEventStartTime(2, attendances, types), '19:30');
      expect(rdEventStartTime(3, attendances, types), isNull);
      expect(rdEventStartTime(4, attendances, types), isNull);
    });

    test('Als Nächstes leaves out Termine over today (end, else start; date only until midnight)', () {
      final now = DateTime(2026, 11, 4, 20);
      RdNextEvent event(int id, {int day = 4}) =>
          RdNextEvent(date: DateTime(2026, 11, day), type: '', attendanceId: id, songs: const [_ave]);
      final events = [event(1), event(2), event(3), event(4), event(5), event(6, day: 5), event(7)];
      const types = [
        AttendanceType(id: 't', name: 'Probe', startTime: '10:00', endTime: '12:00'),
        AttendanceType(id: 'a', name: 'Freizeit', startTime: '19:00', allDay: true),
      ];
      const attendances = [
        Attendance(id: 1, date: '2026-11-04', startTime: '10:00', endTime: '19:30'), // over
        Attendance(id: 2, date: '2026-11-04', startTime: '19:00', endTime: '21:00'), // running
        Attendance(id: 3, date: '2026-11-04', startTime: '18:00'), // start only: over
        Attendance(id: 4, date: '2026-11-04', typeId: 't'), // type 10–12: over
        // 5: no Termin loaded, date only: stays until midnight.
        Attendance(id: 6, date: '2026-11-05', startTime: '09:00', endTime: '10:00'),
        // Own start, the type's end (12:00) does not make it overnight: over.
        Attendance(id: 7, date: '2026-11-04', startTime: '19:00', typeId: 't'),
        // All day: the Ablauf time 19:00 does not end it, it stays until midnight.
        Attendance(id: 8, date: '2026-11-04', startTime: '19:00', typeId: 'a'),
        // Two days, ends today at 21:00: running.
        Attendance(id: 9, date: '2026-11-03', durationDays: 2, startTime: '18:00', endTime: '21:00'),
        // Yesterday 20:00 to 01:00 today: over.
        Attendance(id: 10, date: '2026-11-03', startTime: '20:00', endTime: '01:00'),
      ];
      List<int?> left(List<RdNextEvent> events, DateTime now) => [
        for (final e in rdWithoutEndedEvents(events, now: now, types: types, attendances: attendances)) e.attendanceId,
      ];
      expect(left([...events, event(8), event(9, day: 3), event(10, day: 3)], now), [2, 5, 6, 8, 9]);
      // The end limits: midnight after the (last) day, the end time, the overnight end.
      final ends = [event(5), event(8), event(9, day: 3), event(10, day: 3)];
      expect(left(ends, DateTime(2026, 11, 4, 0, 59)), [5, 8, 9, 10]);
      expect(left(ends, DateTime(2026, 11, 4, 21, 1)), [5, 8]);
      expect(left(ends, DateTime(2026, 11, 5)), isEmpty);
    });

    test('old descending sort orders are shown as such', () {
      final l10n = lookupAppLocalizations(const Locale('de'));
      expect(
        rdWorksSortLabel(l10n, SongSortOption.numberDesc, orchestra: true),
        '${l10n.redesignWorksSortNumber} ↓',
      );
      expect(rdWorksSortLabel(l10n, SongSortOption.nameDesc, orchestra: true), '${l10n.redesignWorksSortTitle} ↓');
      expect(rdWorksSortOptions(SongSortOption.numberAsc), rdWorksSorts);
      expect(rdWorksSortOptions(SongSortOption.numberDesc).take(2), [
        SongSortOption.numberAsc,
        SongSortOption.numberDesc,
      ]);
      expect(rdWorksSortOptions(SongSortOption.nameDesc).skip(1).take(2), [
        SongSortOption.nameAsc,
        SongSortOption.nameDesc,
      ]);
    });

    test('Werke routes follow the /songs-tab guard', () {
      for (final role in [Role.parent, Role.applicant]) {
        expect(RedesignRoutes.roleRedirect('/werke', role), '/heute', reason: role.name);
        expect(RedesignRoutes.roleRedirect('/werke/5', role), '/heute', reason: role.name);
      }
      for (final role in [Role.admin, Role.viewer, Role.helper, Role.player, Role.voiceLeader, Role.none]) {
        expect(RedesignRoutes.roleRedirect('/werke/5', role), isNull, reason: role.name);
      }
      expect(RedesignRoutes.work(5), '/werke/5');
    });

    test('"Noten importieren" has its own address, for Admins and Verantwortliche', () {
      expect(RedesignRoutes.worksImport, '/werke/import');
      for (final role in [Role.admin, Role.responsible]) {
        expect(RedesignRoutes.roleRedirect('/werke/import', role), isNull, reason: role.name);
      }
      for (final role in [Role.viewer, Role.helper, Role.player, Role.voiceLeader, Role.none]) {
        expect(RedesignRoutes.roleRedirect('/werke/import', role), '/werke', reason: role.name);
      }
      expect(RedesignRoutes.roleRedirect('/werke/import', Role.parent), '/heute');
      // "Werkliste importieren" the same way.
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.workListImport, Role.admin), isNull);
      expect(RedesignRoutes.roleRedirect(RedesignRoutes.workListImport, Role.helper), '/werke');
      expect(RedesignRoutes.isRedesignRoute('/werke/import'), isTrue);
    });
  });

  group('RdWorksPage', () {
    testWidgets('member: Aktuell cards, one status line per Werk, Noten nach Stimme in •••', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(Role.player, overrides: [canAccessFilesProvider.overrideWithValue(false)]));
      await _settle(tester);

      expect(find.text('Werke'), findsOneWidget);
      // No button in the header any more: "Noten nach Stimme" sits in "•••".
      expect(find.text('Meine Noten'), findsNothing);
      expect(find.text('Titel oder Nummer'), findsOneWidget);
      // The Werke of the coming Termine as cards, each once.
      expect(find.text('Aktuell'), findsOneWidget);
      // All cards for one Termin: it is named once above the row.
      expect(find.textContaining('Für '), findsOneWidget);
      expect(find.text('Deine Stimme: Klarinette'), findsNothing);
      final cards = find.byKey(const Key('rd-works-current'));
      expect(find.descendant(of: cards, matching: find.byType(RdCard)), findsNWidgets(2));
      expect(find.descendant(of: cards, matching: find.text('Keine Stimme')), findsOneWidget);
      // The Termin line has the whole width: no "Alle als PDF" next to it.
      expect(find.text('Alle als PDF'), findsNothing);
      // Status instead of PDF / Audio badges.
      expect(find.text('Deine Stimme · Aufnahme · Konzert'), findsOneWidget);
      expect(find.text('keine Noten für Klarinette · Kirche'), findsOneWidget);
      expect(find.text('PDF'), findsNothing);
      expect(find.text('Alle · 3'), findsOneWidget);
      // Players get no "+".
      expect(find.byType(FloatingActionButton), findsNothing);
      // Sorted by number like the old list.
      expect(
        tester.getTopLeft(find.text('Abendlied').last).dy,
        lessThan(tester.getTopLeft(find.text('Ave verum corpus').last).dy),
      );

      await tester.tap(find.byIcon(Icons.more_horiz));
      await _settle(tester);
      await tester.tap(find.text('Noten nach Stimme'));
      await _settle(tester);
      expect(find.text('page folder'), findsOneWidget);
    });

    testWidgets('Aktuell: a card opens the whole Werk, also with own part', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(Role.player));
      await _settle(tester);

      await tester.tap(find.descendant(of: find.byKey(const Key('rd-works-current')), matching: find.text('Festliche Ouvertüre')));
      await _settle(tester);
      expect(find.text('page work 5'), findsOneWidget);
    });

    testWidgets('Aktuell: two Termine on one day name the type, large text fits', (tester) async {
      _phone(tester);
      final day = DateTime(2026, 11, 29);
      RdNextEvent event(int id, String type) => RdNextEvent(date: day, type: type, attendanceId: id, songs: const []);
      const long = Song(id: 9, name: 'Warum musstest du so viel leiden für die Sünden dieser Welt', number: 91);
      Widget app(double scale) => ProviderScope(
            child: MaterialApp(
              locale: const Locale('de'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildRdTheme(RdFarbwelt.petrol, Brightness.light),
              home: MediaQuery(
                data: MediaQueryData(size: const Size(393, 852), textScaler: TextScaler.linear(scale)),
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: RdCurrentWorksStrip(
                      works: [
                        RdCurrentWork(song: long, event: event(1, 'Probe')),
                        RdCurrentWork(song: _ave, event: event(2, 'Konzert')),
                      ],
                      ownGroup: _groups.first,
                      choir: false,
                    ),
                  ),
                ),
              ),
            ),
          );

      // 300 %: number, Termin, three title lines and the hint fit the card.
      await tester.pumpWidget(app(3));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Keine Stimme'), findsNWidgets(2));

      // 200 % (the test font is about twice as wide as the real one): day and
      // type stay readable, nothing cut off.
      await tester.pumpWidget(app(2));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Für '), findsNothing);
      for (final type in ['Probe', 'Konzert']) {
        expect(tester.renderObject<RenderParagraph>(find.textContaining(type)).didExceedMaxLines, isFalse, reason: type);
      }
    });

    testWidgets('category chips and search filter the list', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(Role.player));
      await _settle(tester);

      await tester.tap(find.widgetWithText(RdChoiceChip, 'Kirche'));
      await _settle(tester);
      expect(find.text('Abendlied'), findsOneWidget);
      expect(find.text('Festliche Ouvertüre'), findsOneWidget); // only in "Aktuell"

      await tester.tap(find.text('Alle · 3'));
      await _settle(tester);
      await tester.enterText(find.byType(TextField), 'mozart');
      await _settle(tester);
      expect(find.text('Aktuell'), findsNothing);
      expect(find.text('Ave verum corpus'), findsOneWidget);
      expect(find.text('Abendlied'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzz');
      await _settle(tester);
      expect(find.text('Kein Werk passt zur Suche.'), findsOneWidget);
    });

    testWidgets('Sammlungen: chips, the chosen one, search in all, hidden ones stay out', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(
        Role.player,
        songs: [_ouverture, _ave.copyWith(collectionId: 1, prefix: 'E', number: 1), _abend.copyWith(collectionId: 2)],
        collections: const [
          SongCollection(id: 1, name: 'Einspielen', prefix: 'E'),
          SongCollection(id: 2, name: 'In Vorbereitung', visibility: 'leads'),
        ],
      ));
      await _settle(tester);
      Finder row(int id) => find.byKey(ValueKey('rd-work-$id'));

      // Repertoire first; the leads-only Sammlung is no chip for a player.
      expect(find.text('Repertoire · 1'), findsOneWidget);
      expect(find.text('Einspielen · 1'), findsOneWidget);
      expect(find.byKey(const Key('rd-collection-chip-2')), findsNothing);
      expect(row(5), findsOneWidget);
      expect(row(6), findsNothing);
      // One row of chips: the categories are a filter (only those used in
      // the Sammlung), no "Kategorien verwalten" for a player.
      Finder category(String id) => find.byKey(Key('rd-works-filter-category-$id'));
      expect(find.byKey(const Key('rd-works-categories')), findsNothing);
      await tester.tap(find.text('Filter'));
      await _settle(tester);
      expect(category('k'), findsOneWidget);
      expect(category('c'), findsNothing);
      expect(find.byKey(const Key('rd-works-categories-manage')), findsNothing);
      await tester.tap(category('k'));
      await tester.tapAt(const Offset(10, 10)); // closes the sheet
      await _settle(tester);
      expect(find.byKey(const Key('rd-works-category-chosen')), findsOneWidget);
      expect(find.text('Filter · 1'), findsOneWidget);

      // A chosen category is cleared when the Sammlung changes.
      await tester.tap(find.text('Einspielen · 1'));
      await _settle(tester);
      expect(row(6), findsOneWidget);
      expect(row(5), findsNothing);
      expect(find.byKey(const Key('rd-works-category-chosen')), findsNothing);
      await tester.tap(find.text('Filter'));
      await _settle(tester);
      expect(category('c'), findsOneWidget);
      expect(category('k'), findsNothing);
      await tester.tapAt(const Offset(10, 10)); // closes the sheet
      await _settle(tester);

      // The search covers every Sammlung the player sees, not the hidden one.
      await tester.enterText(find.byType(TextField), 'e');
      await _settle(tester);
      expect(row(5), findsOneWidget);
      expect(row(6), findsOneWidget);
      expect(row(7), findsNothing);
    });

    testWidgets('Sammlungen: leads find "Kategorien verwalten" in the filter', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(
        Role.admin,
        instrument: null,
        songs: [_ouverture, _ave.copyWith(collectionId: 1, categoryIds: const [])],
        collections: const [SongCollection(id: 1, name: 'Einspielen', prefix: 'E')],
      ));
      await _settle(tester);
      await tester.tap(find.text('Einspielen · 1'));
      await _settle(tester);
      await tester.tap(find.text('Filter'));
      await _settle(tester);
      expect(find.byKey(const Key('rd-works-filter-category-c')), findsNothing);
      expect(find.byKey(const Key('rd-works-categories-manage')), findsOneWidget);
    });

    testWidgets('lead: missing Noten, sort and filter, the + menu', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(Role.admin, instrument: null, counts: const {11: 2, 12: 1}));
      await _settle(tester);

      expect(find.text('Nach Stimme'), findsNothing);
      // "Aktuell" for leads too: without a group of their own the score.
      expect(find.text('Aktuell'), findsOneWidget);
      final cards = find.byKey(const Key('rd-works-current'));
      // Only a missing part is named on a card.
      expect(find.descendant(of: cards, matching: find.text('Partitur')), findsNothing);
      expect(find.descendant(of: cards, matching: find.text('Keine Partitur')), findsOneWidget);
      expect(find.text('ohne Noten'), findsOneWidget);
      // A single missing part is normal: no pill in the list.
      expect(find.text('Klarinette fehlt'), findsNothing);

      await tester.tap(find.text('Filter'));
      await _settle(tester);
      expect(find.text('Sortieren & Filtern'), findsOneWidget);
      expect(find.text('3 Werke anzeigen'), findsOneWidget);
      await tester.tap(find.widgetWithText(RdChoiceChip, 'Noten fehlen'));
      await tester.tap(find.text('Am längsten nicht gespielt'));
      await tester.pump();
      expect(find.text('2 Werke anzeigen'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rd-works-filter-show')));
      await _settle(tester);

      expect(find.text('Filter · 1'), findsOneWidget);
      // Has all its Noten: only its card in "Aktuell" is left.
      expect(find.byKey(const ValueKey('rd-work-5')), findsNothing);
      expect(find.text('Noch nie gespielt · Kirche'), findsNWidgets(2));
      // The sort can be removed above the list.
      await tester.tap(find.bySemanticsLabel('Sortierung „Am längsten nicht gespielt“ entfernen'));
      await _settle(tester);
      expect(find.text('Kirche'), findsNWidgets(3)); // chip and two rows
      // No loose "Verwalten" next to the chips any more.
      expect(find.byKey(const Key('rd-works-categories-manage')), findsNothing);

      await tester.tap(find.byType(FloatingActionButton));
      await _settle(tester);
      expect(find.text('Werkliste importieren'), findsOneWidget);
      expect(find.text('Aus anderer Gruppe übernehmen'), findsNothing); // no organisation
      await tester.tap(find.text('Neues Werk'));
      await _settle(tester);
      expect(find.text('page new'), findsOneWidget);
    });

    testWidgets('the + is there while loading and does not scale in afterwards', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(Role.admin));
      // First frame: the Werke are still loading.
      expect(find.text('Wird geladen …'), findsOneWidget);
      final fab = find.byKey(const Key('rd-works-fab'));
      expect(fab, findsOneWidget);
      expect(tester.widget<FloatingActionButton>(fab).onPressed, isNull);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('Wird geladen …'), findsNothing);
      expect(tester.widget<FloatingActionButton>(fab).onPressed, isNotNull);
      // No entrance animation of the Scaffold: every scale above it is full.
      final scales = tester.widgetList<ScaleTransition>(find.ancestor(of: fab, matching: find.byType(ScaleTransition)));
      for (final scale in scales) {
        expect(scale.scale.value, 1.0);
      }
    });

    testWidgets('the search is shared by every copy of the list (split view, back)', (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_worksApp(Role.player, twoLists: true));
      await _settle(tester);

      await tester.enterText(find.byType(TextField).first, 'mozart');
      await _settle(tester);
      expect(find.widgetWithText(TextField, 'mozart'), findsNWidgets(2));
      expect(find.text('Abendlied'), findsNothing);

      // Changed in the other copy: the first one follows (text and filter).
      await tester.enterText(find.byType(TextField).last, 'abend');
      await _settle(tester);
      expect(find.widgetWithText(TextField, 'abend'), findsNWidgets(2));
      expect(find.text('Abendlied'), findsNWidgets(2));
      expect(find.text('Ave verum corpus'), findsNothing);
    });

    testWidgets('a row opens the work', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(Role.player));
      await _settle(tester);
      await tester.ensureVisible(find.text('Abendlied'));
      await _settle(tester);
      await tester.tap(find.text('Abendlied'));
      await _settle(tester);
      expect(find.text('page work 7'), findsOneWidget);
    });

    testWidgets('empty split column: overview with counts, next plan, missing sheet music', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final planned = DateTime.now().add(const Duration(days: 3));
      final songs = [
        _ouverture.copyWith(lastSung: '2025-01-10T19:00:00Z'),
        _ave.copyWith(nextPlanned: planned.toIso8601String(), lastSung: '2024-05-01T19:00:00Z'),
        _abend.copyWith(lastSung: '2026-06-01T19:00:00Z'),
      ];
      await tester.pumpWidget(_worksApp(Role.admin, songs: songs, overview: true));
      await _settle(tester);

      expect(find.text('Überblick'), findsOneWidget);
      expect(_stat('3 Werke'), findsOneWidget);
      expect(_stat('2 mit Noten'), findsOneWidget);
      expect(_stat('1 ohne Noten'), findsOneWidget);
      expect(find.textContaining('ALS NÄCHSTES GEPLANT'), findsOneWidget);
      expect(find.text('NOCH OHNE NOTEN'), findsOneWidget);
      // Adding lives in the list's header only (one "+").
      expect(find.text('Werk hinzufügen'), findsNothing);
      // Ave is planned again: not "long ago"; the oldest comes first.
      expect(find.text('AM LÄNGSTEN NICHT DRAN'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('12  Festliche Ouvertüre')).dy,
        lessThan(tester.getTopLeft(find.text('3  Abendlied')).dy),
      );

      await tester.tap(find.text('41  Ave verum corpus').first);
      await _settle(tester);
      expect(find.text('page work 6'), findsOneWidget);
    });

    testWidgets('overview: Erneut versuchen reloads a failed songs load', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var calls = 0;
      final router = GoRouter(
        initialLocation: '/werke',
        routes: [GoRoute(path: '/werke', builder: (_, __) => const RdWorksOverviewPanel())],
      );
      await tester.pumpWidget(ProviderScope(
        overrides: [
          ..._common(Role.admin),
          // Kept alive like a cached source: its error stays until reset.
          songsProvider.overrideWith((ref) async {
            ref.keepAlive();
            if (calls++ == 0) throw Exception('offline');
            return [_ouverture, _ave, _abend];
          }),
          songsListDataProvider(null).overrideWith((ref) async => SongsListData(
                tenantId: 7,
                tenantType: 'orchestra',
                songs: await ref.watch(songsProvider.future),
                categories: const [],
                groups: _groups,
                groupCategories: const [],
                currentSongs: const [],
                additionalFields: const [],
              )),
        ],
        child: _material(router),
      ));
      await _settle(tester);
      expect(find.text('Erneut versuchen'), findsOneWidget);

      await tester.tap(find.text('Erneut versuchen'));
      await _settle(tester);
      expect(calls, 2);
      expect(_stat('3 Werke'), findsOneWidget);
    });

    testWidgets('overview for players: no missing sheet music, no add button', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_worksApp(Role.player, overview: true));
      await _settle(tester);
      expect(find.text('Überblick'), findsOneWidget);
      expect(find.text('NOCH OHNE NOTEN'), findsNothing);
      expect(find.text('Werk hinzufügen'), findsNothing);
    });
  });

  testWidgets('Meine Mappe: the own part for the next Termine or all Werke', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_worksApp(Role.player, folder: true));
    await _settle(tester);

    expect(find.text('Meine Noten'), findsOneWidget);
    expect(find.text('Klarinette'), findsOneWidget);
    expect(find.text('Als Nächstes · 2'), findsOneWidget);
    // Ave has no Klarinette part yet (in both Termine).
    expect(find.text('fehlt'), findsNWidgets(2));
    expect(find.byKey(const Key('rd-folder-open-all')), findsOneWidget);

    await tester.tap(find.text('Alle Werke · 1'));
    await _settle(tester);
    expect(find.text('Festliche Ouvertüre'), findsOneWidget);
    expect(find.text('Ave verum corpus'), findsNothing);
  });

  group('RdWorkPage', () {
    testWidgets('player: your part, recording, files, Alle Stimmen, about', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.player, song: _ouverture));
      await _settle(tester);

      expect(find.text('Nr. 12 · Konzert'), findsOneWidget);
      expect(find.text('Festliche Ouvertüre'), findsOneWidget);
      expect(find.text('D. Schostakowitsch'), findsOneWidget);
      expect(find.text('DEINE STIMME'), findsOneWidget);
      // On the card and in the list.
      expect(find.text('Klarinette'), findsNWidgets(2));
      expect(find.text('PDF · deine Stimme'), findsOneWidget);
      expect(find.text('Öffnen'), findsOneWidget);
      expect(find.textContaining('Aufnahme vom'), findsOneWidget);
      expect(find.text('Noten & Dateien · 4'), findsOneWidget);
      expect(find.text('Partitur'), findsOneWidget);
      // Other groups' parts sit behind "Alle Stimmen".
      expect(find.text('Alle Stimmen'), findsOneWidget);
      expect(find.text('Flöte'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Zuletzt gespielt'), 200);
      expect(find.text('Über das Werk'), findsOneWidget);
      expect(find.text('Als Nächstes'), findsOneWidget);
      expect(find.textContaining('Lea Berg'), findsOneWidget);
      // Players read only.
      expect(find.text('Bearbeiten'), findsNothing);
      expect(find.text('Hinzufügen'), findsNothing);
    });

    group('Zuletzt gespielt nachtragen', () {
      final pickOverrides = <Override>[
        planSongsProviderHistory.overrideWith((ref) async => [_ouverture, _ave]),
        conductorsProvider.overrideWith((ref) async => const []),
      ];

      testWidgets('leads without a Verlauf: the row opens "Datum nachtragen" with this Werk ticked', (tester) async {
        _phone(tester);
        await tester.pumpWidget(_workApp(Role.admin, song: _ouverture, instrument: 13, overrides: pickOverrides));
        await _settle(tester);
        await tester.ensureVisible(find.text('Zuletzt gespielt'));
        await _settle(tester);
        await tester.tap(find.text('Zuletzt gespielt'));
        await _settle(tester);
        expect(find.text('Datum nachtragen'), findsOneWidget);
        expect(find.text('1 Werk ausgewählt: Festliche Ouvertüre'), findsOneWidget);
        expect(find.text('Hinzufügen'), findsWidgets);
      });

      testWidgets('leads with a Verlauf: "Datum nachtragen" below the entries', (tester) async {
        _phone(tester);
        await tester.pumpWidget(_workApp(
          Role.admin,
          song: _ouverture,
          instrument: 13,
          history: const [SongHistory(songId: 5, date: '2026-10-20', conductorName: 'Lea Berg')],
          overrides: pickOverrides,
        ));
        await _settle(tester);
        await tester.ensureVisible(find.text('Zuletzt gespielt'));
        await _settle(tester);
        await tester.tap(find.text('Zuletzt gespielt'));
        await _settle(tester);
        expect(find.text('Verlauf'), findsOneWidget);
        await tester.ensureVisible(find.byKey(const ValueKey('rd-work-history-add')));
        await tester.tap(find.byKey(const ValueKey('rd-work-history-add')));
        await _settle(tester);
        expect(find.text('Verlauf'), findsNothing);
        expect(find.text('1 Werk ausgewählt: Festliche Ouvertüre'), findsOneWidget);
      });

      testWidgets('players cannot add a date', (tester) async {
        _phone(tester);
        await tester.pumpWidget(_workApp(Role.player, song: _ouverture, overrides: pickOverrides));
        await _settle(tester);
        await tester.ensureVisible(find.text('Zuletzt gespielt'));
        await _settle(tester);
        await tester.tap(find.text('Zuletzt gespielt'));
        await _settle(tester);
        expect(find.text('Datum nachtragen'), findsNothing);
      });
    });

    testWidgets('small phone with large text: Deine Stimme keeps its layout', (tester) async {
      tester.view.physicalSize = const Size(320, 852);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(_workApp(Role.player, song: _ouverture));
      await _settle(tester);

      // No overflow (the test would fail on one); the buttons sit below the
      // title instead of next to it.
      expect(find.text('DEINE STIMME'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Öffnen')).dy,
        greaterThan(tester.getBottomLeft(find.text('Klarinette').first).dy),
      );
    });

    testWidgets('recording is a row in the card on top, the bar at the bottom is the player', (tester) async {
      _phone(tester);
      final player = _FakePlayer();
      await tester.pumpWidget(_workApp(Role.player, song: _ouverture, player: player));
      await _settle(tester);

      await tester.tap(find.bySemanticsLabel('Abspielen'));
      await _settle(tester);
      expect(player.url, 'https://x/probe.mp3');
      expect(find.bySemanticsLabel('Anhalten'), findsOneWidget);
      expect(find.text('Läuft · 0:00 von 3:28'), findsOneWidget);
      // No second player on the page: progress and 0,8× are in the bar.
      expect(find.bySemanticsLabel('Langsamer abspielen'), findsNothing);
    });

    testWidgets('no part for my instrument: hint instead of the card', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.player, song: _ouverture, instrument: 99));
      await _settle(tester);
      expect(find.text('DEINE STIMME'), findsNothing);
      expect(find.text('Für deine Stimme gibt es noch keine Noten.'), findsOneWidget);
    });

    testWidgets('conductor (main group): the score on top, every file listed', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.admin, song: _ouverture, instrument: 13));
      await _settle(tester);
      expect(find.text('Für deine Stimme gibt es noch keine Noten.'), findsNothing);
      expect(find.text('DEINE STIMME'), findsNothing);
      expect(find.text('FÜR DIE LEITUNG'), findsOneWidget);
      expect(find.text('Öffnen'), findsOneWidget);
      // Editors see every file with its name, no "Alle Stimmen".
      expect(find.text('Partitur'), findsNWidgets(2));
      expect(find.text('floete.pdf'), findsOneWidget);
      expect(find.text('Alle Stimmen'), findsNothing);
      expect(find.text('Hinzufügen'), findsOneWidget);
    });

    testWidgets('Noten & Dateien folds by its heading, stays folded for the next Werk', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.admin, song: _ouverture, instrument: 13));
      await _settle(tester);
      expect(find.text('floete.pdf'), findsOneWidget);

      await tester.tap(find.text('Noten & Dateien · 4'));
      await _settle(tester);
      expect(find.text('floete.pdf'), findsNothing);
      // The count and "Hinzufügen" stay; the score card on top too.
      expect(find.text('Noten & Dateien · 4'), findsOneWidget);
      expect(find.text('Hinzufügen'), findsOneWidget);
      expect(find.text('FÜR DIE LEITUNG'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(rdWorkFilesCollapsedPrefsKey), isTrue);

      // A new page (another Werk) reads the stored choice.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_workApp(Role.admin, song: _ouverture, instrument: 13));
      await _settle(tester);
      expect(find.text('floete.pdf'), findsNothing);

      await tester.tap(find.text('Noten & Dateien · 4'));
      await _settle(tester);
      expect(find.text('floete.pdf'), findsOneWidget);
      expect(prefs.getBool(rdWorkFilesCollapsedPrefsKey), isFalse);
    });

    testWidgets('PDF and audio files under their own label, audio folds by its label', (tester) async {
      _phone(tester);
      final voices = _ouverture.copyWith(
        files: [
          ..._ouverture.files!,
          const SongFile(fileName: 'klar.mp3', fileType: 'audio/mpeg', url: 'https://x/klar.mp3', instrumentId: 11),
          const SongFile(fileName: 'floete.mp3', fileType: 'audio/mpeg', url: 'https://x/floete.mp3', instrumentId: 12),
        ],
      );
      await tester.pumpWidget(_workApp(Role.admin, song: voices, instrument: 13));
      await _settle(tester);
      expect(find.text('PDF-DATEIEN · 3'), findsOneWidget);
      expect(find.text('AUDIODATEIEN · 3'), findsOneWidget);
      // PDFs first, the audio files below their label.
      expect(
        tester.getTopLeft(find.text('klar.mp3')).dy,
        greaterThan(tester.getTopLeft(find.text('AUDIODATEIEN · 3')).dy),
      );
      expect(
        tester.getTopLeft(find.text('AUDIODATEIEN · 3')).dy,
        greaterThan(tester.getTopLeft(find.text('floete.pdf')).dy),
      );

      await tester.tap(find.text('AUDIODATEIEN · 3'));
      await _settle(tester);
      expect(find.text('klar.mp3'), findsNothing);
      expect(find.text('floete.pdf'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(rdWorkFileGroupsCollapsedPrefsKey), ['audio']);

      // The next Werk finds the audio files folded too.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_workApp(Role.admin, song: voices, instrument: 13));
      await _settle(tester);
      expect(find.text('klar.mp3'), findsNothing);
      await tester.tap(find.text('AUDIODATEIEN · 3'));
      await _settle(tester);
      expect(find.text('klar.mp3'), findsOneWidget);
      expect(prefs.getStringList(rdWorkFileGroupsCollapsedPrefsKey), isEmpty);
    });

    testWidgets('wide file table: a label row where PDF and audio files start', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final voices = _ouverture.copyWith(
        files: [
          ..._ouverture.files!,
          const SongFile(fileName: 'klar.mp3', fileType: 'audio/mpeg', url: 'https://x/klar.mp3', instrumentId: 11),
        ],
      );
      await tester.pumpWidget(_workApp(Role.admin, song: voices, instrument: 13));
      await _settle(tester);
      expect(find.byKey(const Key('rd-files-group-pdf')), findsOneWidget);
      expect(find.text('AUDIODATEIEN · 2'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('klar.mp3')).dy,
        greaterThan(tester.getTopLeft(find.text('partitur.pdf')).dy),
      );
    });

    testWidgets('only PDF files: one plain list without labels', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.admin, song: _abend, instrument: 13));
      await _settle(tester);
      expect(find.text('abend.pdf'), findsOneWidget);
      expect(find.textContaining('PDF-DATEIEN'), findsNothing);
    });

    testWidgets('members fold Noten & Dateien too', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.player, song: _ouverture));
      await _settle(tester);
      expect(find.text('Alle Stimmen'), findsOneWidget);
      await tester.tap(find.text('Noten & Dateien · 4'));
      await _settle(tester);
      expect(find.text('Alle Stimmen'), findsNothing);
      // Deine Stimme on top stays.
      expect(find.text('DEINE STIMME'), findsOneWidget);
    });

    testWidgets('conductor without a score: all parts on top', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.admin, song: _abend, instrument: 13));
      await _settle(tester);
      expect(find.text('Für deine Stimme gibt es noch keine Noten.'), findsNothing);
      expect(find.text('ALLE STIMMEN'), findsOneWidget);
      expect(find.text('1 Datei'), findsOneWidget);

      await tester.tap(find.text('Öffnen'));
      await _settle(tester);
      expect(find.text('Alle Stimmen'), findsOneWidget);
    });

    testWidgets('no own person entry: like a conductor', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.admin, song: _ouverture, instrument: null));
      await _settle(tester);
      expect(find.text('Für deine Stimme gibt es noch keine Noten.'), findsNothing);
      expect(find.text('FÜR DIE LEITUNG'), findsOneWidget);
    });

    testWidgets('share button at the top: Link zum Werk teilen opens the share sheet', (tester) async {
      _phone(tester);
      final calls = _mockShare(tester);
      await tester.pumpWidget(_workApp(Role.player, song: _ouverture));
      await _settle(tester);

      await tester.tap(find.bySemanticsLabel('Mehr zum Werk'));
      await _settle(tester);
      // Players get no Gruppen-PDFs; the link is no longer in the "•••".
      expect(find.text('PDFs je Instrument drucken'), findsNothing);
      expect(find.text('Link zum Werk teilen'), findsNothing);
      expect(find.text('Alle Dateien herunterladen'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await _settle(tester);

      _Tracking.events.clear();
      await tester.tap(find.bySemanticsLabel('Link zum Werk teilen'));
      await _settle(tester);
      expect(calls.single.method, 'share');
      // Counted like the old song page's "Link kopieren".
      expect(_Tracking.events, [TrackingEvent.songShared]);
      final args = Map<String, dynamic>.from(calls.single.arguments as Map);
      expect(args['text'], '🎼 Festliche Ouvertüre · D. Schostakowitsch\n${SongUtils.shareLink('abc', 5)}');
      expect(args['subject'], 'Festliche Ouvertüre · D. Schostakowitsch');
      expect(find.text('Link kopiert'), findsNothing);
    });

    testWidgets('without a share sheet the link is copied', (tester) async {
      _phone(tester);
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => null);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await tester.pumpWidget(_workApp(Role.player, song: _ouverture));
      await _settle(tester);

      await tester.tap(find.bySemanticsLabel('Link zum Werk teilen'));
      await _settle(tester);
      expect(copied, SongUtils.shareLink('abc', 5));
    });

    testWidgets('••• of your part: Teilen sends the file itself; players cannot change it', (tester) async {
      _phone(tester);
      final calls = _mockShare(tester);
      final temp = Directory.systemTemp.createTempSync('rd_share');
      addTearDown(() => temp.deleteSync(recursive: true));
      const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathChannel, (call) async => temp.path);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathChannel, null));
      final files = _BytesFiles(Uint8List.fromList([1, 2, 3]));
      await tester.pumpWidget(_workApp(
        Role.player,
        song: _ouverture,
        overrides: [songFileServiceProvider.overrideWithValue(files)],
      ));
      await _settle(tester);

      await tester.tap(find.byTooltip('Mehr zu Klarinette').first);
      await _settle(tester);
      expect(find.text('Herunterladen'), findsOneWidget);
      expect(find.text('Drucken'), findsOneWidget);
      expect(find.text('Stimme ändern'), findsNothing);
      expect(find.text('Löschen'), findsNothing);
      await tester.tap(find.text('Teilen'));
      for (var i = 0; i < 20 && calls.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      }
      await _settle(tester);
      expect(files.downloads, ['https://x/klar.pdf']);
      expect(calls.single.method, 'shareFiles');
      final args = Map<String, dynamic>.from(calls.single.arguments as Map);
      expect(args['subject'], 'Festliche Ouvertüre · Klarinette');
      expect((args['paths'] as List).single, endsWith('klar.pdf'));
      expect(args['mimeTypes'], ['application/pdf']);
    });

    testWidgets('Alle Stimmen: a part that cannot be downloaded shares its link', (tester) async {
      _phone(tester);
      final calls = _mockShare(tester);
      await tester.pumpWidget(_workApp(
        Role.player,
        song: _ouverture,
        overrides: [songFileServiceProvider.overrideWithValue(_BytesFiles(null))],
      ));
      await _settle(tester);

      await tester.tap(find.text('Alle Stimmen'));
      await _settle(tester);
      await tester.tap(find.byTooltip('Mehr zu Flöte'));
      await _settle(tester);
      await tester.tap(find.text('Teilen'));
      await _settle(tester);
      expect(calls.single.method, 'share');
      final args = Map<String, dynamic>.from(calls.single.arguments as Map);
      expect(args['text'], 'Festliche Ouvertüre · Flöte\nhttps://x/floete.pdf');
    });

    testWidgets('sheet closed during the download: no share sheet', (tester) async {
      _phone(tester);
      final calls = _mockShare(tester);
      final temp = Directory.systemTemp.createTempSync('rd_share');
      addTearDown(() => temp.deleteSync(recursive: true));
      const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathChannel, (call) async => temp.path);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathChannel, null));
      final gate = Completer<void>();
      final files = _BytesFiles(Uint8List.fromList([1, 2, 3]), gate: gate);
      await tester.pumpWidget(_workApp(
        Role.player,
        song: _ouverture,
        overrides: [songFileServiceProvider.overrideWithValue(files)],
      ));
      await _settle(tester);

      await tester.tap(find.text('Alle Stimmen'));
      await _settle(tester);
      await tester.tap(find.byTooltip('Mehr zu Flöte'));
      await _settle(tester);
      // Real async: the share sheet writes the file to the temp folder.
      await tester.runAsync(() async {
        await tester.tap(find.text('Teilen'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      expect(files.downloads, ['https://x/floete.pdf']);
      Navigator.of(tester.element(find.byTooltip('Mehr zu Flöte'))).pop();
      await _settle(tester);
      expect(find.byTooltip('Mehr zu Flöte'), findsNothing);

      await tester.runAsync(() async {
        gate.complete();
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await _settle(tester);
      expect(calls, isEmpty);
    });

    testWidgets('admin: Gruppen-PDFs drucken in ••• asks for the copies', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(
        Role.admin,
        song: _ouverture,
        overrides: [playerCountByInstrumentProvider.overrideWith((ref) async => {11: 4, 12: 2})],
      ));
      await _settle(tester);
      await tester.tap(find.bySemanticsLabel('Mehr zum Werk'));
      await _settle(tester);
      await tester.tap(find.text('PDFs je Instrument drucken'));
      await _settle(tester);
      expect(find.text('Druckoptionen'), findsOneWidget);
      expect(find.text('Wie viele Ausdrucke pro Gruppe?'), findsOneWidget);
    });

    testWidgets('admin: "Dateien wiederherstellen" only while something can be brought back', (tester) async {
      _phone(tester);
      final removed = RemovedSongFile(
        file: {'fileName': 'horn.pdf', 'fileType': 'application/pdf', 'url': 'u/horn', 'instrumentId': 11},
        removedAt: DateTime.now().toUtc().subtract(const Duration(days: 4)),
        reason: RemovedFileReason.deleted,
      );
      await tester.pumpWidget(_workApp(
        Role.admin,
        song: _ouverture,
        overrides: [rdRemovedFilesProvider(5).overrideWith((ref) async => [removed])],
      ));
      await _settle(tester);
      await tester.tap(find.bySemanticsLabel('Mehr zum Werk'));
      await _settle(tester);
      expect(find.text('1 ersetzt oder gelöscht'), findsOneWidget);
      await tester.tap(find.text('Dateien wiederherstellen'));
      await _settle(tester);
      expect(find.text('Ersetzt oder gelöscht'), findsOneWidget);
      await tester.tap(find.text('horn.pdf'));
      await _settle(tester);
      expect(find.text('Gelöscht am ${rdRemovedWhen(l10nWithoutContext, removed.removedAt, DateTime.now())} · noch 26 Tage'), findsOneWidget);
      expect(find.text('Wiederherstellen'), findsOneWidget);
    });

    testWidgets('admin on the phone: delete a file with Rückgängig', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.admin, song: _ouverture));
      await _settle(tester);

      await tester.tap(find.byTooltip('Mehr zu Flöte'));
      await _settle(tester);
      expect(find.text('Stimme ändern'), findsOneWidget);
      await tester.tap(find.text('Löschen'));
      await _settle(tester);
      expect(find.text('floete.pdf'), findsNothing);
      expect(find.text('„floete.pdf“ gelöscht'), findsOneWidget);

      await tester.tap(find.text('Rückgängig'));
      await _settle(tester);
      expect(find.text('floete.pdf'), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
    });

    testWidgets('admin: deleting in Alle Stimmen closes the sheet, Rückgängig is reachable', (tester) async {
      _phone(tester);
      final noScore = _ouverture.copyWith(files: [for (final f in _ouverture.files!) if (f.note != 'Partitur') f]);
      await tester.pumpWidget(_workApp(Role.admin, song: noScore, instrument: null));
      await _settle(tester);

      await tester.tap(find.text('Öffnen'));
      await _settle(tester);
      await tester.tap(find.byTooltip('Mehr zu Flöte').last);
      await _settle(tester);
      await tester.tap(find.text('Löschen'));
      await _settle(tester);
      expect(find.text('Alle Stimmen'), findsNothing); // sheet closed
      await tester.tap(find.text('Rückgängig'));
      await _settle(tester);
      expect(find.text('floete.pdf'), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
    });

    testWidgets('member: two files of the same part keep their names, both recordings as rows', (
      tester,
    ) async {
      _phone(tester);
      final twins = _ouverture.copyWith(
        files: [
          ..._ouverture.files!,
          const SongFile(fileName: 'klar_2.pdf', fileType: _pdf, url: 'https://x/klar_2.pdf', instrumentId: 11),
          const SongFile(fileName: 'klar.mp3', fileType: 'audio/mpeg', url: 'https://x/klar.mp3', instrumentId: 11),
        ],
      );
      final player = _FakePlayer();
      await tester.pumpWidget(_workApp(Role.player, song: twins, player: player));
      await _settle(tester);

      expect(find.text('klar.pdf · deine Stimme'), findsOneWidget);
      expect(find.text('klar_2.pdf · deine Stimme'), findsOneWidget);

      expect(find.bySemanticsLabel('Abspielen'), findsNWidgets(2));
    });

    testWidgets('admin: missing parts and the Besetzung from the Noten', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(
        Role.admin,
        song: _abend,
        overrides: [missingGroupsPlayerCountsProvider.overrideWithValue({11: 2, 12: 1})],
      ));
      await _settle(tester);
      // Calm neutral info pill under "Noten & Dateien", without upload CTA.
      expect(find.text('Keine Noten: Klarinette'), findsOneWidget);
      expect(find.text('Klarinette fehlt noch'), findsNothing);
      expect(find.text('Klarinette fehlt'), findsNothing);
      expect(find.text('Hochladen'), findsNothing);
      await tester.scrollUntilVisible(find.text('Besetzung'), 200);
      expect(find.text('1 Instrument · aus den Noten: Flöte'), findsOneWidget);
    });

    testWidgets('admin: multiple missing parts are shown directly without expand toggle', (tester) async {
      final groups5 = [
        TestFactories.createGroup(id: 11, name: 'Flöte'),
        TestFactories.createGroup(id: 12, name: 'Harfe'),
        TestFactories.createGroup(id: 14, name: 'Oboe'),
        TestFactories.createGroup(id: 15, name: 'Fagott'),
        TestFactories.createGroup(id: 16, name: 'Pauke'),
      ];
      final songWithFlute = _abend.copyWith(
        files: const [SongFile(fileName: 'floete.pdf', fileType: _pdf, url: 'https://x/floete.pdf', instrumentId: 11)],
      );

      _phone(tester);
      await tester.pumpWidget(_workApp(
        Role.admin,
        song: songWithFlute,
        overrides: [
          groupsProvider.overrideWith((ref) async => groups5),
          missingGroupsPlayerCountsProvider.overrideWithValue({11: 2, 12: 1, 14: 1}),
        ],
      ));
      await _settle(tester);

      expect(find.text('Keine Noten: Harfe, Oboe'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);

      // 4 missing parts: all shown directly without chevron or "+2".
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_workApp(
        Role.admin,
        song: songWithFlute,
        overrides: [
          groupsProvider.overrideWith((ref) async => groups5),
          missingGroupsPlayerCountsProvider.overrideWithValue({11: 2, 12: 1, 14: 1, 15: 1, 16: 1}),
        ],
      ));
      await _settle(tester);

      expect(find.text('Keine Noten: Harfe, Oboe, Fagott, Pauke'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
    });

    testWidgets('admin: file selection keeps missing pill visible, uses new bar, and clears after share', (tester) async {
      final shares = _mockShare(tester);
      final temp = Directory.systemTemp.createTempSync('rd_share_sel');
      addTearDown(() => temp.deleteSync(recursive: true));
      const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathChannel, (call) async => temp.path);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathChannel, null));
      final files = _BytesFiles(Uint8List.fromList([1, 2, 3]));
      _phone(tester);
      await tester.pumpWidget(_workApp(
        Role.admin,
        song: _abend,
        overrides: [
          missingGroupsPlayerCountsProvider.overrideWithValue({11: 2, 12: 1}),
          songFileServiceProvider.overrideWithValue(files),
        ],
      ));
      await _settle(tester);

      expect(find.text('Keine Noten: Klarinette'), findsOneWidget);

      await tester.longPress(find.text('abend.pdf'));
      await _settle(tester);

      // Missing-parts pill stays visible in place (no layout jump).
      expect(find.text('Keine Noten: Klarinette'), findsOneWidget);
      expect(find.byKey(const Key('rd-work-files-bar')), findsOneWidget);
      expect(find.text('1 ausgewählt'), findsOneWidget);
      expect(find.byTooltip('Abbrechen'), findsOneWidget);
      expect(find.byTooltip('Löschen'), findsOneWidget);
      expect(find.text('Teilen'), findsOneWidget);

      // Close icon ends selection.
      await tester.tap(find.byTooltip('Abbrechen'));
      await _settle(tester);
      expect(find.byKey(const Key('rd-work-files-bar')), findsNothing);

      // Selecting again and sharing automatically resets selection.
      await tester.longPress(find.text('abend.pdf'));
      await _settle(tester);
      await tester.tap(find.descendant(
        of: find.byKey(const Key('rd-work-files-bar')),
        matching: find.text('Teilen'),
      ));
      for (var i = 0; i < 20 && shares.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      }
      await _settle(tester);

      expect(shares, isNotEmpty);
      expect(find.byKey(const Key('rd-work-files-bar')), findsNothing);
    });

    testWidgets('admin: file row height and text x-position stay static in selection mode', (tester) async {
      final longNamesSong = _abend.copyWith(
        files: const [
          SongFile(
            fileName: 'Slava Iskupitelu bearbeitet - Full Score.pdf',
            fileType: _pdf,
            url: 'https://x/full.pdf',
            instrumentId: 12,
          ),
          SongFile(
            fileName: 'Slava.sib',
            fileType: 'application/octet-stream',
            url: 'https://x/slava.sib',
            note: 'Sibelius',
          ),
        ],
      );

      _phone(tester);
      await tester.pumpWidget(_workApp(Role.admin, song: longNamesSong));
      await _settle(tester);

      final pdfText = find.text('Slava Iskupitelu bearbeitet - Full Score.pdf');
      final sibText = find.text('Slava.sib');
      final pdfRow = find.ancestor(of: pdfText, matching: find.byType(RdListRow));
      final sibRow = find.ancestor(of: sibText, matching: find.byType(RdListRow));

      final pdfRowBefore = tester.getRect(pdfRow);
      final sibRowBefore = tester.getRect(sibRow);
      final pdfTextBefore = tester.getRect(pdfText);
      final sibTextBefore = tester.getRect(sibText);

      await tester.longPress(sibText);
      await _settle(tester);

      final pdfRowAfter = tester.getRect(pdfRow);
      final sibRowAfter = tester.getRect(sibRow);
      final pdfTextAfter = tester.getRect(pdfText);
      final sibTextAfter = tester.getRect(sibText);

      expect(pdfRowAfter.top, pdfRowBefore.top);
      expect(pdfRowAfter.height, pdfRowBefore.height);
      expect(sibRowAfter.top, sibRowBefore.top);
      expect(sibRowAfter.height, sibRowBefore.height);
      expect(pdfTextAfter.left, pdfTextBefore.left);
      expect(pdfTextAfter.top, pdfTextBefore.top);
      expect(sibTextAfter.left, sibTextBefore.left);
      expect(sibTextAfter.top, sibTextBefore.top);

      // Unticking the last file auto-exits selection mode with zero layout shift.
      await tester.tap(sibText);
      await _settle(tester);

      expect(find.byKey(const Key('rd-work-files-bar')), findsNothing);
      expect(tester.getRect(pdfRow), pdfRowBefore);
      expect(tester.getRect(sibRow), sibRowBefore);
      expect(tester.getRect(pdfText), pdfTextBefore);
      expect(tester.getRect(sibText), sibTextBefore);
    });

    testWidgets('admin: Bearbeiten opens "Werk bearbeiten"', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.admin, song: _ouverture));
      await _settle(tester);
      await tester.tap(find.text('Bearbeiten'));
      await _settle(tester);
      expect(find.text('page edit 5'), findsOneWidget);
    });

    testWidgets('a work without files: members read so, editors can add', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.player, song: _ave));
      await _settle(tester);
      expect(find.text('Zu diesem Werk gibt es noch keine Noten.'), findsOneWidget);
      expect(find.text('Alle Stimmen'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_workApp(Role.admin, song: _ave));
      await _settle(tester);
      expect(find.text('Noten hinzufügen'), findsOneWidget);
      expect(find.text('Dateien wählen'), findsOneWidget);
    });

    testWidgets('unknown work shows a hint', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_workApp(Role.player));
      await _settle(tester);
      expect(find.text('Dieses Werk gibt es hier nicht mehr.'), findsOneWidget);
    });
  });

  group('Werke of another group', () {
    // Group 7 shows the Werke of group 9 (Werk-Synchronisierung).
    List<Override> shared({int? roleThere}) => [
      songTenantSettingsProvider.overrideWith((ref) async => const SongTenantSettings(songSourceTenantId: 9)),
      rdSharedLibraryNameProvider.overrideWith((ref) async => 'Hauptchor'),
      userTenantsProvider.overrideWith(
        (ref) async => [if (roleThere != null) TestFactories.createTenant(id: 9).copyWith(role: roleThere)],
      ),
    ];

    testWidgets('a lead without a lead role there gets the note and no "+"', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(Role.admin, instrument: null, overrides: shared(roleThere: Role.player.value)));
      await _settle(tester);

      expect(
        find.text('Diese Gruppe nutzt die Werke von „Hauptchor“. Ändern kann sie nur die Leitung dort.'),
        findsOneWidget,
      );
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('a lead of both groups keeps "+", members only read whose Werke they are', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(Role.admin, instrument: null, overrides: shared(roleThere: Role.responsible.value)));
      await _settle(tester);

      expect(find.text('Diese Gruppe nutzt die Werke von „Hauptchor“. Änderungen gelten auch dort.'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);

      await tester.pumpWidget(_worksApp(Role.player, overrides: shared()));
      await _settle(tester);
      expect(find.text('Diese Gruppe nutzt die Werke von „Hauptchor“.'), findsOneWidget);
    });

    testWidgets('own Werke: no note', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_worksApp(Role.admin, instrument: null));
      await _settle(tester);

      expect(find.byKey(const Key('rd-works-shared-note')), findsNothing);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });
  });

  group('security (source)', () {
    test('no direct Supabase access in the new pages', () {
      for (final path in [
        'lib/features/songs/presentation/pages/works_page.dart',
        'lib/features/songs/presentation/pages/work_page.dart',
      ]) {
        final src = readDartLibrary(path);
        expect(src, isNot(contains('supabase')), reason: path);
        expect(src, isNot(contains('.from(')), reason: path);
      }
    });

    test('router: Werke routes', () {
      final router = readDartLibrary('lib/core/router/app_router.dart');
      expect(router, contains("name: 'redesignWorks'"));
      expect(router, contains("name: 'redesignWork'"));
    });
  });
}
