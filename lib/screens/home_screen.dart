import 'package:flutter/material.dart';

import '../core/app_exception.dart';
import '../core/constants.dart';
import '../models/book.dart';
import '../services/book_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_text_field.dart';
import '../widgets/book_grid.dart';
import '../widgets/category_chips.dart';
import '../widgets/state_views.dart';
import 'book_details_screen.dart';

/// Home tab: search box, category chips and the newest listings.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _bookService = BookService();
  final _searchController = TextEditingController();

  late Stream<List<Book>> _booksStream;
  String _query = '';
  String _category = AppConstants.allCategories;

  @override
  void initState() {
    super.initState();
    _booksStream = _bookService.watchAllBooks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Applies the search text and the selected category to the full list.
  List<Book> _applyFilters(List<Book> books) {
    final query = _query.trim().toLowerCase();

    return books.where((book) {
      final matchesCategory =
          _category == AppConstants.allCategories || book.category == _category;
      final matchesQuery = query.isEmpty ||
          book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  void _openDetails(Book book) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BookDetailsScreen(book: book)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            const AppLogo(size: 32),
            const SizedBox(width: 10),
            Text(
              AppConstants.appName,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() => _query = value),
              decoration: appInputDecoration(
                context,
                hint: 'Search by title or author',
                icon: Icons.search,
                suffix: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          CategoryChips(
            selected: _category,
            onSelected: (category) => setState(() => _category = category),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<Book>>(
              stream: _booksStream,
              builder: (context, snapshot) {
                // 1) Error state
                if (snapshot.hasError) {
                  return ErrorView(
                    message: errorMessage(snapshot.error),
                    onRetry: () => setState(() {
                      _booksStream = _bookService.watchAllBooks();
                    }),
                  );
                }

                // 2) Loading state
                if (!snapshot.hasData) return const LoadingView();

                final allBooks = snapshot.data!;
                final books = _applyFilters(allBooks);

                // 3) Empty states
                if (allBooks.isEmpty) {
                  return const EmptyView(
                    icon: Icons.menu_book_outlined,
                    title: 'No books listed yet',
                    message: 'Be the first: tap Sell to list a book.',
                  );
                }
                if (books.isEmpty) {
                  return const EmptyView(
                    icon: Icons.search_off,
                    title: 'No matching books',
                    message: 'Try another title, author or category.',
                  );
                }

                // 4) Data state
                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          'Recent books',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: SliverBookGrid(
                        books: books,
                        onBookTap: _openDetails,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
