import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

/// Seller photos take priority. Listings without one get an offline illustration,
/// not a photograph that could misrepresent the edition or condition.
class BookImage extends StatelessWidget {
  const BookImage({
    super.key,
    required this.imageUrl,
    this.title = '',
    this.coverAsset = '',
    this.category = '',
    this.fit = BoxFit.cover,
  });

  final String imageUrl;
  final String title;
  final String coverAsset;
  final String category;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final fallback = _ListingCover(title: title, category: category);
    if (imageUrl.trim().isEmpty) {
      if (coverAsset.isEmpty) return fallback;
      return Image.asset(
        coverAsset,
        fit: fit,
        alignment: Alignment.topLeft,
        width: double.infinity,
        height: double.infinity,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      placeholder: (context, url) => fallback,
      errorWidget: (context, url, error) => fallback,
    );
  }
}

class _ListingCover extends StatelessWidget {
  const _ListingCover({required this.title, required this.category});
  final String title;
  final String category;

  Color _color(String value) {
    const colors = [
      Color(0xff235b4b),
      Color(0xff283e5d),
      Color(0xff614658),
      Color(0xff81452b),
      Color(0xff4a5333),
      Color(0xff605239),
    ];
    final seed = value.runes.fold(0, (sum, rune) => (sum * 31 + rune) % 997);
    return colors[seed % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final name = title.trim();
    if (name.isEmpty) {
      final scheme = Theme.of(context).colorScheme;
      return ColoredBox(
        color: scheme.secondaryContainer,
        child: Center(
          child: Icon(Icons.menu_book_rounded,
              size: 40, color: scheme.onSecondaryContainer),
        ),
      );
    }
    final color = switch (category.trim().toLowerCase()) {
      'computer science' => const Color(0xff235b4b),
      'mathematics' => const Color(0xff81452b),
      'engineering' => const Color(0xff283e5d),
      _ => _color(name.toLowerCase()),
    };
    return ExcludeSemantics(
      child: LayoutBuilder(builder: (context, constraints) {
        final small = constraints.maxHeight < 90 || constraints.maxWidth < 108;
        const cream = Color(0xfffff2d5);
        return ClipRect(
            child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color, Color.lerp(color, Colors.black, .32)!],
            ),
          ),
          child: CustomPaint(
            painter: const _CoverArcs(),
            child: small
                ? const Center(
                    child: Icon(Icons.auto_stories_outlined,
                        color: cream, size: 26))
                : Padding(
                    padding: const EdgeInsets.fromLTRB(13, 12, 14, 31),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.isEmpty
                              ? 'CAMPUS SHELF'
                              : category.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: cream.withValues(alpha: .85),
                            fontSize: 8,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: cream,
                                  fontSize:
                                      constraints.maxWidth > 205 ? 22 : 15,
                                  fontWeight: FontWeight.w800,
                                  height: 1.08,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ));
      }),
    );
  }
}

class _CoverArcs extends CustomPainter {
  const _CoverArcs();

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = const Color(0x7fffe7ac)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final corner = Offset(size.width * .91, size.height * 1.06);
    for (final portion in [.44, .56, .68]) {
      canvas.drawCircle(corner, size.shortestSide * portion, ink);
    }
    canvas.drawLine(
      Offset(13, size.height * .68),
      Offset(39, size.height * .68),
      ink,
    );
  }

  @override
  bool shouldRepaint(covariant _CoverArcs oldDelegate) => false;
}
