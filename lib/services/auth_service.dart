import 'package:firebase_auth/firebase_auth.dart';

import '../core/app_exception.dart';
import 'user_service.dart';

/// Wraps Firebase Authentication: sign up, log in, log out.
/// Errors are converted into [AppException]s with friendly messages.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final UserService _userService = UserService();

  User? get currentUser => _auth.currentUser;

  /// Emits the signed-in user, or null when signed out.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Creates the account, sets the display name and stores the profile in Firestore.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user!;
      await user.updateDisplayName(name.trim());
      await _userService.createUser(
        uid: user.uid,
        name: name.trim(),
        email: email.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw AppException(_friendlyMessage(e));
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        try {
          await _userService.ensureUserDocument(user);
        } catch (_) {
          // Best effort only: logging in must not fail because of this.
        }
      }
    } on FirebaseAuthException catch (e) {
      throw AppException(_friendlyMessage(e));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found') throw AppException(_friendlyMessage(e));
    }
  }

  Future<void> signOut() => _auth.signOut();

  String _friendlyMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network problem. Check your connection and try again.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in Firebase yet.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
