# tito_notes_firebase

A Flutter notes app backed by Cloud Firestore. Notes live in the `Notes`
collection (fields: `id`, `title`, `details`, `date`) and the list updates in
real time. Tap a note to edit it, use the trash icon to delete it, and the
"Add Note" button to create one.

## Firebase setup

No API keys or generated Firebase config are committed beyond the existing
`android/app/google-services.json`; set up your own project:

1. Create a Firebase project and enable Cloud Firestore (test mode for dev).
2. Install the tools: `dart pub global activate flutterfire_cli`.
3. From this directory run `flutterfire configure`. This generates
   `lib/firebase_options.dart` (keep it out of version control if you prefer)
   and the platform config files. Replace `android/app/google-services.json`
   with the one for your project; its package name must match the
   `applicationId` in `android/app/build.gradle`.
4. If you use web/desktop (or generated `firebase_options.dart`), change the
   init in `lib/main.dart` to
   `await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);`
   and import the generated file.

## Run

```
flutter pub get
flutter run
flutter test
```
