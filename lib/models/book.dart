import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../core/formatters.dart';

/// A member listing or a clearly marked shared starter reference.
class Book {
  const Book({
    required this.bookId,
    required this.sellerId,
    required this.title,
    required this.author,
    required this.category,
    required this.price,
    required this.condition,
    required this.type,
    required this.location,
    required this.description,
    required this.imageUrl,
    required this.createdAt,
    this.isbn = '',
    this.originalPrice,
    this.deliveryPreference,
    this.isStarter = false,
    this.coverAsset = '',
    this.starterOrder = 0,
    this.referenceDiscountPercent,
  });

  final String bookId;
  final String sellerId;
  final String title;
  final String isbn;
  final String author;
  final String category;
  final double price;
  final double? originalPrice;
  final String? deliveryPreference;
  final String condition;

  /// Either [AppConstants.typeSell] or [AppConstants.typeExchange].
  final String type;
  final String location;
  final String description;

  /// Firebase Storage download URL. Empty string when there is no photo.
  final String imageUrl;
  final DateTime createdAt;
  final bool isStarter;
  final String coverAsset;
  final int starterOrder;
  final int? referenceDiscountPercent;

  bool get starterTypeKnown => !isStarter || type.isNotEmpty;
  bool get hasCover => imageUrl.isNotEmpty || coverAsset.isNotEmpty;
  static bool isStarterId(String id) => id.startsWith('_starter_');

  int? get discountPercent => type == AppConstants.typeSell
      ? calculateDiscountPercent(originalPrice, price) ??
          (isStarter ? referenceDiscountPercent : null)
      : null;

  bool get isDonation => type == AppConstants.typeDonate;

  bool get isExchange => type == AppConstants.typeExchange;

  /// True when [uid] is the person who listed this book.
  bool isOwnedBy(String? uid) => !isStarter && uid != null && uid == sellerId;

  /// Builds a [Book] from a Firestore document. Missing fields fall back to
  /// safe defaults so one bad document can never crash the app.
  factory Book.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Book(
      bookId: doc.id,
      sellerId: data['sellerId'] as String? ?? '',
      isbn: data['isbn'] as String? ?? '',
      title: data['title'] as String? ?? 'Untitled',
      author: data['author'] as String? ?? '',
      category: data['category'] as String? ?? 'Other',
      price: _amount(data['price']) ?? 0,
      originalPrice: _amount(data['originalPrice']),
      deliveryPreference: data['deliveryPreference'] is String
          ? data['deliveryPreference'] as String
          : null,
      condition: data['condition'] as String? ?? 'Good',
      type: data['type'] as String? ?? AppConstants.typeSell,
      location: data['location'] as String? ?? '',
      description: data['description'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Starter metadata is only accepted from the read-only starter collection
  /// or the packaged fallback; never trust a seller listing's sample flag.
  factory Book.fromStarter(String id, Map<String, dynamic> data) {
    if (!isStarterId(id)) throw const FormatException('Invalid starter ID.');
    String string(String key) => data[key] is String ? data[key] as String : '';
    final title = string('title').trim();
    if (title.isEmpty) throw const FormatException('Missing starter title.');
    final requestedType = string('type');
    final price = _amount(data['price']);
    final type = switch (requestedType) {
      AppConstants.typeSell when price != null => AppConstants.typeSell,
      AppConstants.typeDonate => AppConstants.typeDonate,
      AppConstants.typeExchange => AppConstants.typeExchange,
      _ => '',
    };
    final order =
        data['starterOrder'] is int ? data['starterOrder'] as int : 999;
    final percent = data['referenceDiscountPercent'];
    final asset = string('coverAsset');
    return Book(
      bookId: id,
      sellerId: '',
      title: title,
      author: string('author'),
      category: string('category'),
      condition: string('condition'),
      type: type,
      price: price ?? 0,
      originalPrice: _amount(data['originalPrice']),
      referenceDiscountPercent:
          percent is int && percent > 0 && percent < 100 ? percent : null,
      location: string('location'),
      isbn: string('isbn'),
      description: string('description'),
      imageUrl: '',
      createdAt: DateTime.utc(2026, 1, 1),
      isStarter: true,
      starterOrder: order,
      coverAsset:
          RegExp(r'^assets/starter/[a-z_]+\.png$').hasMatch(asset) ? asset : '',
    );
  }
}

/// The user-editable fields of a listing, before it has an id, a seller or a
/// photo URL. The Add/Edit form builds one of these and hands it to
/// `BookService`.
class BookDraft {
  const BookDraft({
    required this.title,
    required this.author,
    required this.category,
    required this.price,
    required this.condition,
    required this.type,
    required this.location,
    required this.description,
    this.isbn = '',
    this.originalPrice,
    this.deliveryPreference,
  });

  final String title;
  final String isbn;
  final String author;
  final String category;
  final double price;
  final double? originalPrice;
  final String? deliveryPreference;
  final String condition;
  final String type;
  final String location;
  final String description;

  Map<String, dynamic> toMap() => {
        'title': title,
        'isbn': isbn,
        'author': author,
        'category': category,
        'price': price,
        'originalPrice': originalPrice,
        'deliveryPreference': deliveryPreference,
        'condition': condition,
        'type': type,
        'location': location,
        'description': description,
      };
}

double? _amount(Object? value) =>
    value is num && value.isFinite && value >= 0 ? value.toDouble() : null;
