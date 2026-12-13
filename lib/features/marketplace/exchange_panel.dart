import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_exception.dart';
import '../../models/book.dart';
import '../../services/book_service.dart';

class ExchangePanel extends StatelessWidget {
  const ExchangePanel({super.key, required this.chat, required this.uid});
  final DocumentReference<Map<String, dynamic>> chat;
  final String uid;

  Future<void> _choose(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> offer,
  ) async {
    final books = BookService().watchBooksBySeller(uid);
    final selected = await showModalBottomSheet<Book>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: StreamBuilder<List<Book>>(
          stream: books,
          builder: (context, snap) {
            if (snap.hasError) {
              return const ListTile(title: Text('Could not load your books.'));
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final usable = snap.data!.where((book) => book.isExchange).toList();
            if (usable.isEmpty) {
              return const ListTile(
                title: Text('List a book for exchange first.'),
              );
            }
            return ListView(
              children: [
                const ListTile(title: Text('Choose a book to offer')),
                for (final book in usable)
                  ListTile(
                    title: Text(book.title),
                    subtitle: Text(book.author),
                    onTap: () => Navigator.pop(context, book),
                  ),
              ],
            );
          },
        ),
      ),
    );
    if (selected == null || !context.mounted) return;
    try {
      await offer.set({
        'offeredBookId': selected.bookId,
        'offeredBookTitle': selected.title,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not send the offer. Check your listing and try again.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _transition(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> offer,
    String status,
  ) async {
    try {
      await offer.update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorMessage(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // StreamBuilder will preserve subscribed state across parent rebuilds only
    // if its widget owns the stream; keep the panel out of the message rebuilds.
    return _ExchangeContent(
      chat: chat,
      uid: uid,
      choose: _choose,
      transition: _transition,
    );
  }
}

class _ExchangeContent extends StatefulWidget {
  const _ExchangeContent({
    required this.chat,
    required this.uid,
    required this.choose,
    required this.transition,
  });
  final DocumentReference<Map<String, dynamic>> chat;
  final String uid;
  final Future<void> Function(
    BuildContext,
    DocumentReference<Map<String, dynamic>>,
  ) choose;
  final Future<void> Function(
    BuildContext,
    DocumentReference<Map<String, dynamic>>,
    String,
  ) transition;
  @override
  State<_ExchangeContent> createState() => _ExchangeContentState();
}

class _ExchangeContentState extends State<_ExchangeContent> {
  late final _chat = widget.chat.snapshots();
  late final _offerRef = widget.chat.collection('exchange').doc('current');
  late final _offer = _offerRef.snapshots();

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _chat,
        builder: (context, chat) {
          final data = chat.data?.data();
          if (data == null || data['kind'] != 'Exchange') {
            return const SizedBox.shrink();
          }
          final buyer = data['buyerId'] == widget.uid;
          return StreamBuilder(
            stream: _offer,
            builder: (context, snap) {
              if (snap.hasError || !snap.hasData) {
                return const SizedBox.shrink();
              }
              final offer = snap.data!.data();
              if (offer == null && !buyer) return const SizedBox.shrink();
              final status = offer?['status'];
              Widget action(String text, String next) => TextButton(
                    onPressed: () =>
                        widget.transition(context, _offerRef, next),
                    child: Text(text),
                  );
              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 3, 12, 0),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 5, 12, 5),
                    child: Row(
                      children: [
                        const Icon(Icons.swap_horiz_rounded),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            offer == null
                                ? 'Offer a book in exchange'
                                : '${offer['offeredBookTitle']} · $status',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (offer == null)
                          TextButton(
                            onPressed: () => widget.choose(context, _offerRef),
                            child: const Text('Make offer'),
                          ),
                        if (status == 'pending' && buyer)
                          action('Cancel', 'cancelled'),
                        if (status == 'pending' && !buyer)
                          PopupMenuButton<String>(
                            tooltip: 'Respond to exchange',
                            onSelected: (value) =>
                                widget.transition(context, _offerRef, value),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'accepted',
                                child: Text('Accept'),
                              ),
                              PopupMenuItem(
                                value: 'rejected',
                                child: Text('Decline'),
                              ),
                            ],
                          ),
                        if (status == 'accepted' && buyer)
                          action('Handed over', 'buyer_confirmed'),
                        if (status == 'buyer_confirmed' && !buyer)
                          action('Confirm', 'completed'),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
}
