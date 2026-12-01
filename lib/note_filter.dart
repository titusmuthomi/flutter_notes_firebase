import 'package:tito_notes_firebase/note_model.dart';

/// Keeps notes whose title, body or date contains [query] (case-insensitive),
/// ordered with pinned notes first, then most recently updated, then title.
List<Note> filterAndSortNotes(List<Note> notes, String query) {
  final q = query.trim().toLowerCase();
  final result = q.isEmpty
      ? List<Note>.of(notes)
      : notes
          .where((n) =>
              n.title.toLowerCase().contains(q) ||
              n.notes.toLowerCase().contains(q) ||
              n.date.toLowerCase().contains(q))
          .toList();
  result.sort((a, b) {
    if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
    final byTime = b.updatedAt.compareTo(a.updatedAt);
    if (byTime != 0) return byTime;
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });
  return result;
}
