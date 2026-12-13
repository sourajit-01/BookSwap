import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../features/security/biometric_gate.dart';
import '../widgets/state_views.dart';
import 'login_screen.dart';
import 'main_screen.dart';

/// Decides what to show based on the login state:
///   signed in  -> MainScreen (bottom navigation)
///   signed out -> LoginScreen
/// Because it listens to Firebase Auth, logging in or out switches screens
/// automatically, and the user stays logged in between app launches.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _sawSignedOut = false;
  late final Stream<User?> _authStream = AuthService().authStateChanges;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView());
        }
        final user = snapshot.data;
        if (user != null) {
          return BiometricGate(
            key: ValueKey(user.uid),
            accountId: user.uid,
            freshSignIn: _sawSignedOut,
            signOut: AuthService().signOut,
            child: const MainScreen(),
          );
        }
        _sawSignedOut = true;
        return const LoginScreen();
      },
    );
  }
}
