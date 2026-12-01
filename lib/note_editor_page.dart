import 'package:flutter/material.dart';
import 'package:tito_notes_firebase/note_colors.dart';
import 'package:tito_notes_firebase/note_filter.dart';
import 'package:tito_notes_firebase/note_model.dart';
import 'package:tito_notes_firebase/notes_repository.dart';
import 'package:tito_notes_firebase/validators.dart';

/// Create a note, or edit [note] when one is given.
class NoteEditorPage extends StatefulWidget {
  const NoteEditorPage({super.key, required this.repository, this.note});

  final NotesRepository repository;
  final Note? note;

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title =
      TextEditingController(text: widget.note?.title);
  late final TextEditingController _details =
      TextEditingController(text: widget.note?.notes);
  late final TextEditingController _date = TextEditingController(
      text: widget.note?.date ?? formatDate(DateTime.now()));
  late final TextEditingController _tags =
      TextEditingController(text: widget.note?.tags.join(', '));
  late bool _pinned = widget.note?.pinned ?? false;
  late int _color = widget.note?.colorIndex ?? 0;
  bool _busy = false;

  bool get _editing => widget.note != null;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    _date.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_date.text) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date.text = formatDate(picked));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final note = Note(
        noteid: widget.note?.noteid ?? widget.repository.newId(),
        title: _title.text.trim(),
        notes: _details.text,
        date: _date.text,
        pinned: _pinned,
        colorIndex: _color,
        tags: parseTags(_tags.text),
        archived: widget.note?.archived ?? false,
      );
      await widget.repository.save(note);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Move to trash?'),
        content: Text(
            'You can restore it from the trash for $trashRetentionDays days.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Move to trash')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await widget.repository.moveToTrash(widget.note!);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not move to trash: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit Note' : 'New Note'),
        actions: [
          IconButton(
            tooltip: _pinned ? 'Unpin' : 'Pin',
            icon: Icon(_pinned ? Icons.push_pin : Icons.push_pin_outlined),
            onPressed: _busy ? null : () => setState(() => _pinned = !_pinned),
          ),
          if (_editing)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _delete,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                validator: validateTitle,
                decoration: const InputDecoration(
                    labelText: 'Title', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _details,
                minLines: 6,
                maxLines: 12,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                    labelText: 'Note',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _date,
                readOnly: true,
                onTap: _pickDate,
                decoration: const InputDecoration(
                    labelText: 'Date',
                    suffixIcon: Icon(Icons.calendar_today),
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _tags,
                decoration: const InputDecoration(
                    labelText: 'Tags',
                    hintText: 'work, ideas',
                    helperText: 'Separate tags with commas or spaces',
                    prefixIcon: Icon(Icons.tag),
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: 20),
              Text('Color', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                children: [
                  for (var i = 0; i < noteColors.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => _color = i),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.black38,
                        child: CircleAvatar(
                          radius: _color == i ? 15 : 17,
                          backgroundColor: noteColors[i],
                          child: _color == i
                              ? const Icon(Icons.check,
                                  size: 18, color: Colors.black87)
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: _busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save),
                label: Text(_editing ? 'Save' : 'Add'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
