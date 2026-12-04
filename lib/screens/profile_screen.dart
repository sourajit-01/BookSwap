import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/app_exception.dart';
import '../core/formatters.dart';
import '../models/app_user.dart';
import '../models/book.dart';
import '../services/auth_service.dart';
import '../services/book_service.dart';
import '../services/user_service.dart';
import '../widgets/my_listing_tile.dart';
import '../widgets/state_views.dart';
import '../widgets/ui_helpers.dart';
import 'add_edit_book_screen.dart';
import 'book_details_screen.dart';

/// Profile tab: account info, "My Listings" (edit / delete) and log out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  final _bookService = BookService();

  final User _user = FirebaseAuth.instance.currentUser!;
  late final Stream<AppUser?> _profileStream = UserService().watchUser(_user.uid);
  late Stream<List<Book>> _myBooksStream;

  /// Ids of listings currently being deleted (shows a spinner on them).
  final Set<String> _deletingIds = {};

  @override
  void initState() {
    super.initState();
    _myBooksStream = _bookService.watchBooksBySeller(_user.uid);
  }

  Future<void> _logout() async {
    final confirmed = await confirmDialog(
      context,
      title: 'Log out?',
      message: 'You will need to log in again to use BookSwap.',
      confirmLabel: 'Log out',
    );
    if (!confirmed) return;

    try {
      // AuthGate notices the change and shows the login screen.
      await _authService.signOut();
    } catch (error) {
      if (mounted) showAppSnackBar(context, errorMessage(error), isError: true);
    }
  }

  void _openDetails(Book book) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BookDetailsScreen(book: book)),
    );
  }

  void _editBook(Book book) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AddEditBookScreen(book: book)),
    );
  }

  Future<void> _deleteBook(Book book) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Delete listing?',
      message: '"${book.title}" will be removed for everyone. This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed) return;

    setState(() => _deletingIds.add(book.bookId));
    try {
      await _bookService.deleteBook(book);
      if (mounted) showAppSnackBar(context, 'Listing deleted');
    } catch (error) {
      if (mounted) showAppSnackBar(context, errorMessage(error), isError: true);
    } finally {
      if (mounted) setState(() => _deletingIds.remove(book.bookId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _buildUserCard(),
              const SizedBox(height: 24),
              Text(
                'My listings',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              _buildMyListings(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StreamBuilder<AppUser?>(
      stream: _profileStream,
      builder: (context, snapshot) {
        // Use the Firestore profile; fall back to Firebase Auth data while it
        // loads (or if the profile document is missing).
        final profile = snapshot.data;
        final name = (profile?.name.isNotEmpty ?? false)
            ? profile!.name
            : (_user.displayName ?? 'BookSwap member');
        final email = (profile?.email.isNotEmpty ?? false)
            ? profile!.email
            : (_user.email ?? '');

        return Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          color: scheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      if (profile != null)
                        Text(
                          'Member since ${formatDate(profile.createdAt)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMyListings() {
    return StreamBuilder<List<Book>>(
      stream: _myBooksStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: errorMessage(snapshot.error),
            onRetry: () => setState(() {
              _myBooksStream = _bookService.watchBooksBySeller(_user.uid);
            }),
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: LoadingView(),
          );
        }

        final books = snapshot.data!;
        if (books.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: EmptyView(
              icon: Icons.library_books_outlined,
              title: 'You have no listings',
              message: 'Books you list from the Sell tab appear here.',
            ),
          );
        }

        return Column(
          children: [
            for (final book in books)
              MyListingTile(
                key: ValueKey(book.bookId),
                book: book,
                isDeleting: _deletingIds.contains(book.bookId),
                onTap: () => _openDetails(book),
                onEdit: () => _editBook(book),
                onDelete: () => _deleteBook(book),
              ),
          ],
        );
      },
    );
  }
}
