import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

/// Uploads and deletes book photos in Firebase Storage.
/// Files are stored at `book_images/<userId>/<timestamp>.<ext>`.
class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Uploads [file] and returns its public download URL.
  Future<String> uploadBookImage({
    required File file,
    required String userId,
  }) async {
    final extension = _extensionOf(file.path);
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$extension';
    final ref = _storage.ref().child('book_images/$userId/$fileName');

    final snapshot = await ref.putFile(
      file,
      SettableMetadata(contentType: extension == 'png' ? 'image/png' : 'image/jpeg'),
    );
    return snapshot.ref.getDownloadURL();
  }

  /// Deletes the photo behind [imageUrl]. Never throws: a leftover file is
  /// harmless, and it must not block deleting or editing a listing.
  Future<void> deleteImageByUrl(String imageUrl) async {
    if (imageUrl.isEmpty) return;
    try {
      await _storage.refFromURL(imageUrl).delete();
    } catch (_) {
      // Ignore (already deleted, no permission, offline, ...).
    }
  }

  String _extensionOf(String path) {
    final dot = path.lastIndexOf('.');
    if (dot == -1) return 'jpg';
    final ext = path.substring(dot + 1).toLowerCase();
    return ext == 'png' ? 'png' : 'jpg';
  }
}
