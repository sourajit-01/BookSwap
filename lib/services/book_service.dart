import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/app_exception.dart';
import '../core/constants.dart';
import '../models/book.dart';
import 'storage_service.dart';

/// All Firestore operations for the `books` collection.
///
/// Note: search and category filtering happen in the app (see HomeScreen), so
/// no Firestore composite indexes are needed.
class BookService {
  final StorageService _storage = StorageService();

  CollectionReference<Map<String, dynamic>> get _books =>
      FirebaseFirestore.instance.collection(FirestorePaths.books);

  /// The signed-in user, or an [AppException] if nobody is logged in.
  User _requireUser() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const AppException('Please log in first.');
    return user;
  }

  // ---------------------------------------------------------------- reading

  /// Newest listings first (capped at 200 to keep the home feed fast).
  Stream<List<Book>> watchAllBooks() {
    return _books
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((snap) => snap.docs.map(Book.fromDoc).toList());
  }

  /// Listings created by [sellerId], newest first.
  Stream<List<Book>> watchBooksBySeller(String sellerId) {
    return _books.where('sellerId', isEqualTo: sellerId).snapshots().map((snap) {
      final list = snap.docs.map(Book.fromDoc).toList();
      // Sorted here (not in the query) to avoid needing a composite index.
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Live updates of a single listing; emits null if it was deleted.
  Stream<Book?> watchBook(String bookId) {
    return _books
        .doc(bookId)
        .snapshots()
        .map((doc) => doc.exists ? Book.fromDoc(doc) : null);
  }

  // ---------------------------------------------------------------- writing

  /// Creates a new listing for the signed-in user (uploading the photo first).
  Future<void> addBook(BookDraft draft, {File? imageFile}) async {
    final user = _requireUser();
    final doc = _books.doc(); // Creates an id up-front so we can store it too.

    var imageUrl = '';
    if (imageFile != null) {
      imageUrl = await _storage.uploadBookImage(file: imageFile, userId: user.uid);
    }

    await doc.set({
      'bookId': doc.id,
      'sellerId': user.uid,
      ...draft.toMap(),
      'imageUrl': imageUrl,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Updates a listing. Only its seller may do this (also enforced by the
  /// Firestore security rules).
  Future<void> updateBook(
    Book original,
    BookDraft draft, {
    File? newImageFile,
  }) async {
    final user = _requireUser();
    if (!original.isOwnedBy(user.uid)) {
      throw const AppException('You can only edit your own listings.');
    }

    var imageUrl = original.imageUrl;
    if (newImageFile != null) {
      imageUrl = await _storage.uploadBookImage(file: newImageFile, userId: user.uid);
    }

    await _books.doc(original.bookId).update({
      ...draft.toMap(),
      'imageUrl': imageUrl,
    });

    // Remove the replaced photo only after the update succeeded.
    if (newImageFile != null) {
      await _storage.deleteImageByUrl(original.imageUrl);
    }
  }

  /// Deletes a listing and its photo. Only its seller may do this.
  Future<void> deleteBook(Book book) async {
    final user = _requireUser();
    if (!book.isOwnedBy(user.uid)) {
      throw const AppException('You can only delete your own listings.');
    }

    await _books.doc(book.bookId).delete();
    await _storage.deleteImageByUrl(book.imageUrl);
  }
}
