# Tito Notes (tito_notes_firebase)

A Flutter notes app with Firebase email/password sign-in and Cloud Firestore
storage. Each user has a private, real-time notes list.

## Features

- Email/password registration, sign in, sign out and password reset
- Create and edit notes; swipe left to move to trash, swipe right to archive
  (both with Undo)
- Archive and Trash views (drawer); trash is purged after 30 days, with
  restore, delete forever and empty trash
- Pin notes (pinned notes stay on top) and give them a color
- Tags (`#work`), with filter chips per view
- Date picker per note
- Search across title, body, date and tags
- One-time, opt-in import of notes from the old top-level `Notes` collection
- Loading, empty, no-results and error (with Retry) states
- Unit tests for the model, views/search/sort/tag/trash logic and validators (no Firebase needed)

## Project layout

```
lib/main.dart               Firebase init, auth gate
lib/auth_page.dart          Sign in / register / reset password
lib/home_page.dart          Notes/Archive/Trash views, search, tags, pin, import
lib/note_editor_page.dart   Create / edit a note
lib/notes_repository.dart   Firestore access (users/{uid}/notes), legacy import
lib/note_model.dart         Note data class (Firebase-free)
lib/note_filter.dart        Views, search, sort, tags, trash expiry logic
lib/note_colors.dart        Color palette
lib/validators.dart         Form validators, tag parsing, date formatting
test/                       Unit tests
```

## Firebase setup

No API keys or generated Firebase config are created by this repo. Set up your
own project:

1. Create a project in the [Firebase console](https://console.firebase.google.com).
2. Enable **Authentication > Sign-in method > Email/Password**.
3. Create a **Cloud Firestore** database.
4. Install the CLI tools and link the app:
   ```
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This generates `lib/firebase_options.dart` and platform config files.
   The repo currently contains an `android/app/google-services.json` from the
   original author's project; replace it with your own, and make sure its
   package name matches the `applicationId` in `android/app/build.gradle`.
   Consider keeping your own config files out of version control.
5. On web/desktop (or whenever you generated `firebase_options.dart`), change
   `lib/main.dart` to:
   ```dart
   import 'firebase_options.dart';
   ...
   await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
   ```
6. Set Firestore security rules so users can only access their own notes:
   ```
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{uid} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
       match /users/{uid}/notes/{noteId} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
       // Only needed to offer the one-time import of old notes. Omit it (or
       // restrict it) if you have no legacy data; the app then hides the import.
       match /Notes/{noteId} {
         allow read: if request.auth != null;
       }
     }
   }
   ```

### Data model

Notes live at `users/{uid}/notes/{noteId}` with fields `id`, `title`,
`details`, `date`, `pinned`, `color` (palette index), `updatedAt`
(milliseconds since epoch), `tags` (list of strings), `archived` and
`deletedAt` (0, or when it was trashed). `users/{uid}` holds `legacyHandled`.

### Importing old notes

Early versions stored notes in a shared top-level `Notes` collection. If that
collection is readable and non-empty, the home screen offers to copy its
documents into the signed-in user's notes (existing ids are skipped, the old
documents are left untouched). Choosing Import or No thanks sets
`legacyHandled`, so the question is asked once. Because the old collection was
not per-user, every account that accepts gets a copy; only accept on the
account that owns that data.

## Run and test

```
flutter pub get
flutter run
flutter test
flutter analyze
```

Requires Flutter 3.7 or newer on the Dart 2.19 line (`sdk: '>=2.19.2 <3.0.0'`
in `pubspec.yaml`). The widget/UI code has not been exercised on a device by
the author of this change; run `flutter analyze` and `flutter test` first.

## Android release signing

Release builds use the debug keys unless `android/key.properties` exists
(it is git-ignored, as are `*.jks` and `*.keystore`):

```
storePassword=...
keyPassword=...
keyAlias=...
storeFile=/path/to/keystore.jks
```

## Known limitations

- The legacy import is manual and cannot tell whose old notes they were.
- Trash purging happens on the client when the app opens; there is no
  server-side scheduled cleanup.
- Search is client-side (all of a user's notes are loaded) and case-insensitive
  substring matching only.
- Offline use relies on Firestore's default cache; there is no conflict UI.
- No widget/integration tests: they would need a Firebase emulator or mocks,
  which are not set up. Only pure-Dart logic is unit tested.
- The two `TODO` comments in `windows/flutter/CMakeLists.txt` and
  `linux/flutter/CMakeLists.txt` come from the Flutter tool's generated
  templates (upstream flutter/flutter#57146) and are intentionally left.
- Android `applicationId` is `com.tito_notes_firebase` (to match the bundled
  `google-services.json`) while the manifest/Kotlin package is
  `com.example.tito_notes_firebase`; this is valid but you may want to unify
  them when using your own Firebase project.
- iOS/macOS/web need `flutterfire configure` before Firebase works.
