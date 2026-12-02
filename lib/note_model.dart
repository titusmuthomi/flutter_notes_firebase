/// A single note. Free of Firebase types so it can be unit tested.
class Note {
  final String noteid;
  final String title;
  final String notes;
  final String date;
  final bool pinned;

  /// Index into [noteColors] (see note_colors.dart).
  final int colorIndex;

  /// Last modification time, milliseconds since the epoch.
  final int updatedAt;

  /// Lower-case labels, see [parseTags].
  final List<String> tags;

  /// Archived notes are hidden from the main list.
  final bool archived;

  /// Milliseconds since the epoch when the note was moved to the trash, or 0
  /// when it is not in the trash.
  final int deletedAt;

  const Note({
    required this.noteid,
    required this.title,
    required this.notes,
    required this.date,
    this.pinned = false,
    this.colorIndex = 0,
    this.updatedAt = 0,
    this.tags = const [],
    this.archived = false,
    this.deletedAt = 0,
  });

  bool get trashed => deletedAt > 0;

  Note copyWith({
    String? noteid,
    String? title,
    String? notes,
    String? date,
    bool? pinned,
    int? colorIndex,
    int? updatedAt,
    List<String>? tags,
    bool? archived,
    int? deletedAt,
  }) =>
      Note(
        noteid: noteid ?? this.noteid,
        title: title ?? this.title,
        notes: notes ?? this.notes,
        date: date ?? this.date,
        pinned: pinned ?? this.pinned,
        colorIndex: colorIndex ?? this.colorIndex,
        updatedAt: updatedAt ?? this.updatedAt,
        tags: tags ?? this.tags,
        archived: archived ?? this.archived,
        deletedAt: deletedAt ?? this.deletedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': noteid,
        'title': title,
        'details': notes,
        'date': date,
        'pinned': pinned,
        'color': colorIndex,
        'updatedAt': updatedAt,
        'tags': tags,
        'archived': archived,
        'deletedAt': deletedAt,
      };

  /// Builds a note from a Firestore document. [id] (the document id) is used
  /// when the stored data has no `id` field. Missing fields get defaults.
  static Note fromJson(Map<String, dynamic> json, {String id = ''}) => Note(
        noteid: (json['id'] as String?) ?? id,
        title: (json['title'] as String?) ?? '',
        notes: (json['details'] as String?) ?? '',
        date: (json['date'] as String?) ?? '',
        pinned: (json['pinned'] as bool?) ?? false,
        colorIndex: ((json['color'] as num?) ?? 0).toInt(),
        updatedAt: ((json['updatedAt'] as num?) ?? 0).toInt(),
        tags: (json['tags'] as List?)?.whereType<String>().toList() ?? const [],
        archived: (json['archived'] as bool?) ?? false,
        deletedAt: ((json['deletedAt'] as num?) ?? 0).toInt(),
      );
}
