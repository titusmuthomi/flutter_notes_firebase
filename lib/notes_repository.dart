import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tito_notes_firebase/note_model.dart';

/// Firestore access for one user's notes, stored at `users/{uid}/notes`.
class NotesRepository {
  NotesRepository(this.uid, {FirebaseFirestore? firestore})
      : _col = (firestore ?? FirebaseFirestore.instance)
            .collection('users')
            .doc(uid)
            .collection('notes');

  final String uid;
  final CollectionReference<Map<String, dynamic>> _col;

  Stream<List<Note>> watch() => _col.snapshots().map((snapshot) => snapshot.docs
      .map((doc) => Note.fromJson(doc.data(), id: doc.id))
      .toList());

  String newId() => _col.doc().id;

  /// Creates or replaces a note, stamping it with the current time.
  Future<void> save(Note note) {
    final stamped = note.copyWith(
        updatedAt: DateTime.now().millisecondsSinceEpoch);
    return _col.doc(note.noteid).set(stamped.toJson());
  }

  /// Restores a deleted note exactly as it was (keeps its timestamp).
  Future<void> restore(Note note) => _col.doc(note.noteid).set(note.toJson());

  Future<void> delete(String id) => _col.doc(id).delete();
}
