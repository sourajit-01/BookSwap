import 'dart:convert';

import 'package:bookswap/features/assistant/book_supabase_ai.dart';
import 'package:bookswap/models/book.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Book sample(String id, String title, double price, {String type = 'Sell'}) =>
    Book(
      bookId: id,
      sellerId: 'not-for-ai',
      title: title,
      author: '',
      category: 'Engineering',
      price: price,
      condition: 'Good',
      type: type,
      location: 'private location',
      description: 'private notes',
      imageUrl: '',
      createdAt: DateTime.utc(2026),
    );

void main() {
  test('accepts only an HTTPS Supabase project origin', () {
    expect(bookAiEndpoint('https://example123.supabase.co').toString(),
        'https://example123.supabase.co/functions/v1/bookswap');
    expect(bookAiEndpoint('http://example123.supabase.co'), isNull);
    expect(
        bookAiEndpoint('https://example123.supabase.co.attacker.com'), isNull);
    expect(bookAiEndpoint('https://example123.supabase.co/custom'), isNull);
    expect(bookAiEndpoint('https://example123.supabase.co?a=1'), isNull);
  });

  test('public starter choices and unsupported questions map to fixed topics',
      () {
    expect(bookAiTopic('Find engineering books under ₹500'),
        'budget-engineering-books');
    expect(bookAiTopic('Suggest a beginner programming book'),
        'beginner-programming');
    expect(bookAiTopic('How can I donate old textbooks?'), 'donate-textbooks');
    expect(bookAiTopic('Help me describe a used book'), 'describe-used-book');
    expect(bookAiTopic('Hello from my apartment'), 'bookswap-basics');
  });

  test('catalog respects a local price ceiling; help prompts show no listings',
      () {
    final books = [
      sample('p1', 'Mechanical engineering', 475),
      sample('p2', 'Civil engineering', 900),
      sample('p3', 'Civil engineering', 0, type: 'Donate'),
    ];
    expect(
        bookAiLocalMatches('engineering books under ₹500', books)
            .map((book) => book.bookId),
        ['p1']);
    expect(bookAiLocalMatches('How can I donate textbooks?', books), isEmpty);
    expect(
        bookAiLocalMatches('find free engineering books', books)
            .map((book) => book.bookId),
        ['p3']);
  });

  test('only public topic and Firebase bearer reach the configured server',
      () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/functions/v1/bookswap');
      expect(request.followRedirects, isFalse);
      expect(request.headers['authorization'], 'Bearer fixture-token');
      expect(jsonDecode(request.body),
          {'app': 'bookswap', 'topic': 'budget-engineering-books'});
      expect(request.body, isNot(contains('test@example.invalid')));
      return http.Response('{"answer":"Test response"}', 200);
    });
    final response = await requestBookAi(
        client,
        bookAiEndpoint('https://example123.supabase.co')!,
        'fixture-token',
        'Find engineering books under ₹500 near test@example.invalid');
    expect(response.statusCode, 200);
  });
}
