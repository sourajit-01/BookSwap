import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_exception.dart';
import '../features/marketplace/market_inbox.dart';
import '../core/formatters.dart';
import '../models/app_user.dart';
import '../models/book.dart';
import '../services/book_service.dart';
import '../services/favorite_service.dart';
import '../services/user_service.dart';
import '../widgets/book_image.dart';
import '../widgets/state_views.dart';
import '../widgets/ui_helpers.dart';

/// Full details of one listing, with favorite and contact-seller actions.
class BookDetailsScreen extends StatefulWidget {
  const BookDetailsScreen({super.key, required this.book});

  /// Shown immediately while the live copy loads.
  final Book book;

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  final _favoriteService = FavoriteService();
  final _userService = UserService();

  late final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  late final Stream<Book?> _bookStream = BookService().watchBook(
    widget.book.bookId,
  );
  late final Future<AppUser?> _sellerFuture = _userService.getUser(
    widget.book.sellerId,
  );
  late final Stream<bool>? _favoriteStream = _uid == null
      ? null
      : _favoriteService.watchIsFavorite(_uid, widget.book.bookId);

  bool _favoriteBusy = false;

  Future<void> _toggleFavorite(bool isFavorite) async {
    final uid = _uid;
    if (uid == null || _favoriteBusy) return;

    setState(() => _favoriteBusy = true);
    try {
      if (isFavorite) {
        await _favoriteService.removeFavorite(uid, widget.book.bookId);
        if (mounted) showAppSnackBar(context, 'Removed from saved books');
      } else {
        await _favoriteService.addFavorite(uid, widget.book.bookId);
        if (mounted) showAppSnackBar(context, 'Saved to your favorites');
      }
    } catch (error) {
      if (mounted) showAppSnackBar(context, errorMessage(error), isError: true);
    } finally {
      if (mounted) setState(() => _favoriteBusy = false);
    }
  }

  /// Opens the email app addressed to the seller. If no email app is
  /// available, copies the address instead so the buyer can still reach out.
  Future<void> _contactSeller(Book book) async {
    if (book.isStarter) return;
    try {
      final seller = await _sellerFuture;
      final email = seller?.email ?? '';
      if (email.isEmpty) {
        if (mounted) {
          showAppSnackBar(
            context,
            'The seller has no contact email.',
            isError: true,
          );
        }
        return;
      }

      final subject = Uri.encodeComponent('BookSwap: ${book.title}');
      final body = Uri.encodeComponent(
        'Hi ${seller?.name ?? ''},\n\nI saw your listing "${book.title}" on '
        'BookSwap and I am interested. Is it still available?',
      );
      final uri = Uri.parse('mailto:$email?subject=$subject&body=$body');

      var opened = false;
      try {
        opened = await launchUrl(uri);
      } catch (_) {
        opened = false;
      }

      if (!opened) {
        await Clipboard.setData(ClipboardData(text: email));
        if (mounted) {
          showAppSnackBar(
            context,
            'No email app found. Copied $email to your clipboard.',
          );
        }
      }
    } catch (error) {
      if (mounted) showAppSnackBar(context, errorMessage(error), isError: true);
    }
  }

  late final Stream<List<Book>> _related =
      BookService().watchMarketplaceBooks();

  Future<void> _copyListing(Book book) async {
    if (book.isStarter) {
      final author = book.author.isEmpty ? '' : ' by ${book.author}';
      await Clipboard.setData(ClipboardData(
          text: '${book.title}$author · BookSwap sample (not a live listing)'));
      if (mounted) showAppSnackBar(context, 'Sample title copied.');
      return;
    }
    final terms = book.isDonation
        ? 'Free donation'
        : book.isExchange
            ? 'Exchange'
            : formatPrice(book.price);
    await Clipboard.setData(ClipboardData(
        text:
            '${book.title} by ${book.author} · $terms · ${book.location} · BookSwap'));
    if (mounted) {
      showAppSnackBar(context,
          'Listing summary copied. Paste it wherever you want to share.');
    }
  }

  Future<void> _showCover(Book book) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(book.title),
          content: SizedBox(
              width: 520,
              child: AspectRatio(
                aspectRatio: 1,
                child: InteractiveViewer(
                    child: BookImage(
                        imageUrl: book.imageUrl,
                        title: book.title,
                        coverAsset: book.coverAsset,
                        category: book.category,
                        fit: BoxFit.contain)),
              )),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'))
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Book?>(
      stream: _bookStream,
      initialData: widget.book,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView(message: errorMessage(snapshot.error)),
          );
        }

        final book = snapshot.data;
        if (book == null) {
          // The seller deleted the listing while we were looking at it.
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(
              icon: Icons.book_outlined,
              title: 'Listing no longer available',
              message: 'The seller has removed this book.',
            ),
          );
        }
        return _buildDetails(context, book);
      },
    );
  }

  Widget _buildDetails(BuildContext context, Book book) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isOwner = book.isOwnedBy(_uid);

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: const Text('Book details'),
        actions: [
          IconButton(
              tooltip: 'Copy listing to share',
              onPressed: () => _copyListing(book),
              icon: const Icon(Icons.ios_share_rounded)),
          if (!isOwner && !book.isStarter)
            IconButton(
              tooltip: 'Email owner',
              onPressed: () => _contactSeller(book),
              icon: const Icon(Icons.mail_outline),
            ),
          if (_favoriteStream != null)
            StreamBuilder<bool>(
              stream: _favoriteStream,
              builder: (context, favSnapshot) {
                final isFavorite = favSnapshot.data ?? false;
                return IconButton(
                  tooltip: isFavorite ? 'Remove from saved' : 'Save book',
                  onPressed:
                      _favoriteBusy ? null : () => _toggleFavorite(isFavorite),
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite ? scheme.error : null,
                  ),
                );
              },
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              GestureDetector(
                onTap: book.hasCover ? () => _showCover(book) : null,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(25),
                  child: Hero(
                    tag: 'book-cover-${book.bookId}',
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Stack(fit: StackFit.expand, children: [
                        BookImage(
                            imageUrl: book.imageUrl,
                            title: book.title,
                            coverAsset: book.coverAsset,
                            category: book.category),
                        if (book.hasCover)
                          const Positioned(
                            right: 12,
                            bottom: 12,
                            child: CircleAvatar(
                                backgroundColor: Color(0x9e10392e),
                                foregroundColor: Colors.white,
                                radius: 19,
                                child:
                                    Icon(Icons.zoom_out_map_rounded, size: 18)),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
              if (book.isStarter) ...[
                const SizedBox(height: 12),
                Card(
                  color: scheme.surfaceContainerLow,
                  child: const ListTile(
                    leading: Icon(Icons.auto_stories_outlined),
                    title: Text('Sample catalog entry'),
                    subtitle:
                        Text('For browsing and saving. Not an active listing.'),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    !book.starterTypeKnown
                        ? 'Reference title'
                        : book.isDonation
                            ? 'Free donation'
                            : book.isExchange
                                ? 'Open to exchange'
                                : formatPrice(book.price),
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(color: scheme.primary),
                  ),
                  if (!book.isDonation &&
                      !book.isExchange &&
                      book.discountPercent != null) ...[
                    if (book.originalPrice != null)
                      Text(formatPrice(book.originalPrice!),
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            decoration: TextDecoration.lineThrough,
                          )),
                    Chip(
                        label: Text('${book.discountPercent}% off'),
                        backgroundColor: scheme.secondaryContainer),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                book.title,
                style: theme.textTheme.headlineSmall,
              ),
              if (book.author.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  'by ${book.author}',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (book.isbn.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                    '${book.isStarter ? 'Sample ISBN' : 'ISBN'}: ${book.isbn}'),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (book.category.isNotEmpty)
                    Chip(
                      avatar: const Icon(Icons.category_outlined, size: 18),
                      label: Text(book.category),
                    ),
                  if (book.condition.isNotEmpty)
                    Chip(
                      avatar: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: Text('Condition: ${book.condition}'),
                    ),
                  if (book.starterTypeKnown)
                    Chip(
                      avatar: Icon(
                        book.isExchange
                            ? Icons.swap_horiz
                            : Icons.sell_outlined,
                        size: 18,
                      ),
                      label: Text(book.type),
                    ),
                ],
              ),
              if (book.location.isNotEmpty) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, color: scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        book.isStarter
                            ? 'Sample pickup: ${book.location}'
                            : book.location,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ],
              if (book.description.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Description',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(book.description, style: theme.textTheme.bodyLarge),
              ],
              if (!book.isStarter) ...[
                const SizedBox(height: 20),
                Text(
                  'Seller',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _SellerCard(future: _sellerFuture, listedOn: book.createdAt),
              ],
              if (book.deliveryPreference?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 16),
                Card(
                    child: ListTile(
                  leading: const Icon(Icons.handshake_outlined),
                  title: const Text('Handover preferences'),
                  subtitle: Text(book.deliveryPreference!),
                )),
              ],
              StreamBuilder<List<Book>>(
                stream: _related,
                builder: (context, snapshot) {
                  final matches = (snapshot.data ?? const <Book>[])
                      .where((b) =>
                          b.category == book.category &&
                          b.bookId != book.bookId)
                      .take(3)
                      .toList();
                  if (matches.isEmpty) return const SizedBox.shrink();
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 18),
                        Text('More in ${book.category}',
                            style: theme.textTheme.titleLarge),
                        for (final other in matches)
                          Card(
                              child: ListTile(
                            leading: const Icon(Icons.auto_stories_outlined),
                            title: Text(other.title,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(other.author),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                    builder: (_) =>
                                        BookDetailsScreen(book: other))),
                          )),
                      ]);
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: book.isStarter
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: isOwner
                    ? const OutlinedButton(
                        onPressed: null,
                        child: Text('This is your listing'),
                      )
                    : FilledButton.icon(
                        onPressed: () => openListingChat(context, book),
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Message owner'),
                      ),
              ),
            ),
    );
  }
}

/// Seller name + listing date. Loads the seller's profile from Firestore.
class _SellerCard extends StatelessWidget {
  const _SellerCard({required this.future, required this.listedOn});

  final Future<AppUser?> future;
  final DateTime listedOn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      child: FutureBuilder<AppUser?>(
        future: future,
        builder: (context, snapshot) {
          final loading = snapshot.connectionState == ConnectionState.waiting;
          final name = loading
              ? 'Loading…'
              : (snapshot.data?.name.isNotEmpty ?? false)
                  ? snapshot.data!.name
                  : 'BookSwap member';

          return ListTile(
            leading: CircleAvatar(
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
              child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
            ),
            title: Text(name),
            subtitle: Text('Listed on ${formatDate(listedOn)}'),
          );
        },
      ),
    );
  }
}
