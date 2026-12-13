import 'constants.dart';

/// "Sep 21, 2026"
String formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

/// INR display without a conversion: Firebase amounts already represent rupees.
String formatPrice(num price) {
  if (!price.isFinite) return '—';
  final amount = price.abs().toStringAsFixed(2).split('.');
  final integer = amount.first;
  if (integer.contains('e')) return '${AppConstants.currency}$price';
  final groups = <String>[];
  var end = integer.length;
  for (var width = 3; end > 0; width = 2) {
    final start = end > width ? end - width : 0;
    groups.add(integer.substring(start, end));
    end = start;
  }
  final fraction =
      amount.length == 2 && amount.last != '00' ? '.${amount.last}' : '';
  return '${price < 0 ? '−' : ''}${AppConstants.currency}${groups.reversed.join(',')}$fraction';
}

/// The market shows a discount only when both resolved prices are positive.
int? calculateDiscountPercent(num? original, num? selling) {
  if (original == null ||
      selling == null ||
      !original.isFinite ||
      !selling.isFinite ||
      selling <= 0 ||
      original <= selling) {
    return null;
  }
  // Calculate in paise so an exact saving (e.g. 20%) cannot turn into 19%
  // due to binary floating-point rounding.
  if (original >= 1e15 || selling >= 1e15) return null;
  final originalPaise = (original * 100).round();
  final sellingPaise = (selling * 100).round();
  if (originalPaise <= sellingPaise || sellingPaise <= 0) return null;
  final percent = ((originalPaise - sellingPaise) * 100) ~/ originalPaise;
  return percent > 0 ? percent : null;
}
