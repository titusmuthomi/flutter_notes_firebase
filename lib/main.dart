import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:tito_notes_firebase/add_note.dart';
import 'package:tito_notes_firebase/note_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Uses the platform config files (google-services.json / GoogleService-Info.plist).
  // For web/desktop, run `flutterfire configure` and pass
  // DefaultFirebaseOptions.currentPlatform here (see README).
  await Firebase.initializeApp();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.red),
      home: const MyHomePage(title: 'Tito Notes'),
    );
  }
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  static CollectionReference<Map<String, dynamic>> get _notes =>
      FirebaseFirestore.instance.collection('Notes');

  Stream<List<Note>> readNotes() => _notes.snapshots().map((snapshot) =>
      snapshot.docs.map((doc) => Note.fromJson(doc.data(), id: doc.id)).toList());

  Future<void> _delete(BuildContext context, Note note) async {
    try {
      await _notes.doc(note.noteid).delete();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not delete: $e')));
      }
    }
  }

  void _openEditor(BuildContext context, [Note? note]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AddNote(note: note)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: StreamBuilder<List<Note>>(
        stream: readNotes(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Something went wrong: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.red));
          }
          final notes = snapshot.data!;
          if (notes.isEmpty) {
            return const Center(child: Text('No notes yet'));
          }
          return ListView(
            children: notes
                .map((note) => ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.book)),
                      title: Text(note.title),
                      subtitle: Text(note.notes),
                      onTap: () => _openEditor(context, note),
                      trailing: IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete),
                        onPressed: () => _delete(context, note),
                      ),
                    ))
                .toList(),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        tooltip: 'Add Note',
        icon: const Icon(Icons.add),
        label: const Text('Add Note'),
      ),
    );
  }
}
