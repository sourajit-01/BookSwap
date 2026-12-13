import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_exception.dart';
import '../models/book.dart';
import '../services/favorite_service.dart';
import '../widgets/book_grid.dart';
import '../widgets/state_views.dart';
import '../widgets/ui_helpers.dart';
import 'book_details_screen.dart';

/// Saved tab: the books the user has favorited.
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  final _favoriteService = FavoriteService();
  final String _uid = FirebaseAuth.instance.currentUser!.uid;

  late Stream<List<Book>> _savedStream;

  @override
  void initState() {
    super.initState();
    _savedStream = _favoriteService.watchFavoriteBooks(_uid);
  }

  Future<void> _unfavorite(Book book) async {
    try {
      await _favoriteService.removeFavorite(_uid, book.bookId);
      if (mounted) showAppSnackBar(context, 'Removed from saved books');
    } catch (error) {
      if (mounted) showAppSnackBar(context, errorMessage(error), isError: true);
    }
  }

  void _openDetails(Book book) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BookDetailsScreen(book: book)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: const Text('Saved books'),
      ),
      body: StreamBuilder<List<Book>>(
        stream: _savedStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(
              message: errorMessage(snapshot.error),
              onRetry: () => setState(() {
                _savedStream = _favoriteService.watchFavoriteBooks(_uid);
              }),
            );
          }
          if (!snapshot.hasData) return const LoadingView();

          final books = snapshot.data!;
          if (books.isEmpty) {
            return const EmptyView(
              icon: Icons.favorite_border,
              title: 'No saved books yet',
              message: 'Tap the heart on a book to keep it here.',
            );
          }

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverBookGrid(
                  books: books,
                  onBookTap: _openDetails,
                  // A heart on each photo to un-favorite quickly.
                  overlayBuilder: (book) => IconButton.filledTonal(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Remove from saved',
                    onPressed: () => _unfavorite(book),
                    icon: Icon(Icons.favorite, color: scheme.error),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
