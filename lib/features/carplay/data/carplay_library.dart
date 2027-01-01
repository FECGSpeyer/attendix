import '../../../core/utils/attendance_songs.dart';
import '../../../core/utils/event_list_utils.dart';
import '../../../data/models/song/song.dart';
import '../../../data/models/tenant/tenant.dart';
import '../../attendance/data/event_details_logic.dart' show rdRecordingOf;

/// CARPLAY_AUDIO: what the CarPlay audio app shows (practice recordings by
/// Werk and for the next Termin). Pure data, built in Dart and rendered by
/// the native CarPlaySceneDelegate (ios/Runner/AppDelegate.swift) with the
/// standard list and Now Playing templates.

/// Sections that can be played (argument `section` of the `play` call).
const carPlaySectionNext = 'next';
const carPlaySectionWorks = 'works';

/// One playable entry: the recording of a Werk.
class CarPlayTrack {
  const CarPlayTrack({
    required this.songId,
    required this.title,
    required this.fileName,
    required this.url,
    this.subtitle,
  });

  final int songId;

  /// "12 Name" (number with prefix, then the name).
  final String title;
  final String? subtitle;
  final String fileName;
  final String url;
}

/// The recording of [song] as a track, or null when it has none
/// (file category "Aufnahme" with an audio file, like "Aufnahme anhören").
CarPlayTrack? carPlayTrackOf(Song song) {
  final id = song.id;
  final file = rdRecordingOf(song);
  if (id == null || file == null || file.url.isEmpty) return null;
  final title = '${song.fullNumber} ${song.name}'.trim();
  final composer = song.composer?.trim();
  return CarPlayTrack(
    songId: id,
    title: title,
    subtitle: (composer == null || composer.isEmpty) ? null : composer,
    fileName: file.fileName,
    url: file.url,
  );
}

/// All Werke of the group with a recording, in the order of the Werke list.
List<CarPlayTrack> carPlayWorks(List<Song> songs) =>
    songs.map(carPlayTrackOf).whereType<CarPlayTrack>().toList();

/// The Werke of one Termin (in the order they were selected) that have a
/// recording.
List<CarPlayTrack> carPlayTracksOf(List<AttendanceSong> songs) =>
    songs.map((e) => carPlayTrackOf(e.song)).whereType<CarPlayTrack>().toList();

/// The next Termin with at least one recording.
class CarPlayNextEvent {
  const CarPlayNextEvent({
    required this.title,
    required this.date,
    required this.tracks,
  });

  final String title;

  /// Raw Termin date (ISO), shown as "Fr., 3.1.2027".
  final String date;
  final List<CarPlayTrack> tracks;

  String get header => EventListUtils.meta([EventListUtils.readableDate(date), title]);
}

/// A group the person belongs to (tab "Gruppen").
class CarPlayGroup {
  const CarPlayGroup({required this.id, required this.name, required this.current});

  final int id;
  final String name;
  final bool current;
}

/// Display name of a group (long name, else short name).
String carPlayGroupName(Tenant tenant) {
  final long = tenant.longName.trim();
  return long.isNotEmpty ? long : tenant.shortName.trim();
}

/// Texts of the CarPlay app (translated in Dart, see lib/l10n/fragments/carplay.json).
class CarPlayTexts {
  const CarPlayTexts({
    required this.next,
    required this.works,
    required this.groups,
    required this.noNext,
    required this.noWorks,
    required this.chooseGroup,
    required this.signIn,
    required this.currentGroup,
  });

  final String next;
  final String works;
  final String groups;
  final String noNext;
  final String noWorks;
  final String chooseGroup;
  final String signIn;
  final String currentGroup;
}

/// Everything CarPlay shows at one moment.
class CarPlayLibrary {
  const CarPlayLibrary({
    required this.signedIn,
    required this.texts,
    this.groupName,
    this.next,
    this.works = const [],
    this.groups = const [],
  });

  final bool signedIn;
  final CarPlayTexts texts;

  /// Name of the group shown, null while none is chosen.
  final String? groupName;
  final CarPlayNextEvent? next;
  final List<CarPlayTrack> works;
  final List<CarPlayGroup> groups;

  /// Tracks of a playable section, empty for an unknown one.
  List<CarPlayTrack> tracksOf(String section) => switch (section) {
        carPlaySectionNext => next?.tracks ?? const [],
        carPlaySectionWorks => works,
        _ => const [],
      };

  /// The tabs for the native side: `{tabs: [{id, title, icon, header?,
  /// empty, items: [{title, subtitle?, action, args}]}]}`. The native code
  /// only renders this; every decision (which tabs, which texts) is here.
  Map<String, Object?> toChannel() {
    if (!signedIn) {
      return {
        'tabs': [_tab('works', texts.works, 'music.note.list', empty: texts.signIn, items: const [])],
      };
    }
    final hasGroup = groupName != null;
    return {
      'tabs': [
        _tab(
          carPlaySectionNext,
          texts.next,
          'calendar',
          header: next?.header,
          empty: hasGroup ? texts.noNext : texts.chooseGroup,
          items: [
            for (final (i, t) in (next?.tracks ?? const <CarPlayTrack>[]).indexed)
              _playItem(carPlaySectionNext, i, t),
          ],
        ),
        _tab(
          carPlaySectionWorks,
          texts.works,
          'music.note.list',
          header: groupName,
          empty: hasGroup ? texts.noWorks : texts.chooseGroup,
          items: [for (final (i, t) in works.indexed) _playItem(carPlaySectionWorks, i, t)],
        ),
        // Only for people in several groups (or none chosen yet).
        if (groups.length > 1 || (!hasGroup && groups.isNotEmpty))
          _tab(
            'groups',
            texts.groups,
            'person.3',
            empty: texts.chooseGroup,
            items: [
              for (final g in groups)
                {
                  'title': g.name,
                  if (g.current) 'subtitle': texts.currentGroup,
                  'action': 'selectGroup',
                  'args': {'tenantId': g.id},
                },
            ],
          ),
      ],
    };
  }

  static Map<String, Object?> _playItem(String section, int index, CarPlayTrack track) => {
        'title': track.title,
        if (track.subtitle != null) 'subtitle': track.subtitle,
        'action': 'play',
        'args': {'section': section, 'index': index},
      };

  static Map<String, Object?> _tab(
    String id,
    String title,
    String icon, {
    String? header,
    required String empty,
    required List<Map<String, Object?>> items,
  }) =>
      {
        'id': id,
        'title': title,
        'icon': icon,
        if (header != null && header.isNotEmpty) 'header': header,
        'empty': empty,
        'items': items,
      };
}
