import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tito_notes_firebase/note_colors.dart';
import 'package:tito_notes_firebase/note_editor_page.dart';
import 'package:tito_notes_firebase/note_filter.dart';
import 'package:tito_notes_firebase/note_model.dart';
import 'package:tito_notes_firebase/notes_repository.dart';

/// The signed-in user's notes: live list, search, pin, swipe-to-delete.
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      _query = '';
      _searchController.clear();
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

  Future<void> _togglePin(Note note) async {
    try {
      await _repo.save(note.copyWith(pinned: !note.pinned));
    } catch (e) {
      if (mounted) _toast('Could not update note: $e');
    }
  }

  Future<void> _delete(Note note) async {
    try {
      await _repo.delete(note.noteid);
      if (!mounted) return;
      _toast('Note deleted',
          action: SnackBarAction(
              label: 'Undo', onPressed: () => _repo.restore(note)));
    } catch (e) {
      if (mounted) _toast('Could not delete: $e');
    }
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sign out')),
        ],
      ),
    );
    if (ok == true) await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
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
            : Text(widget.title),
        actions: [
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search',
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: _toggleSearch,
          ),
          PopupMenuButton<String>(
            onSelected: (_) => _signOut(),
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: 'signout',
                  child: Text('Sign out ${widget.user.email ?? ''}'.trim())),
            ],
          ),
        ],
      ),
      body: StreamBuilder<List<Note>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _errorView(snapshot.error);
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data!;
          final notes = filterAndSortNotes(all, _query);
          if (all.isEmpty) {
            return _message(Icons.note_add_outlined, 'No notes yet',
                'Tap "Add Note" to create your first one.');
          }
          if (notes.isEmpty) {
            return _message(Icons.search_off, 'No matches',
                'No notes match "${_query.trim()}".');
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            itemCount: notes.length,
            itemBuilder: (context, i) => _noteCard(notes[i]),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        tooltip: 'Add Note',
        icon: const Icon(Icons.add),
        label: const Text('Add Note'),
      ),
    );
  }

  Widget _noteCard(Note note) {
    return Dismissible(
      key: ValueKey(note.noteid),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => _delete(note),
      child: Card(
        color: noteColor(note.colorIndex),
        child: ListTile(
          title: Text(note.title,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            note.notes.isEmpty
                ? note.date
                : '${note.notes}${note.date.isEmpty ? '' : '\n${note.date}'}',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          isThreeLine: note.notes.isNotEmpty,
          onTap: () => _openEditor(note),
          trailing: IconButton(
            tooltip: note.pinned ? 'Unpin' : 'Pin',
            icon: Icon(note.pinned ? Icons.push_pin : Icons.push_pin_outlined),
            onPressed: () => _togglePin(note),
          ),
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
