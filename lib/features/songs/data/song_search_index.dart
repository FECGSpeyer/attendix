import '../../../data/models/song/song.dart';

/// Label of a Werk in the pickers: prefix + number, then the name
/// ("P3 Ode an die Freude").
String songPickerTitle(Song s) => '${s.prefix ?? ''}${s.number ?? ''} ${s.name}'.trim();

/// Search over a (long) Werke list for the pickers: the lower-case search
/// text of every Werk is built once per list, not again for every Werk on
/// every keystroke. With some thousand Werke this keeps typing smooth.
class SongSearchIndex {
  SongSearchIndex(this.songs)
    : _keys = [for (final s in songs) '${s.prefix ?? ''}${s.number ?? ''} ${s.name} ${s.composer ?? ''}'.toLowerCase()];

  /// The Werke in their original order.
  final List<Song> songs;
  final List<String> _keys;

  /// The Werke whose title or composer contains [query] (case ignored), in
  /// list order; all of them for an empty query.
  List<Song> filter(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return songs;
    return [
      for (var i = 0; i < songs.length; i++)
        if (_keys[i].contains(q)) songs[i],
    ];
  }
}
