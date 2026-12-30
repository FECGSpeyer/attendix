import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/songs/data/song_search_index.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const songs = [
    Song(id: 1, number: 1, name: 'Ode an die Freude', composer: 'Beethoven'),
    Song(id: 2, prefix: 'P', number: 3, name: 'Restwert'),
    Song(id: 3, name: 'Ohne Nummer'),
  ];

  test('leere Suche liefert alle Werke in Reihenfolge', () {
    expect(SongSearchIndex(songs).filter('  '), same(songs));
  });

  test('sucht in Präfix, Nummer, Name und Komponist ohne Groß/klein', () {
    final index = SongSearchIndex(songs);
    expect(index.filter('BEETH').map((s) => s.id), [1]);
    expect(index.filter('p3').map((s) => s.id), [2]);
    expect(index.filter('o').map((s) => s.id), [1, 3]);
    expect(index.filter('xyz'), isEmpty);
  });

  test('Titel im Picker', () {
    expect(songPickerTitle(songs[1]), 'P3 Restwert');
    expect(songPickerTitle(songs[2]), 'Ohne Nummer');
  });
}
