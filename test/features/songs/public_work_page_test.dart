import 'dart:io';

import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/logic/words.dart';
import 'package:attendix/core/providers/appearance_providers.dart';
import 'package:attendix/core/providers/debug_providers.dart';
import 'package:attendix/core/providers/group_providers.dart';
import 'package:attendix/core/providers/organisation_providers.dart';
import 'package:attendix/core/providers/player_providers.dart';
import 'package:attendix/core/providers/self_service_providers.dart';
import 'package:attendix/core/providers/song_providers.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/router/app_routes.dart';
import 'package:attendix/core/theme/app_palette.dart';
import 'package:attendix/core/theme/design_theme.dart';
import 'package:attendix/data/models/instrument/instrument.dart';
import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/songs/data/providers/shared_library.dart';
import 'package:attendix/features/songs/data/works_logic.dart';
import 'package:attendix/features/songs/presentation/pages/work_page.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:attendix/shared/widgets/audio_player/audio_player_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('RdPublicWorkPage', () {
    testWidgets('shows the shared Werk read-only, like a member sees it', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app());
      await _settle(tester);

      expect(find.text('Nr. 12 · Konzert'), findsOneWidget);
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
    });

    testWidgets('Besetzung of a Werk without Noten comes from its instruments', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(song: _work.copyWith(files: const [], instrumentIds: const [11, 13])));
      await _settle(tester);

      final row = find.byKey(const Key('rd-work-instrumentation'));
      expect(row, findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('Violine, Trompete')), findsOneWidget);
    });

    testWidgets('a malformed link says "Link ungültig" without asking the database', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(location: '/kein-link/5'));
      await _settle(tester);

      expect(find.byKey(const Key('rd-public-work-invalid')), findsOneWidget);
      expect(find.text(lookupAppLocalizations(const Locale('de')).songsInvalidShareLink), findsOneWidget);
      expect(find.text('Festliche Ouvertüre'), findsNothing);
    });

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

    testWidgets('"Werke" leads back to the public Werkliste of the link', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app());
      await _settle(tester);

      await tester.tap(find.text('Werke'));
      await _settle(tester);
      expect(find.text('page list $_sharing'), findsOneWidget);
    });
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
    });

    test('another group, no sharing id or no Werke tab: the public page', () {
      expect(target('11111111-2222-3333-4444-555555555555', Role.admin), isNull);
      expect(target(null, Role.admin), isNull);
      expect(target('', Role.admin), isNull);
      // Same as the database: the id must match exactly.
      expect(target(_sharing.toUpperCase(), Role.admin), isNull);
      expect(target(_sharing, Role.parent), isNull);
      expect(target(_sharing, Role.player, songId: 'x'), isNull);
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
