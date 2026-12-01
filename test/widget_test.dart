import 'package:flutter_test/flutter_test.dart';
import 'package:tito_notes_firebase/note_model.dart';

void main() {
  test('Note round-trips through json', () {
    const note = Note(noteid: '1', title: 't', notes: 'n', date: 'd');
    final copy = Note.fromJson(note.toJson());
    expect(copy.noteid, '1');
    expect(copy.title, 't');
    expect(copy.notes, 'n');
    expect(copy.date, 'd');
  });

  test('Note.fromJson tolerates missing fields and uses doc id', () {
    final note = Note.fromJson({'title': 'only title'}, id: 'abc');
    expect(note.noteid, 'abc');
    expect(note.notes, '');
    expect(note.date, '');
  });
}
