import 'package:cloud_firestore/cloud_firestore.dart';

/// A BookSwap user profile stored in the `users` collection
/// (document id = Firebase Auth uid).
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final DateTime createdAt;

  /// Builds an [AppUser] from a Firestore document.
  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AppUser(
      uid: doc.id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      // createdAt can be null for a moment while the server timestamp resolves.
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
