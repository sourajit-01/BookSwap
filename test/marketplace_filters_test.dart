import 'package:bookswap/core/constants.dart';
import 'package:bookswap/models/book.dart';
import 'package:bookswap/widgets/marketplace_filters.dart';
import 'package:flutter_test/flutter_test.dart';

Book book(String id, String title, String author, String type, double price,
        String condition, {String isbn = '', int day = 1}) =>
    Book(
        bookId: id,
        sellerId: 'seller',
        title: title,
        author: author,
        category: 'Engineering',
        price: price,
        condition: condition,
        type: type,
        location: 'Campus library',
        description: '',
        imageUrl: '',
        createdAt: DateTime.utc(2026, 1, day),
        isbn: isbn);

void main() {
  final titles = [
    book('a', 'Designing for People', 'Mira Sen', AppConstants.typeSell, 345,
        'Good',
        isbn: '9780306406157'),
    book('b', 'The Algorithm Notebook', 'Dev Kapoor', AppConstants.typeExchange,
        0, 'Excellent',
        day: 2),
    book('c', 'Calculus Made Clear', 'Arun Das', AppConstants.typeSell, 425,
        'Like New'),
    book('d', 'Field Notes on Nature', 'Leena Das', AppConstants.typeDonate, 0,
        'Good'),
  ];
  test('searches title and author together, and normalized ISBN', () {
    expect(
        filterMarketplace(titles, query: 'designing mira').map((b) => b.bookId),
        ['a']);
    expect(
        filterMarketplace(titles, query: 'ISBN-13: 978-0-306-40615-7')
            .map((b) => b.bookId),
        ['a']);
    expect(filterMarketplace(titles, query: 'missing'), isEmpty);
  });
  test('uses inclusive INR price range on sale listings only', () {
    final filtered = filterMarketplace(titles,
        filters: const MarketplaceFilters(
            minPrice: 345, maxPrice: 425, sort: MarketplaceSort.priceHigh));
    expect(filtered.map((b) => b.bookId), ['c', 'a']);
    expect(
        filterMarketplace(titles,
            filters: const MarketplaceFilters(maxPrice: 100)),
        isEmpty);
  });
  test('keeps starter ordering on timestamp ties and honors condition and type',
      () {
    expect(
        filterMarketplace(titles).map((b) => b.bookId), ['b', 'a', 'c', 'd']);
    final filtered = filterMarketplace(titles,
        transaction: AppConstants.typeDonate,
        filters: const MarketplaceFilters(conditions: {'Good', 'Like New'}));
    expect(filtered.map((b) => b.bookId), ['d']);
  });
  test('sorts alphabetically and keeps non-sale records last on price sort',
      () {
    expect(
        filterMarketplace(titles,
                filters: const MarketplaceFilters(sort: MarketplaceSort.title))
            .map((b) => b.bookId),
        ['c', 'a', 'd', 'b']);
    expect(
        filterMarketplace(titles,
                filters:
                    const MarketplaceFilters(sort: MarketplaceSort.priceLow))
            .map((b) => b.bookId),
        ['a', 'c', 'b', 'd']);
  });
}
