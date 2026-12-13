import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/book.dart';
import '../../widgets/book_image.dart';

/// Wait for the first response only. A quiet live Firestore stream after data
/// arrives is normal and must not switch an already loaded page into an error.
class MyListingsController extends ChangeNotifier {
  MyListingsController(this.load, {this.wait = const Duration(seconds: 12)}) {
    retry();
  }

  final Stream<List<Book>> Function() load;
  final Duration wait;
  StreamSubscription<List<Book>>? _subscription;
  Timer? _firstResponse;
  int _generation = 0;
  List<Book>? books;
  Object? error;
  bool loading = true;

  void retry() {
    final generation = ++_generation;
    _firstResponse?.cancel();
    unawaited(_subscription?.cancel());
    loading = true;
    error = null;
    notifyListeners();
    _firstResponse = Timer(wait, () {
      if (generation != _generation || !loading) return;
      loading = false;
      error = TimeoutException('My Listings did not respond.', wait);
      notifyListeners();
      // Keep listening: if the connection recovers, update automatically.
    });
    try {
      _subscription = load().listen((items) {
        if (generation != _generation) return;
        _firstResponse?.cancel();
        loading = false;
        error = null;
        books = List.unmodifiable(items);
        notifyListeners();
      }, onError: (Object cause) {
        if (generation != _generation) return;
        _firstResponse?.cancel();
        loading = false;
        error = cause;
        notifyListeners();
      }, onDone: () {
        if (generation != _generation || !loading) return;
        _firstResponse?.cancel();
        loading = false;
        error =
            StateError('The listings connection closed before returning data.');
        notifyListeners();
      });
    } catch (cause) {
      _firstResponse?.cancel();
      loading = false;
      error = cause;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _generation++;
    _firstResponse?.cancel();
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

class MyListingsView extends StatelessWidget {
  const MyListingsView(
      {super.key,
      required this.controller,
      required this.onSell,
      required this.onOpen,
      required this.onEdit,
      required this.onDelete,
      required this.deleting});
  final MyListingsController controller;
  final VoidCallback onSell;
  final ValueChanged<Book> onOpen, onEdit, onDelete;
  final Set<String> deleting;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final items = controller.books;
          final c = Theme.of(context).colorScheme;
          return RefreshIndicator(
            onRefresh: () async {
              controller.retry();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Text('Your bookshelf',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                const Text(
                    'Manage the books you’ve listed for sale, swap, or donation.'),
                const SizedBox(height: 18),
                if (controller.loading) const LinearProgressIndicator(),
                if (controller.error != null)
                  Card(
                      child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.cloud_off_outlined, color: c.error),
                          const SizedBox(height: 8),
                          Text('Couldn’t load your listings',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(controller.error is TimeoutException
                              ? 'The connection is taking too long. Check your internet and try again.'
                              : 'Check your connection and account access, then try again.'),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                              onPressed: controller.retry,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Retry')),
                        ]),
                  )),
                if (items?.isEmpty == true &&
                    !controller.loading &&
                    controller.error == null)
                  Card(
                      child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(children: [
                      CircleAvatar(
                          radius: 29,
                          backgroundColor: c.primaryContainer,
                          foregroundColor: c.onPrimaryContainer,
                          child: const Icon(Icons.auto_stories_outlined)),
                      const SizedBox(height: 14),
                      Text('No listings yet',
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 6),
                      const Text(
                          'Give a book a second life by publishing your first listing.',
                          textAlign: TextAlign.center),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                          onPressed: onSell,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Sell a book')),
                    ]),
                  )),
                if (items != null)
                  for (final book in items)
                    _ManagedListingTile(
                      key: ValueKey(book.bookId),
                      book: book,
                      isDeleting: deleting.contains(book.bookId),
                      onTap: () => onOpen(book),
                      onEdit: () => onEdit(book),
                      onDelete: () => onDelete(book),
                    ),
              ],
            ),
          );
        },
      );
}

class _ManagedListingTile extends StatelessWidget {
  const _ManagedListingTile(
      {required this.book,
      required this.isDeleting,
      required this.onTap,
      required this.onEdit,
      required this.onDelete,
      super.key});
  final Book book;
  final bool isDeleting;
  final VoidCallback onTap, onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final status = book.isDonation
        ? 'Donation'
        : book.isExchange
            ? 'For swap'
            : 'For sale';
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            InkWell(
              onTap: onTap,
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 60,
                    height: 72,
                    child: BookImage(
                        imageUrl: book.imageUrl,
                        title: book.title,
                        category: book.category),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      Text(book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: c.onSurfaceVariant)),
                      const SizedBox(height: 5),
                      Text(
                        book.isExchange || book.isDonation
                            ? status
                            : '$status · ${formatPrice(book.price)}',
                        style: theme.textTheme.labelMedium?.copyWith(
                            color: c.primary, fontWeight: FontWeight.w800),
                      ),
                    ])),
              ]),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: isDeleting
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2)))
                  : Wrap(spacing: 5, children: [
                      TextButton.icon(
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Edit')),
                      TextButton.icon(
                          onPressed: onDelete,
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 17),
                          label: const Text('Delete'),
                          style:
                              TextButton.styleFrom(foregroundColor: c.error)),
                    ]),
            ),
          ])),
    );
  }
}
