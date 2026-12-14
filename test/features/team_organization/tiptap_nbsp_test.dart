import 'package:attendix/features/team_organization/tiptap_delta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Protocols from the Ionic editor contain many non-breaking spaces; Flutter
  // cannot wrap there and broke lines mid-word ("Pro / ben").
  final doc = {
    'type': 'doc',
    'content': [
      {
        'type': 'bulletList',
        'content': [
          {
            'type': 'listItem',
            'content': [
              {
                'type': 'paragraph',
                'content': [
                  {'type': 'text', 'text': 'Mittwochs finden keine solcher Proben statt.'},
                ],
              },
            ],
          },
        ],
      },
    ],
  };

  test('editor text has no non-breaking spaces', () {
    final text = tiptapToDelta(doc).ops.map((o) => o['insert']).whereType<String>().join();
    expect(text, contains('Mittwochs finden keine solcher Proben statt.'));
    expect(text, isNot(contains(' ')));
  });

  test('PDF lines have no non-breaking spaces', () {
    final lines = docToLines(doc);
    expect(lines.single.text, 'Mittwochs finden keine solcher Proben statt.');
  });
}
