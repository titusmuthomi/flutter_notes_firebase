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

  group('views, tags and trash', () {
    final all = [
      const Note(
          noteid: '1', title: 'A', notes: '', date: '', tags: ['work']),
      const Note(
          noteid: '2', title: 'B', notes: '', date: '', archived: true),
      const Note(
          noteid: '3',
          title: 'C',
          notes: '',
          date: '',
          tags: ['work', 'home'],
          deletedAt: 100),
    ];

    test('views partition the notes', () {
      expect(filterAndSortNotes(all, '').map((e) => e.noteid), ['1']);
      expect(
          filterAndSortNotes(all, '', view: NoteView.archive)
              .map((e) => e.noteid),
          ['2']);
      expect(
          filterAndSortNotes(all, '', view: NoteView.trash)
              .map((e) => e.noteid),
          ['3']);
    });

    test('tag filter and tag search', () {
      expect(filterAndSortNotes(all, '', tag: 'work').length, 1);
      expect(filterAndSortNotes(all, '', tag: 'home'), isEmpty);
      expect(filterAndSortNotes(all, 'wor').length, 1);
    });

    test('tagsInView is sorted and unique per view', () {
      expect(tagsInView(all, NoteView.notes), ['work']);
      expect(tagsInView(all, NoteView.trash), ['home', 'work']);
      expect(tagsInView(all, NoteView.archive), isEmpty);
    });

    test('expiredTrash respects retention window', () {
      const day = Duration.millisecondsPerDay;
      final old = const Note(
          noteid: 'o', title: '', notes: '', date: '', deletedAt: 1000);
      final fresh = Note(
          noteid: 'f',
          title: '',
          notes: '',
          date: '',
          deletedAt: 40 * day - day);
      final now = 40 * day;
      expect(expiredTrash([old, fresh, all[0]], now).map((e) => e.noteid),
          ['o']);
    });
  });
}
