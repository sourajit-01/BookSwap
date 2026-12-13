import '../core/constants.dart';
import '../core/validators.dart';
import '../models/book.dart';

enum MarketplaceSort { newest, priceLow, priceHigh, title }

class MarketplaceFilters {
  const MarketplaceFilters({
    this.sort = MarketplaceSort.newest,
    this.conditions = const <String>{},
    this.minPrice,
    this.maxPrice,
  });

  final MarketplaceSort sort;
  final Set<String> conditions;
  final double? minPrice;
  final double? maxPrice;

  bool get hasPrice => minPrice != null || maxPrice != null;
  int get activeCount =>
      (sort != MarketplaceSort.newest ? 1 : 0) +
      (conditions.isNotEmpty ? 1 : 0) +
      (hasPrice ? 1 : 0);

  MarketplaceFilters withoutPrice() =>
      MarketplaceFilters(sort: sort, conditions: conditions);
}

List<Book> filterMarketplace(
  Iterable<Book> books, {
  String query = '',
  String transaction = 'All',
  String category = AppConstants.allCategories,
  MarketplaceFilters filters = const MarketplaceFilters(),
}) {
  final q = query.toLowerCase().trim();
  final words = q.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  final possibleIsbn =
      RegExp(r'^(isbn(?:-1[03])?\s*:?\s*)?[0-9\s-]+x?$').hasMatch(q)
          ? Validators.normalizeIsbn(
              q.replaceFirst(RegExp(r'^isbn(?:-1[03])?\s*:?\s*'), ''))
          : '';
  final conditions = filters.conditions.map((v) => v.toLowerCase()).toSet();
  final list = books.where((book) {
    if (category != AppConstants.allCategories &&
        category.toLowerCase() != book.category.toLowerCase()) {
      return false;
    }
    if (transaction != 'All' && transaction != book.type) return false;
    if (conditions.isNotEmpty &&
        !conditions.contains(book.condition.toLowerCase())) {
      return false;
    }
    if (filters.hasPrice &&
        (book.type != AppConstants.typeSell ||
            (filters.minPrice != null && book.price < filters.minPrice!) ||
            (filters.maxPrice != null && book.price > filters.maxPrice!))) {
      return false;
    }
    final search = [
      book.title,
      book.author,
      book.category,
      book.location,
      book.isbn,
    ].join(' ').toLowerCase();
    return words.every(search.contains) ||
        (possibleIsbn.isNotEmpty &&
            Validators.normalizeIsbn(book.isbn).contains(possibleIsbn));
  }).toList();

  int byNewest(Book a, Book b) => b.createdAt.compareTo(a.createdAt);
  if (filters.sort == MarketplaceSort.newest) {
    // BookService already orders real and starter listings. Preserve its
    // starter-card sequence when timestamps are equal.
    final ordered = list.indexed.toList()
      ..sort((a, b) {
        final compare = byNewest(a.$2, b.$2);
        return compare != 0 ? compare : a.$1.compareTo(b.$1);
      });
    return [for (final entry in ordered) entry.$2];
  }
  list.sort((a, b) {
    if (filters.sort == MarketplaceSort.title) {
      final title = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      return title == 0 ? byNewest(a, b) : title;
    }
    final sellA = a.type == AppConstants.typeSell;
    final sellB = b.type == AppConstants.typeSell;
    if (sellA != sellB) return sellA ? -1 : 1;
    if (!sellA) return byNewest(a, b);
    final price = a.price.compareTo(b.price);
    if (price == 0) return byNewest(a, b);
    return filters.sort == MarketplaceSort.priceHigh ? -price : price;
  });
  return list;
}
