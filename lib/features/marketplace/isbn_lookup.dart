import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/validators.dart';

class BookMetadata {
  const BookMetadata({required this.title, required this.author});
  final String title;
  final String author;
}

Future<BookMetadata?> lookupIsbn(String input, http.Client client) async {
  final isbn = Validators.normalizeIsbn(input);
  if (isbn.isEmpty || Validators.isbn(isbn) != null) return null;
  final key = 'ISBN:$isbn';
  final response = await client
      .get(
        Uri.https('openlibrary.org', '/api/books', {
          'bibkeys': key,
          'format': 'json',
          'jscmd': 'data',
        }),
      )
      .timeout(const Duration(seconds: 8));
  if (response.statusCode != 200) {
    throw StateError('Book lookup is unavailable.');
  }
  final payload = jsonDecode(utf8.decode(response.bodyBytes));
  final entry = payload is Map ? payload[key] : null;
  if (entry is! Map || entry['title'] is! String) return null;
  final authors = entry['authors'];
  return BookMetadata(
    title: (entry['title'] as String).trim(),
    author: authors is List
        ? authors
            .whereType<Map>()
            .map((a) => a['name'])
            .whereType<String>()
            .join(', ')
        : '',
  );
}
