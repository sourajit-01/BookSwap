import 'package:bookswap/models/book.dart';
import 'package:bookswap/services/starter_catalog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled Campus Shelf preserves its six known reference titles',
      () async {
    final books = await StarterCatalog.bundled();
    expect(books.map((b) => b.title), [
      'Designing for People',
      'The Algorithm Notebook',
      'Field Notes on Nature',
      'Calculus Made Clear',
      'Stories After Sunset',
      'Everyday Economics',
    ]);
    expect(books.map((b) => b.bookId).toSet(), hasLength(6));
    expect(books[0].price, 345);
    expect(books[0].originalPrice, 590);
    expect(books[0].discountPercent, 41);
    expect(books[1].isExchange, isTrue);
    expect(books[2].isDonation, isTrue);
    expect(books[3].price, 425);
    expect(books[3].discountPercent, 46);
    expect(books[3].originalPrice, isNull);
    expect(books[4].starterTypeKnown, isFalse);
    expect(books[4].author, isEmpty);
    expect(books[5].starterTypeKnown, isFalse);
    for (final book in books) {
      expect(book.isStarter, isTrue);
      expect(book.sellerId, isEmpty);
      expect(book.isOwnedBy('any-signed-in-member'), isFalse);
      final bytes = await rootBundle.load(book.coverAsset);
      expect(bytes.lengthInBytes, greaterThan(1000));
    }
  });

  test(
      'shared catalog replaces fallback records by stable ID, never appends duplicates',
      () async {
    final local = await StarterCatalog.bundled();
    final first = local.first;
    final remote = Book.fromStarter(first.bookId, {
      'title': first.title,
      'price': 355,
      'type': 'Sell',
      'starterOrder': 1,
    });
    final merged = StarterCatalog.merge(local, [remote]);
    expect(merged, hasLength(6));
    expect(merged.first.bookId, first.bookId);
    expect(merged.first.price, 355);
    expect(StarterCatalog.parse('normalListing', {'title': 'Not a starter'}),
        isNull);
  });
}
