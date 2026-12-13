import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/book.dart';
import 'starter_catalog.dart';

/// Favorites are documents in the `favorites` collection:
///   id = "<userId>_<bookId>"  ->  { userId, bookId, createdAt }
/// Using that id means a user can favorite a book only once and we can look
/// it up directly without a query.
class FavoriteService {
  CollectionReference<Map<String, dynamic>> get _favorites =>
      FirebaseFirestore.instance.collection(FirestorePaths.favorites);

  CollectionReference<Map<String, dynamic>> get _books =>
      FirebaseFirestore.instance.collection(FirestorePaths.books);

  String _docId(String userId, String bookId) => '${userId}_$bookId';

  /// Emits true/false as the user favorites or un-favorites [bookId].
  Stream<bool> watchIsFavorite(String userId, String bookId) {
    return _favorites
        .doc(_docId(userId, bookId))
        .snapshots()
        .map((doc) => doc.exists);
  }

  Future<void> addFavorite(String userId, String bookId) {
    return _favorites.doc(_docId(userId, bookId)).set({
      'userId': userId,
      'bookId': bookId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeFavorite(String userId, String bookId) {
    return _favorites.doc(_docId(userId, bookId)).delete();
  }

  /// The user's saved books, live. Each favorite only stores a bookId, so we
  /// look up the matching book documents.
  Stream<List<Book>> watchFavoriteBooks(String userId) {
    return _favorites
        .where('userId', isEqualTo: userId)
        .snapshots()
        .asyncMap((snap) async {
      final lookups = snap.docs.map((favorite) async {
        final bookId = favorite.data()['bookId'] as String? ?? '';
        if (bookId.isEmpty) return null;
        if (Book.isStarterId(bookId)) {
          // Sample favorites work even before the admin seed/rules are deployed.
          // Never delete a sample favorite just because the device is offline.
          return StarterCatalog.cached(bookId);
        }

        final bookDoc = await _books.doc(bookId).get();
        if (!bookDoc.exists) {
          // The seller deleted this book: quietly clean up the stale favorite.
          try {
            await favorite.reference.delete();
          } catch (_) {}
          return null;
        }
        return Book.fromDoc(bookDoc);
      });

      final books = (await Future.wait(lookups)).whereType<Book>().toList();
      books.sort((a, b) {
        if (a.isStarter && b.isStarter) {
          return a.starterOrder.compareTo(b.starterOrder);
        }
        if (a.isStarter != b.isStarter) return a.isStarter ? 1 : -1;
        return b.createdAt.compareTo(a.createdAt);
      });
      return books;
    });
  }
}
