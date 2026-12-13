import 'dart:async';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

/// Uploads and deletes book photos in Firebase Storage.
/// Files are stored at `book_images/<userId>/<timestamp>.<ext>`.
class StorageService {
  FirebaseStorage get _storage => FirebaseStorage.instance;

  /// Uploads [file] and returns its public download URL.
  Future<String> uploadBookImage({
    required File file,
    required String userId,
    void Function(double)? onProgress,
  }) async {
    final extension = _extensionOf(file.path);
    final fileName = '${DateTime.now().microsecondsSinceEpoch}.$extension';
    final ref = _storage.ref().child('book_images/$userId/$fileName');

    final task = ref.putFile(
      file,
      SettableMetadata(
          contentType: switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'heic' => 'image/heic',
        'heif' => 'image/heif',
        'gif' => 'image/gif',
        _ => 'image/jpeg',
      }),
    );
    final subscription = onProgress == null
        ? null
        : task.snapshotEvents.listen((snapshot) {
            if (snapshot.totalBytes > 0) {
              onProgress(
                (snapshot.bytesTransferred / snapshot.totalBytes)
                    .clamp(0.0, 1.0)
                    .toDouble(),
              );
            }
          }, onError: (Object _) {
            // The awaited task reports upload failures to the form.
          });
    try {
      final snapshot = await task;
      return await snapshot.ref.getDownloadURL();
    } catch (_) {
      try {
        await ref.delete();
      } catch (_) {
        // Never replace the original upload error with a cleanup failure.
      }
      rethrow;
    } finally {
      unawaited(subscription?.cancel());
    }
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
    return const {'png', 'webp', 'heic', 'heif', 'gif'}.contains(ext)
        ? ext
        : 'jpg';
  }
}
