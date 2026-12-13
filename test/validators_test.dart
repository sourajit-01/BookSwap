import 'package:flutter_test/flutter_test.dart';
import 'package:bookswap/core/validators.dart';

void main() {
  test('validates optional ISBN-10 and ISBN-13 by checksum', () {
    expect(Validators.isbn(''), isNull);
    expect(Validators.isbn('0-306-40615-2'), isNull);
    expect(Validators.isbn('978-0-306-40615-7'), isNull);
    expect(Validators.isbn('978-0-306-40615-8'), isNotNull);
    expect(Validators.isbn('1234'), isNotNull);
  });
  test('rejects non-finite listing prices', () {
    expect(Validators.price('100.25'), isNull);
    expect(Validators.price('NaN'), isNotNull);
    expect(Validators.price('Infinity'), isNotNull);
    expect(Validators.price('0'), isNotNull);
  });
}
