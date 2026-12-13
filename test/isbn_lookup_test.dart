import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bookswap/features/marketplace/isbn_lookup.dart';

void main() {
  test('returns only metadata for the requested ISBN', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'openlibrary.org');
      expect(request.url.queryParameters['bibkeys'], 'ISBN:0306406152');
      return http.Response(
        '{"ISBN:0306406152":{"title":"Test title","authors":[{"name":"Test author"}]}}',
        200,
      );
    });
    addTearDown(client.close);
    final book = await lookupIsbn('0-306-40615-2', client);
    expect(book?.title, 'Test title');
    expect(book?.author, 'Test author');
  });
  test('does not send invalid ISBNs to the provider', () async {
    final client = MockClient(
      (request) async => throw StateError('Unexpected request'),
    );
    addTearDown(client.close);
    expect(await lookupIsbn('1234', client), isNull);
  });
}
