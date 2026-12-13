import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import 'book_card.dart';

/// A responsive grid of [BookCard]s, for use inside a CustomScrollView.
/// Column count adapts to screen width (2 on phones, more on tablets).
class SliverBookGrid extends StatelessWidget {
  const SliverBookGrid({
    super.key,
    required this.books,
    required this.onBookTap,
    this.overlayBuilder,
  });

  final List<Book> books;
  final void Function(Book book) onBookTap;
  final Widget? Function(Book book)? overlayBuilder;

  @override
  Widget build(BuildContext context) {
    // Cards have a fixed photo height plus text that grows with the user's
    // font-size setting, so grow the card height with it to avoid overflow.
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6).toDouble();

    return SliverGrid(
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: kBookCardImageHeight + 115 * textScale + 8,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final book = books[index];
          return BookCard(
            book: book,
            onTap: () => onBookTap(book),
            overlay: overlayBuilder?.call(book),
          );
        },
        childCount: books.length,
      ),
    );
  }
}
