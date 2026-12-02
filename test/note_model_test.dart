import 'package:flutter_test/flutter_test.dart';
import 'package:tito_notes_firebase/note_model.dart';

void main() {
  test('Note round-trips through json', () {
    const note = Note(
        noteid: '1',
        title: 't',
        notes: 'n',
        date: 'd',
        pinned: true,
        colorIndex: 3,
        updatedAt: 42);
    final copy = Note.fromJson(note.toJson());
    expect(copy.noteid, '1');
    expect(copy.title, 't');
    expect(copy.notes, 'n');
    expect(copy.date, 'd');
    expect(copy.pinned, true);
    expect(copy.colorIndex, 3);
    expect(copy.updatedAt, 42);
  });

  test('fromJson tolerates missing fields and uses doc id', () {
    final note = Note.fromJson({'title': 'only title'}, id: 'abc');
    expect(note.noteid, 'abc');
    expect(note.notes, '');
    expect(note.pinned, false);
    expect(note.colorIndex, 0);
    expect(note.updatedAt, 0);
  });

  test('copyWith changes only given fields', () {
    const note = Note(noteid: '1', title: 't', notes: 'n', date: 'd');
    final copy = note.copyWith(pinned: true);
    expect(copy.pinned, true);
    expect(copy.title, 't');
  });

  test('tags, archived and deletedAt round-trip; trashed getter', () {
    const note = Note(
        noteid: '1',
        title: 't',
        notes: '',
        date: '',
        tags: ['a', 'b'],
        archived: true,
        deletedAt: 5);
    final copy = Note.fromJson(note.toJson());
    expect(copy.tags, ['a', 'b']);
    expect(copy.archived, true);
    expect(copy.trashed, true);
    expect(copy.copyWith(deletedAt: 0).trashed, false);
  });

  test('legacy documents (no new fields) load with defaults', () {
    final legacy = Note.fromJson(
        {'id': 'x', 'title': 'old', 'details': 'body', 'date': '1-1-2023'},
        id: 'doc');
    expect(legacy.tags, isEmpty);
    expect(legacy.archived, false);
    expect(legacy.trashed, false);
  });

  test('fromJson ignores non-string tags', () {
    final note = Note.fromJson({'tags': ['a', 3, null]});
    expect(note.tags, ['a']);
  });
}
