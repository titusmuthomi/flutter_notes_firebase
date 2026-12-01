import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:tito_notes_firebase/auth_page.dart';
import 'package:tito_notes_firebase/home_page.dart';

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
      theme: ThemeData(primarySwatch: Colors.red, useMaterial3: false),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          final user = snapshot.data;
          if (user == null) return const AuthPage();
          // Keyed by uid so switching accounts rebuilds with a fresh state.
          return HomePage(key: ValueKey(user.uid), user: user);
        },
      ),
    );
  }
}
