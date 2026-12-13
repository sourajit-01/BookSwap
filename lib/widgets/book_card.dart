import 'package:material_ui/material_ui.dart';

import '../core/formatters.dart';
import '../models/book.dart';
import 'book_image.dart';

const double kBookCardImageHeight = 136;

class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    required this.onTap,
    this.overlay,
  });

  final Book book;
  final VoidCallback onTap;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final (tag, foreground, background) = book.isDonation
        ? ('Free', c.onTertiaryContainer, c.tertiaryContainer)
        : book.isExchange
            ? ('Swap', c.onPrimaryContainer, c.primaryContainer)
            : book.starterTypeKnown
                ? ('For sale', c.onSecondaryContainer, c.secondaryContainer)
                : ('Sample', c.onSecondaryContainer, c.secondaryContainer);

    return Material(
      color: c.surfaceContainer,
      elevation: theme.brightness == Brightness.light ? 1.1 : 0,
      shadowColor: c.onSurface.withValues(alpha: .18),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: c.outlineVariant),
        borderRadius: BorderRadius.circular(21),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: kBookCardImageHeight,
            width: double.infinity,
            child: Stack(fit: StackFit.expand, children: [
              Hero(
                  tag: 'book-cover-${book.bookId}',
                  child: BookImage(
                      imageUrl: book.imageUrl,
                      title: book.title,
                      coverAsset: book.coverAsset,
                      category: book.category)),
              Positioned(
                bottom: 8,
                left: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: Text(tag,
                        style: TextStyle(
                            color: foreground,
                            fontSize: 10,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              if (overlay != null)
                Positioned(top: 4, right: 4, child: overlay!),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800, height: 1.2)),
                    const SizedBox(height: 3),
                    if (book.author.isNotEmpty)
                      Text(book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: c.onSurfaceVariant)),
                    const Spacer(),
                    Row(children: [
                      Expanded(
                          child: Text(
                        !book.starterTypeKnown
                            ? 'Reference title'
                            : book.isDonation
                                ? 'Donate'
                                : book.isExchange
                                    ? 'Exchange'
                                    : formatPrice(book.price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800, color: c.primary),
                      )),
                      if (!book.isDonation &&
                          !book.isExchange &&
                          book.discountPercent != null)
                        Text(
                          '${book.discountPercent}% off',
                          style: TextStyle(
                              color: c.tertiary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700),
                        ),
                    ]),
                    const SizedBox(height: 2),
                    Text(
                        [
                          if (book.condition.isNotEmpty) book.condition,
                          if (book.isStarter) 'Sample',
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: c.onSurfaceVariant)),
                  ]),
            ),
          ),
        ]),
      ),
    );
  }
}
