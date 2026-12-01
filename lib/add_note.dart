import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:tito_notes_firebase/note_model.dart';

/// Create a note, or edit [note] when one is given.
class AddNote extends StatefulWidget {
  const AddNote({super.key, this.note});

  final Note? note;

  @override
  State<AddNote> createState() => _AddNoteState();
}

class _AddNoteState extends State<AddNote> {
  late final TextEditingController titleController =
      TextEditingController(text: widget.note?.title);
  late final TextEditingController detailsController =
      TextEditingController(text: widget.note?.notes);
  late final TextEditingController dateController =
      TextEditingController(text: widget.note?.date);
  bool _saving = false;

  @override
  void dispose() {
    titleController.dispose();
    detailsController.dispose();
    dateController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label) => InputDecoration(
        label: Text(label),
        labelStyle: const TextStyle(color: Colors.black),
        border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            borderSide: BorderSide(color: Colors.black)),
      );

  @override
  Widget build(BuildContext context) {
    final editing = widget.note != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit Note' : 'Add Note')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.only(top: 50, left: 20, right: 20),
          child: Column(
            children: [
              TextFormField(
                controller: titleController,
                minLines: 2,
                maxLines: 3,
                textInputAction: TextInputAction.next,
                decoration: _decoration('My Title'),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: detailsController,
                minLines: 5,
                maxLines: 8,
                textInputAction: TextInputAction.next,
                decoration: _decoration('My Note'),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: dateController,
                decoration: _decoration('Date'),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: Icon(editing ? Icons.save : Icons.add),
                label: Text(editing ? 'Save' : 'Add'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please enter a title')));
      return;
    }
    setState(() => _saving = true);
    try {
      final notes = FirebaseFirestore.instance.collection('Notes');
      // New notes get an auto-generated document id; edits reuse the existing one.
      final doc = widget.note == null ? notes.doc() : notes.doc(widget.note!.noteid);
      final note = Note(
        noteid: doc.id,
        title: titleController.text.trim(),
        notes: detailsController.text,
        date: dateController.text,
      );
      await doc.set(note.toJson());
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }
}
