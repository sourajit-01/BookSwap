import 'constants.dart';

/// "Sep 21, 2026"
String formatDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

/// "$25" for whole amounts, "$24.50" otherwise.
String formatPrice(double price) {
  final isWhole = price == price.roundToDouble();
  return '${AppConstants.currency}${price.toStringAsFixed(isWhole ? 0 : 2)}';
}
