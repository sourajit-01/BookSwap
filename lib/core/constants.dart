/// App-wide constants: names, dropdown options and Firestore collection names.
class AppConstants {
  static const String appName = 'BookSwap';
  static const String tagline = 'Read. Swap. Repeat.';

  /// Currency symbol shown before prices. Change it to suit your campus.
  static const String currency = '₹';

  /// Values stored in `books.type`.
  static const String typeSell = 'Sell';
  static const String typeExchange = 'Exchange';
  static const String typeDonate = 'Donate';

  /// The "show everything" option in the category filter (never stored).
  static const String allCategories = 'All';

  /// Categories a book can belong to.
  static const List<String> categories = [
    'Engineering',
    'Computer Science',
    'Mathematics',
    'Science',
    'Medicine',
    'Business',
    'Law',
    'Arts & Humanities',
    'Social Sciences',
    'Other',
  ];

  /// Physical condition options.
  static const List<String> conditions = [
    'Like New',
    'Excellent',
    'Good',
    'Fair',
    'Acceptable',
  ];
}

/// Firestore collection names in one place so typos can't creep in.
class FirestorePaths {
  static const String users = 'users';
  static const String books = 'books';
  static const String favorites = 'favorites';
}
