import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

/// A book listing stored in the `books` collection.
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
  });

  final String bookId;
  final String sellerId;
  final String title;
  final String author;
  final String category;
  final double price;
  final String condition;

  /// Either [AppConstants.typeSell] or [AppConstants.typeExchange].
  final String type;
  final String location;
  final String description;

  /// Firebase Storage download URL. Empty string when there is no photo.
  final String imageUrl;
  final DateTime createdAt;

  bool get isExchange => type == AppConstants.typeExchange;

  /// True when [uid] is the person who listed this book.
  bool isOwnedBy(String? uid) => uid != null && uid == sellerId;

  /// Builds a [Book] from a Firestore document. Missing fields fall back to
  /// safe defaults so one bad document can never crash the app.
  factory Book.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Book(
      bookId: doc.id,
      sellerId: data['sellerId'] as String? ?? '',
      title: data['title'] as String? ?? 'Untitled',
      author: data['author'] as String? ?? '',
      category: data['category'] as String? ?? 'Other',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      condition: data['condition'] as String? ?? 'Good',
      type: data['type'] as String? ?? AppConstants.typeSell,
      location: data['location'] as String? ?? '',
      description: data['description'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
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
  });

  final String title;
  final String author;
  final String category;
  final double price;
  final String condition;
  final String type;
  final String location;
  final String description;

  Map<String, dynamic> toMap() => {
        'title': title,
        'author': author,
        'category': category,
        'price': price,
        'condition': condition,
        'type': type,
        'location': location,
        'description': description,
      };
}
