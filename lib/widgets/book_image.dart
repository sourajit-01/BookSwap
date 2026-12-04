import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Shows a book photo from its URL, with a book-icon placeholder while loading,
/// on error, or when the listing has no photo.
class BookImage extends StatelessWidget {
  const BookImage({super.key, required this.imageUrl, this.fit = BoxFit.cover});

  final String imageUrl;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) return const _Placeholder();

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      placeholder: (context, url) => const _Placeholder(),
      errorWidget: (context, url, error) => const _Placeholder(),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.secondaryContainer,
      alignment: Alignment.center,
      child: Icon(
        Icons.menu_book_rounded,
        size: 40,
        color: scheme.onSecondaryContainer,
      ),
    );
  }
}
