import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants.dart';
import '../models/app_user.dart';

/// Reads and writes the `users` collection.
class UserService {
  CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseFirestore.instance.collection(FirestorePaths.users);

  /// Creates the profile document for a new account.
  Future<void> createUser({
    required String uid,
    required String name,
    required String email,
  }) {
    return _users.doc(uid).set({
      'uid': uid,
      'name': name,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Makes sure a profile document exists (safety net for accounts whose
  /// profile write failed during sign-up).
  Future<void> ensureUserDocument(User user) async {
    final doc = await _users.doc(user.uid).get();
    if (doc.exists) return;

    final email = user.email ?? '';
    final fallbackName =
        (user.displayName != null && user.displayName!.trim().isNotEmpty)
            ? user.displayName!
            : email.split('@').first;

    await createUser(uid: user.uid, name: fallbackName, email: email);
  }

  /// One-time read of a profile (used for the seller card).
  Future<AppUser?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  /// Live updates of a profile (used on the Profile screen).
  Stream<AppUser?> watchUser(String uid) {
    return _users
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
  }
}
