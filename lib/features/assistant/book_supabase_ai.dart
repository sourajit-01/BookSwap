import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/constants.dart';
import '../../models/book.dart';

const bookAiSupabaseOrigin = String.fromEnvironment('BOOK_AI_SUPABASE_ORIGIN',
    defaultValue: 'https://gfsttmsfduhlmzxnsqka.supabase.co');

Uri? bookAiEndpoint(String origin) {
  final uri = Uri.tryParse(origin.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      !RegExp(r'^[a-z0-9]+\.supabase\.co$').hasMatch(uri.host) ||
      uri.hasPort ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/')) {
    return null;
  }
  return uri.replace(path: '/functions/v1/bookswap');
}

/// Maps free-form UI text to one of five public topics. No question, history,
/// listing fields, budget amount, or account information enters the payload.
String bookAiTopic(String question) {
  final text = question.toLowerCase();
  bool has(String pattern) => RegExp(pattern).hasMatch(text);
  if (has(r'\b(donate|donation|give away)\b')) return 'donate-textbooks';
  if (has(r'\b(describe|description|draft|rewrite|blurb)\b')) {
    return 'describe-used-book';
  }
  if (has(
    r'\b(under|below|budget|cheap|affordable|engineering|rupees|inr)\b',
  )) {
    return 'budget-engineering-books';
  }
  if (has(r'\b(programming|coding|beginner|cse|computer science)\b')) {
    return 'beginner-programming';
  }
  return 'bookswap-basics';
}

/// Local-only ranking for catalog cards. The chat service never receives these
/// rows or any derived inventory data.
List<Book> bookAiLocalMatches(String question, Iterable<Book> catalog) {
  final text = question.toLowerCase();
  if (!RegExp(
        r'\b(find|books?|recommend|suggest|show|read|under|below|budget|available)\b',
      ).hasMatch(text) ||
      RegExp(
        r'\b(how (to|can|do) (i |we )?(donate|list|sell|swap)|describe|description|draft|rewrite)\b',
      ).hasMatch(text)) {
    return const [];
  }
  final priceMatch = RegExp(
    r'(?:under|below|within|budget(?:\s+of)?|less than|up to|maximum|max|<=)\s*(?:₹|rs\.?|inr)?\s*(\d[\d,]*(?:\.\d{1,2})?)\s*(k)?\b',
  ).firstMatch(text);
  final amount = double.tryParse(
    priceMatch?.group(1)?.replaceAll(',', '') ?? '',
  );
  final ceiling =
      amount == null ? null : amount * (priceMatch?.group(2) == 'k' ? 1000 : 1);
  final wantsDonation = RegExp(r'\b(free|donate|donation)\b').hasMatch(text);
  final wantsExchange = RegExp(r'\b(swap|exchange)\b').hasMatch(text);
  const ignored = {
    'the',
    'and',
    'for',
    'with',
    'some',
    'find',
    'book',
    'books',
    'recommend',
    'suggest',
    'show',
    'read',
    'under',
    'below',
    'within',
    'less',
    'budget',
    'available',
    'that',
    'give',
    'me',
    'any',
    'a',
    'to',
    'inr',
    'rs',
    'free',
    'donate',
    'donation',
    'swap',
    'exchange',
    'beginner',
    'want',
    'please',
    'than',
  };
  final terms = RegExp(r'[a-z]{2,}')
      .allMatches(text)
      .map((match) => match.group(0)!)
      .where((word) => !ignored.contains(word))
      .expand(
        (word) => switch (word) {
          'programming' || 'coding' || 'cse' => [
              'programming',
              'computer',
              'python',
              'java',
              'software',
              'algorithm',
            ],
          _ => [word],
        },
      )
      .toSet();
  final scored = <(Book, int)>[];
  for (final book in catalog) {
    if (wantsDonation && !book.isDonation ||
        wantsExchange && !book.isExchange ||
        ceiling != null &&
            !wantsDonation &&
            !wantsExchange &&
            (book.type != AppConstants.typeSell || book.price > ceiling)) {
      continue;
    }
    final searchable =
        '${book.title} ${book.author} ${book.category}'.toLowerCase();
    final score = terms.where(searchable.contains).length;
    if (terms.isEmpty || score > 0) scored.add((book, score));
  }
  scored.sort((a, b) {
    final relevance = b.$2.compareTo(a.$2);
    if (relevance != 0) return relevance;
    if (a.$1.isStarter != b.$1.isStarter) return a.$1.isStarter ? 1 : -1;
    final price = a.$1.price.compareTo(b.$1.price);
    return price == 0 ? a.$1.title.compareTo(b.$1.title) : price;
  });
  return scored.take(6).map((row) => row.$1).toList();
}

Future<http.Response> requestBookAi(
  http.Client client,
  Uri endpoint,
  String firebaseToken,
  String question,
) async {
  final request = http.Request('POST', endpoint)
    ..followRedirects = false
    ..headers.addAll({
      'Authorization': 'Bearer $firebaseToken',
      'Content-Type': 'application/json',
    })
    ..body = jsonEncode({'app': 'bookswap', 'topic': bookAiTopic(question)});
  return http.Response.fromStream(await client.send(request));
}
