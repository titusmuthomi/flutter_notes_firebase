# Tito Notes (tito_notes_firebase)

A Flutter notes app with Firebase email/password sign-in and Cloud Firestore
storage. Each user has a private, real-time notes list.

## Features

- Email/password registration, sign in, sign out and password reset
- Create, edit and delete notes (swipe left to delete, with Undo)
- Pin notes (pinned notes stay on top) and tag them with a color
- Date picker per note
- Search across title, body and date
- Loading, empty, no-results and error (with Retry) states
- Unit tests for the model, search/sort logic and validators (no Firebase needed)

## Project layout

```
lib/main.dart               Firebase init, auth gate
lib/auth_page.dart          Sign in / register / reset password
lib/home_page.dart          Notes list, search, pin, delete
lib/note_editor_page.dart   Create / edit a note
lib/notes_repository.dart   Firestore access (users/{uid}/notes)
lib/note_model.dart         Note data class (Firebase-free)
lib/note_filter.dart        Search + sort logic
lib/note_colors.dart        Color palette
lib/validators.dart         Form validators, date formatting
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
       match /users/{uid}/notes/{noteId} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
     }
   }
   ```

### Data model

Notes live at `users/{uid}/notes/{noteId}` with fields `id`, `title`,
`details`, `date`, `pinned`, `color` (palette index) and `updatedAt`
(milliseconds since epoch). Notes from the old top-level `Notes` collection are
not migrated.

## Run and test

```
flutter pub get
flutter run
flutter test
flutter analyze
```

Requires Flutter 3.7 (Dart 2.19) or newer within the Dart 2 line, per
`pubspec.yaml`.
