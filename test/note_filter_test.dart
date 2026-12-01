import 'package:flutter_test/flutter_test.dart';
import 'package:tito_notes_firebase/note_filter.dart';
import 'package:tito_notes_firebase/note_model.dart';

Note n(String id, String title,
        {String body = '', bool pinned = false, int at = 0}) =>
    Note(
        noteid: id,
        title: title,
        notes: body,
        date: '2024-01-01',
        pinned: pinned,
        updatedAt: at);

void main() {
  final notes = [
    n('a', 'Groceries', body: 'milk and eggs', at: 1),
    n('b', 'Work', body: 'Send report', at: 3),
    n('c', 'Ideas', pinned: true, at: 2),
  ];

  test('pinned first, then newest', () {
    expect(filterAndSortNotes(notes, '').map((e) => e.noteid), ['c', 'b', 'a']);
  });

  test('search matches title and body case-insensitively', () {
    expect(filterAndSortNotes(notes, 'REPORT').map((e) => e.noteid), ['b']);
    expect(filterAndSortNotes(notes, ' gro ').map((e) => e.noteid), ['a']);
    expect(filterAndSortNotes(notes, 'zzz'), isEmpty);
  });

  test('does not mutate the input list', () {
    filterAndSortNotes(notes, '');
    expect(notes.first.noteid, 'a');
  });
}
