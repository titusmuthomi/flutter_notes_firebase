class Note {
  final String noteid;
  final String title;
  final String notes;
  final String date;

  const Note({
    required this.noteid,
    required this.title,
    required this.notes,
    required this.date,
  });

  Map<String, dynamic> toJson() =>
      {'id': noteid, 'title': title, 'details': notes, 'date': date};

  /// Builds a note from a Firestore document. [id] (the document id) is used
  /// when the stored data has no `id` field. Missing fields become empty.
  static Note fromJson(Map<String, dynamic> json, {String id = ''}) => Note(
        noteid: (json['id'] as String?) ?? id,
        title: (json['title'] as String?) ?? '',
        notes: (json['details'] as String?) ?? '',
        date: (json['date'] as String?) ?? '',
      );
}
