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
}
