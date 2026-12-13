import 'package:flutter_test/flutter_test.dart';
import 'package:bookswap/core/formatters.dart';
import 'package:bookswap/core/validators.dart';
import 'package:bookswap/models/book.dart';

void main() {
  test('formats INR using Indian grouping without converting amounts', () {
    expect(formatPrice(10), '₹10');
    expect(formatPrice(1500), '₹1,500');
    expect(formatPrice(100000), '₹1,00,000');
    expect(formatPrice(12345678.5), '₹1,23,45,678.50');
    expect(formatPrice(0.1), '₹0.10');
    expect(formatPrice(-500.01), '−₹500.01');
    expect(formatPrice(double.nan), '—');
  });

  test('calculates and validates comparable prices', () {
    expect(calculateDiscountPercent(250, 200), 20);
    expect(calculateDiscountPercent(160.80, 120.60), 25);
    expect(calculateDiscountPercent(null, 100), isNull);
    expect(calculateDiscountPercent(100, 100), isNull);
    expect(calculateDiscountPercent(100, 120), isNull);
    expect(calculateDiscountPercent(100, 0), isNull);
    expect(Validators.originalPrice('', '200'), isNull);
    expect(Validators.originalPrice('199', '200'), isNotNull);
    expect(Validators.originalPrice('200', '200'), isNull);
  });

  test('new listing metadata is optional and remains in INR', () {
    const draft = BookDraft(
      title: 'The Botanist',
      author: 'A. Reader',
      category: 'Science',
      price: 175,
      originalPrice: 250,
      type: 'Sell',
      condition: 'Good',
      location: 'Campus library',
      description: 'Unmarked and in a good condition.',
      deliveryPreference: 'Collect at the library',
    );
    expect(draft.toMap()['price'], 175);
    expect(draft.toMap()['originalPrice'], 250);
    expect(draft.toMap()['deliveryPreference'], 'Collect at the library');
  });
}
