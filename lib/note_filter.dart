import 'package:tito_notes_firebase/note_model.dart';

/// Which subset of notes is shown.
enum NoteView { notes, archive, trash }

/// Days a note stays in the trash before it is purged.
const int trashRetentionDays = 30;

bool _inView(Note n, NoteView view) {
  switch (view) {
    case NoteView.trash:
      return n.trashed;
    case NoteView.archive:
      return !n.trashed && n.archived;
    case NoteView.notes:
      return !n.trashed && !n.archived;
  }
}

/// Notes of [view] (optionally only those carrying [tag]) whose title, body,
/// date or tags contain [query] (case-insensitive), ordered with pinned notes
/// first, then most recently updated, then title.
List<Note> filterAndSortNotes(List<Note> notes, String query,
    {NoteView view = NoteView.notes, String? tag}) {
  final q = query.trim().toLowerCase();
  final result = notes.where((n) {
    if (!_inView(n, view)) return false;
    if (tag != null && !n.tags.contains(tag)) return false;
    if (q.isEmpty) return true;
    return n.title.toLowerCase().contains(q) ||
        n.notes.toLowerCase().contains(q) ||
        n.date.toLowerCase().contains(q) ||
        n.tags.any((t) => t.contains(q));
  }).toList();
  result.sort((a, b) {
    if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
    final byTime = b.updatedAt.compareTo(a.updatedAt);
    if (byTime != 0) return byTime;
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });
  return result;
}

/// Sorted unique tags used by the notes of [view].
List<String> tagsInView(List<Note> notes, NoteView view) {
  final tags = <String>{};
  for (final n in notes) {
    if (_inView(n, view)) tags.addAll(n.tags);
  }
  return tags.toList()..sort();
}

/// Trashed notes older than [trashRetentionDays] at time [nowMs].
List<Note> expiredTrash(List<Note> notes, int nowMs) {
  final cutoff = nowMs - trashRetentionDays * Duration.millisecondsPerDay;
  return notes.where((n) => n.trashed && n.deletedAt < cutoff).toList();
}
