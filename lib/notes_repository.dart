import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tito_notes_firebase/note_model.dart';

/// Firestore access for one user's notes, stored at `users/{uid}/notes`.
class NotesRepository {
  NotesRepository(this.uid, {FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance {
    _userDoc = _db.collection('users').doc(uid);
    _col = _userDoc.collection('notes');
  }

  /// Top-level collection used by early versions of the app.
  static const legacyCollection = 'Notes';

  final String uid;
  final FirebaseFirestore _db;
  late final DocumentReference<Map<String, dynamic>> _userDoc;
  late final CollectionReference<Map<String, dynamic>> _col;

  Stream<List<Note>> watch() => _col.snapshots().map((snapshot) => snapshot.docs
      .map((doc) => Note.fromJson(doc.data(), id: doc.id))
      .toList());

  String newId() => _col.doc().id;

  /// Creates or replaces a note, stamping it with the current time.
  Future<void> save(Note note) {
    final stamped =
        note.copyWith(updatedAt: DateTime.now().millisecondsSinceEpoch);
    return _col.doc(note.noteid).set(stamped.toJson());
  }

  /// Writes a note exactly as given (keeps its timestamps); used for Undo.
  Future<void> restore(Note note) => _col.doc(note.noteid).set(note.toJson());

  /// Moves a note to the trash; it is purged after [trashRetentionDays].
  Future<void> moveToTrash(Note note) => save(
      note.copyWith(deletedAt: DateTime.now().millisecondsSinceEpoch));

  /// Permanently deletes a note.
  Future<void> delete(String id) => _col.doc(id).delete();

  /// Permanently deletes all [notes] (at most 400 per batch).
  Future<void> deleteAll(Iterable<Note> notes) async {
    final list = notes.toList();
    for (var i = 0; i < list.length; i += 400) {
      final batch = _db.batch();
      for (final n in list.skip(i).take(400)) {
        batch.delete(_col.doc(n.noteid));
      }
      await batch.commit();
    }
  }

  /// Whether the user has already imported or dismissed the old notes.
  Future<bool> legacyHandled() async {
    final snap = await _userDoc.get();
    return (snap.data()?['legacyHandled'] as bool?) ?? false;
  }

  Future<void> markLegacyHandled() =>
      _userDoc.set({'legacyHandled': true}, SetOptions(merge: true));

  /// Number of notes in the old top-level collection (0 if unreadable).
  Future<int> legacyCount() async {
    try {
      final snap = await _db.collection(legacyCollection).get();
      return snap.size;
    } catch (_) {
      return 0;
    }
  }

  /// Copies the old top-level notes into this user's collection. Existing
  /// notes with the same id are left untouched and the old documents are not
  /// modified. Returns the number of notes imported.
  Future<int> importLegacyNotes() async {
    final legacy = await _db.collection(legacyCollection).get();
    final existing = (await _col.get()).docs.map((d) => d.id).toSet();
    final now = DateTime.now().millisecondsSinceEpoch;
    final toImport = legacy.docs.where((d) => !existing.contains(d.id)).toList();
    for (var i = 0; i < toImport.length; i += 400) {
      final batch = _db.batch();
      for (final doc in toImport.skip(i).take(400)) {
        final note = Note.fromJson(doc.data(), id: doc.id)
            .copyWith(noteid: doc.id, updatedAt: now);
        batch.set(_col.doc(doc.id), note.toJson());
      }
      await batch.commit();
    }
    await markLegacyHandled();
    return toImport.length;
  }
}
