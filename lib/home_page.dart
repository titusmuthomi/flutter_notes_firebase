import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tito_notes_firebase/note_colors.dart';
import 'package:tito_notes_firebase/note_editor_page.dart';
import 'package:tito_notes_firebase/note_filter.dart';
import 'package:tito_notes_firebase/note_model.dart';
import 'package:tito_notes_firebase/notes_repository.dart';

/// The signed-in user's notes: live list, search, tags, pin, archive, trash,
/// and a one-time import of notes from the old top-level collection.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.user, this.title = 'Tito Notes'});

  final User user;
  final String title;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final NotesRepository _repo = NotesRepository(widget.user.uid);
  late Stream<List<Note>> _stream = _repo.watch();
  final _searchController = TextEditingController();
  bool _searching = false;
  String _query = '';
  NoteView _view = NoteView.notes;
  String? _tag;
  int _legacyCount = 0;
  bool _purged = false;

  @override
  void initState() {
    super.initState();
    _checkLegacy();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkLegacy() async {
    try {
      if (await _repo.legacyHandled()) return;
      final count = await _repo.legacyCount();
      if (mounted && count > 0) setState(() => _legacyCount = count);
    } catch (_) {
      // Offline or not permitted: simply do not offer the import.
    }
  }

  Future<void> _importLegacy() async {
    try {
      final n = await _repo.importLegacyNotes();
      if (!mounted) return;
      setState(() => _legacyCount = 0);
      _toast('Imported $n note${n == 1 ? '' : 's'}');
    } catch (e) {
      if (mounted) _toast('Import failed: $e');
    }
  }

  Future<void> _dismissLegacy() async {
    setState(() => _legacyCount = 0);
    try {
      await _repo.markLegacyHandled();
    } catch (_) {}
  }

  /// Permanently removes notes that have been in the trash too long.
  void _purgeExpired(List<Note> all) {
    if (_purged) return;
    _purged = true;
    final expired = expiredTrash(all, DateTime.now().millisecondsSinceEpoch);
    if (expired.isNotEmpty) _repo.deleteAll(expired).catchError((_) {});
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      _query = '';
      _searchController.clear();
    });
  }

  void _setView(NoteView view) {
    Navigator.of(context).pop(); // close drawer
    setState(() {
      _view = view;
      _tag = null;
    });
  }

  void _openEditor([Note? note]) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => NoteEditorPage(repository: _repo, note: note)));
  }

  void _toast(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  /// Runs [action]; on failure shows an error toast.
  Future<bool> _try(Future<void> Function() action, String failure) async {
    try {
      await action();
      return true;
    } catch (e) {
      if (mounted) _toast('$failure: $e');
      return false;
    }
  }

  Future<void> _togglePin(Note note) =>
      _try(() => _repo.save(note.copyWith(pinned: !note.pinned)),
          'Could not update note');

  Future<void> _trash(Note note) async {
    final ok = await _try(() => _repo.moveToTrash(note), 'Could not delete');
    if (ok && mounted) {
      _toast('Moved to trash',
          action: SnackBarAction(
              label: 'Undo', onPressed: () => _repo.restore(note)));
    }
  }

  Future<void> _setArchived(Note note, bool archived) async {
    final ok = await _try(
        () => _repo.save(note.copyWith(archived: archived)), 'Could not update');
    if (ok && mounted) {
      _toast(archived ? 'Archived' : 'Moved to notes',
          action: SnackBarAction(
              label: 'Undo', onPressed: () => _repo.restore(note)));
    }
  }

  Future<void> _restoreFromTrash(Note note) => _try(
      () => _repo.save(note.copyWith(deletedAt: 0)), 'Could not restore');

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _deleteForever(Note note) async {
    if (await _confirm('Delete forever?', 'This cannot be undone.', 'Delete')) {
      await _try(() => _repo.delete(note.noteid), 'Could not delete');
    }
  }

  Future<void> _emptyTrash(List<Note> trashed) async {
    if (trashed.isEmpty) return;
    if (await _confirm('Empty trash?',
        'Permanently delete ${trashed.length} note(s)?', 'Empty')) {
      await _try(() => _repo.deleteAll(trashed), 'Could not empty trash');
    }
  }

  Future<void> _signOut() async {
    if (await _confirm('Sign out?', 'You can sign back in any time.', 'Sign out')) {
      await _try(() => FirebaseAuth.instance.signOut(), 'Could not sign out');
    }
  }

  String get _viewTitle {
    switch (_view) {
      case NoteView.archive:
        return 'Archive';
      case NoteView.trash:
        return 'Trash';
      case NoteView.notes:
        return widget.title;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Note>>(
      stream: _stream,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <Note>[];
        if (snapshot.hasData) _purgeExpired(all);
        final trashed = filterAndSortNotes(all, '', view: NoteView.trash);
        return Scaffold(
          appBar: _appBar(trashed),
          drawer: _drawer(),
          body: _body(snapshot, all),
          floatingActionButton: _view == NoteView.trash
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _openEditor(),
                  tooltip: 'Add Note',
                  icon: const Icon(Icons.add),
                  label: const Text('Add Note'),
                ),
        );
      },
    );
  }

  AppBar _appBar(List<Note> trashed) {
    return AppBar(
      title: _searching
          ? TextField(
              controller: _searchController,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              cursorColor: Colors.white,
              decoration: const InputDecoration(
                  hintText: 'Search notes',
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none),
              onChanged: (v) => setState(() => _query = v),
            )
          : Text(_viewTitle),
      actions: [
        if (_view == NoteView.trash && !_searching)
          IconButton(
            tooltip: 'Empty trash',
            icon: const Icon(Icons.delete_sweep),
            onPressed: () => _emptyTrash(trashed),
          ),
        IconButton(
          tooltip: _searching ? 'Close search' : 'Search',
          icon: Icon(_searching ? Icons.close : Icons.search),
          onPressed: _toggleSearch,
        ),
      ],
    );
  }

  Drawer _drawer() {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              accountName: const Text('Tito Notes'),
              accountEmail: Text(widget.user.email ?? ''),
              currentAccountPicture:
                  const CircleAvatar(child: Icon(Icons.person)),
            ),
            for (final entry in const [
              [NoteView.notes, 'Notes', Icons.lightbulb_outline],
              [NoteView.archive, 'Archive', Icons.archive_outlined],
              [NoteView.trash, 'Trash', Icons.delete_outline],
            ])
              ListTile(
                leading: Icon(entry[2] as IconData),
                title: Text(entry[1] as String),
                selected: _view == entry[0],
                onTap: () => _setView(entry[0] as NoteView),
              ),
            const Spacer(),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Sign out'),
              onTap: () {
                Navigator.of(context).pop();
                _signOut();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AsyncSnapshot<List<Note>> snapshot, List<Note> all) {
    if (snapshot.hasError) return _errorView(snapshot.error);
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    final inView = filterAndSortNotes(all, '', view: _view);
    final tags = tagsInView(all, _view);
    // A tag that no longer exists in this view must not filter everything out.
    final tag = tags.contains(_tag) ? _tag : null;
    final notes = filterAndSortNotes(all, _query, view: _view, tag: tag);

    Widget content;
    if (inView.isEmpty) {
      content = _emptyMessage();
    } else if (notes.isEmpty) {
      content = _message(Icons.search_off, 'No matches',
          'No notes match your search or tag.');
    } else {
      content = ListView.builder(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
        itemCount: notes.length,
        itemBuilder: (context, i) => _noteCard(notes[i]),
      );
    }
    return Column(
      children: [
        if (_legacyCount > 0) _legacyBanner(),
        if (tags.isNotEmpty) _tagBar(tags, tag),
        Expanded(child: content),
      ],
    );
  }

  Widget _legacyBanner() => MaterialBanner(
        content: Text(
            'Found $_legacyCount note(s) from an older version of the app. '
            'Import them into your account?'),
        actions: [
          TextButton(onPressed: _dismissLegacy, child: const Text('No thanks')),
          TextButton(onPressed: _importLegacy, child: const Text('Import')),
        ],
      );

  Widget _tagBar(List<String> tags, String? selected) => SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          children: [
            for (final t in tags)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text('#$t'),
                  selected: selected == t,
                  onSelected: (on) => setState(() => _tag = on ? t : null),
                ),
              ),
          ],
        ),
      );

  Widget _emptyMessage() {
    switch (_view) {
      case NoteView.archive:
        return _message(Icons.archive_outlined, 'Archive is empty',
            'Swipe a note right to archive it.');
      case NoteView.trash:
        return _message(Icons.delete_outline, 'Trash is empty',
            'Deleted notes stay here for $trashRetentionDays days.');
      case NoteView.notes:
        return _message(Icons.note_add_outlined, 'No notes yet',
            'Tap "Add Note" to create your first one.');
    }
  }

  Widget _noteCard(Note note) {
    final subtitleLines = <String>[
      if (note.notes.isNotEmpty) note.notes,
      if (note.tags.isNotEmpty) note.tags.map((t) => '#$t').join(' '),
      if (note.date.isNotEmpty) note.date,
    ];
    final tile = Card(
      color: noteColor(note.colorIndex),
      child: ListTile(
        title: Text(note.title.isEmpty ? '(untitled)' : note.title,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitleLines.join('\n'),
            maxLines: 4, overflow: TextOverflow.ellipsis),
        isThreeLine: subtitleLines.length > 1,
        onTap: note.trashed ? () => _trashedActions(note) : () => _openEditor(note),
        trailing: note.trashed
            ? const Icon(Icons.more_vert)
            : IconButton(
                tooltip: note.pinned ? 'Unpin' : 'Pin',
                icon: Icon(
                    note.pinned ? Icons.push_pin : Icons.push_pin_outlined),
                onPressed: () => _togglePin(note),
              ),
      ),
    );
    if (note.trashed) return tile;
    return Dismissible(
      key: ValueKey(note.noteid),
      background: _swipeBackground(
          Alignment.centerLeft,
          Colors.blueGrey,
          _view == NoteView.archive ? Icons.unarchive : Icons.archive),
      secondaryBackground:
          _swipeBackground(Alignment.centerRight, Colors.red, Icons.delete),
      onDismissed: (dir) => dir == DismissDirection.endToStart
          ? _trash(note)
          : _setArchived(note, _view != NoteView.archive),
      child: tile,
    );
  }

  Widget _swipeBackground(Alignment align, Color color, IconData icon) =>
      Container(
        alignment: align,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        color: color,
        child: Icon(icon, color: Colors.white),
      );

  void _trashedActions(Note note) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.restore_from_trash),
              title: const Text('Restore'),
              onTap: () {
                Navigator.pop(ctx);
                _restoreFromTrash(note);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever),
              title: const Text('Delete forever'),
              onTap: () {
                Navigator.pop(ctx);
                _deleteForever(note);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(IconData icon, String title, String body) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: Colors.grey),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(body, textAlign: TextAlign.center),
            ],
          ),
        ),
      );

  Widget _errorView(Object? error) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 12),
              Text('Could not load notes\n$error', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                  onPressed: () => setState(() => _stream = _repo.watch()),
                  child: const Text('Retry')),
            ],
          ),
        ),
      );
}
