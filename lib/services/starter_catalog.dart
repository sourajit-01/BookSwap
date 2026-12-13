import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';

import '../models/book.dart';

/// Shared read-only catalog. The bundled copy is available with no network.
class StarterCatalog {
  static const collectionName = 'starter_books';
  static const manifestAsset = 'assets/starter/catalog.json';
  static Future<List<Book>>? _bundle;

  static Future<List<Book>> bundled() => _bundle ??= _readBundle();

  static Future<List<Book>> _readBundle() async {
    final list = jsonDecode(await rootBundle.loadString(manifestAsset)) as List;
    return List<Book>.unmodifiable([
      for (final entry in list)
        Book.fromStarter(
            entry['id'] as String, Map<String, dynamic>.from(entry as Map)),
    ]);
  }

  static CollectionReference<Map<String, dynamic>> get collection =>
      FirebaseFirestore.instance.collection(collectionName);

  static Book? parse(String id, Map<String, dynamic>? values) {
    if (values == null) return null;
    try {
      return Book.fromStarter(id, values);
    } on FormatException {
      return null;
    }
  }

  static Future<Book?> cached(String id) async {
    if (!Book.isStarterId(id)) return null;
    try {
      final doc =
          await collection.doc(id).get(const GetOptions(source: Source.cache));
      final book = parse(id, doc.data());
      if (book != null) return book;
    } on FirebaseException {
      // Missing seed/rules or an offline account can still browse this title.
    }
    try {
      for (final book in await bundled()) {
        if (book.bookId == id) return book;
      }
    } on FlutterError {
      // An absent test bundle is not a seller listing.
    }
    return null;
  }

  static List<Book> merge(Iterable<Book> packaged, Iterable<Book> remote) {
    final unique = <String, Book>{
      for (final entry in packaged) entry.bookId: entry,
      for (final entry in remote) entry.bookId: entry,
    };
    return unique.values.toList()
      ..sort((a, b) {
        final position = a.starterOrder.compareTo(b.starterOrder);
        return position == 0 ? a.bookId.compareTo(b.bookId) : position;
      });
  }
}
