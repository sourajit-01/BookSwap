import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../models/book.dart';
import '../../screens/book_details_screen.dart';
import '../../widgets/state_views.dart';
import '../assistant/book_assistant_screen.dart';
import 'chat_seen_state.dart';
import 'chat_widgets.dart';
import 'exchange_panel.dart';

FirebaseFirestore get _db => FirebaseFirestore.instance;
CollectionReference<Map<String, dynamic>> get _chats =>
    _db.collection('market_conversations');

String _asText(Object? value) => value is String ? value : '';
DateTime? _asDate(Object? value) => value is Timestamp ? value.toDate() : null;
DateTime _chatUpdated(Map<String, dynamic> data) =>
    _asDate(data['updatedAt']) ??
    _asDate(data['createdAt']) ??
    DateTime.fromMillisecondsSinceEpoch(0);

String _role(Map<String, dynamic> data, String uid) =>
    data['buyerId'] == uid ? 'Book owner' : 'Interested reader';

String _peerId(Map<String, dynamic> data, String uid) =>
    _asText(data[data['buyerId'] == uid ? 'sellerId' : 'buyerId']);

Stream<QuerySnapshot<Map<String, dynamic>>> _watchMessages(
  DocumentReference<Map<String, dynamic>> doc,
  int limit,
) =>
    doc
        .collection('messages')
        .orderBy('sentAt', descending: true)
        .limit(limit)
        .snapshots(includeMetadataChanges: true);

Future<void> openListingChat(BuildContext context, Book book) async {
  final buyer = FirebaseAuth.instance.currentUser?.uid;
  if (buyer == null || buyer == book.sellerId || book.sellerId.isEmpty) return;
  final doc = _chats.doc('${book.bookId}_$buyer');
  try {
    await _db.runTransaction((transaction) async {
      if ((await transaction.get(doc)).exists) return;
      transaction.set(doc, {
        'bookId': book.bookId,
        'buyerId': buyer,
        'sellerId': book.sellerId,
        'bookTitle': book.title,
        'kind': book.type,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    if (context.mounted) {
      await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => _Conversation(
            doc: doc,
            title: book.title,
            uid: buyer,
            bookId: book.bookId,
            peerId: book.sellerId,
            peerRole: 'Book owner',
            listingKind: book.type),
      ));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content:
            Text('Could not open this conversation. Try again when online.'),
      ));
    }
  }
}

class MarketInbox extends StatefulWidget {
  const MarketInbox({super.key});

  @override
  State<MarketInbox> createState() => _MarketInboxState();
}

class _MarketInboxState extends State<MarketInbox> {
  final _search = TextEditingController();
  late final _uid = FirebaseAuth.instance.currentUser?.uid;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _buying, _selling;
  final _ledger = ChatSeenState.instance;
  Future<Map<String, String>>? _names;
  String _peerSignature = '';

  @override
  void initState() {
    super.initState();
    _resetStreams();
  }

  void _resetStreams() {
    final uid = _uid;
    if (uid == null) return;
    _buying = _chats.where('buyerId', isEqualTo: uid).limit(100).snapshots();
    _selling = _chats.where('sellerId', isEqualTo: uid).limit(100).snapshots();
    _peerSignature = '';
    _names = null;
  }

  Future<Map<String, String>> _fetchNames(List<String> ids) async {
    final names = <String, String>{};
    for (var offset = 0; offset < ids.length; offset += 25) {
      final end = (offset + 25).clamp(0, ids.length);
      try {
        final list = await _db
            .collection(FirestorePaths.users)
            .where(FieldPath.documentId, whereIn: ids.sublist(offset, end))
            .get()
            .timeout(const Duration(seconds: 6));
        for (final row in list.docs) {
          final name = _asText(row.data()['name']).trim();
          if (name.isNotEmpty) names[row.id] = name;
        }
      } catch (_) {
        // A profile lookup isn't required for access to the messages.
      }
    }
    return names;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          IconButton(
            tooltip: 'BookSwap AI Assistant',
            onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute(
              builder: (_) => const BookAssistantScreen(),
            )),
            icon: Icon(Icons.auto_awesome_outlined, color: c.primary),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: uid == null
          ? const EmptyView(
              icon: Icons.lock_outline_rounded,
              title: 'Sign in to see messages',
              message: 'Your conversations will appear here when you sign in.',
            )
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(17, 7, 17, 12),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Find a book or a person',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () => setState(_search.clear),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder(
                  stream: _buying,
                  builder: (context, buy) => StreamBuilder(
                    stream: _selling,
                    builder: (context, sell) {
                      if (buy.hasError || sell.hasError) {
                        return ErrorView(
                          message:
                              'Could not load your conversations. Check your connection and try again.',
                          onRetry: () => setState(_resetStreams),
                        );
                      }
                      if (!buy.hasData || !sell.hasData) {
                        return const LoadingView();
                      }
                      final unique = {
                        for (final row in [
                          ...buy.data!.docs,
                          ...sell.data!.docs
                        ])
                          row.id: row,
                      };
                      final rows = unique.values.toList()
                        ..sort((a, b) => _chatUpdated(b.data())
                            .compareTo(_chatUpdated(a.data())));
                      if (rows.isEmpty) {
                        return const EmptyView(
                          icon: Icons.forum_outlined,
                          title: 'No conversations yet',
                          message:
                              'Open a book listing to message its owner. Replies will appear here.',
                        );
                      }
                      final ids = rows
                          .map((d) => _peerId(d.data(), uid))
                          .where((v) => v.isNotEmpty)
                          .toSet()
                          .toList()
                        ..sort();
                      final signature = ids.join('/');
                      if (_names == null || signature != _peerSignature) {
                        _peerSignature = signature;
                        _names = _fetchNames(ids);
                      }
                      return FutureBuilder(
                        future: _names,
                        builder: (context, people) {
                          final names = people.data ?? const <String, String>{};
                          final visible = rows.where((doc) {
                            final data = doc.data();
                            return chatMatches(_search.text, [
                              _asText(data['bookTitle']),
                              _asText(data['kind']),
                              _role(data, uid),
                              names[_peerId(data, uid)] ?? '',
                            ]);
                          }).toList();
                          if (visible.isEmpty) {
                            if (people.connectionState ==
                                ConnectionState.waiting) {
                              return const LoadingView();
                            }
                            return const EmptyView(
                              icon: Icons.search_off_rounded,
                              title: 'No matching conversations',
                              message:
                                  'Try another book title or participant name.',
                            );
                          }
                          return ListView.separated(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(17, 1, 17, 17),
                            itemCount: visible.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final row = visible[index];
                              final data = row.data();
                              final peerId = _peerId(data, uid);
                              final role = _role(data, uid),
                                  name = names[peerId] ?? '';
                              final title = _asText(data['bookTitle']).isEmpty
                                  ? 'Book listing'
                                  : _asText(data['bookTitle']);
                              return _InboxRow(
                                key: ValueKey(row.id),
                                doc: row.reference,
                                title: title,
                                peerName: name,
                                peerRole: role,
                                uid: uid,
                                ledger: _ledger,
                                onTap: () => Navigator.of(context)
                                    .push<void>(MaterialPageRoute(
                                  builder: (_) => _Conversation(
                                    doc: row.reference,
                                    title: title,
                                    uid: uid,
                                    bookId: _asText(data['bookId']),
                                    peerId: peerId,
                                    peerRole: role,
                                    listingKind: _asText(data['kind']),
                                    peerName: name,
                                  ),
                                )),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ]),
    );
  }
}

class _InboxRow extends StatefulWidget {
  const _InboxRow({
    super.key,
    required this.doc,
    required this.title,
    required this.peerName,
    required this.peerRole,
    required this.uid,
    required this.ledger,
    required this.onTap,
  });
  final DocumentReference<Map<String, dynamic>> doc;
  final String title, peerName, peerRole, uid;
  final ChatSeenState ledger;
  final VoidCallback onTap;

  @override
  State<_InboxRow> createState() => _InboxRowState();
}

class _InboxRowState extends State<_InboxRow> {
  late final _last = _watchMessages(widget.doc, 1);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.ledger.load(widget.uid, widget.doc.id));
    });
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _last,
        builder: (context, snapshot) => ListenableBuilder(
          listenable: widget.ledger,
          builder: (context, _) {
            final message = snapshot.data?.docs.firstOrNull;
            final value = message?.data();
            final sender = _asText(value?['fromUid']),
                timestamp = _asDate(value?['sentAt']);
            final preview = value == null
                ? snapshot.hasError
                    ? 'Preview unavailable'
                    : snapshot.hasData
                        ? 'No messages yet'
                        : 'Loading preview…'
                : '${sender == widget.uid ? 'You: ' : ''}${_asText(value['body']).replaceAll(RegExp(r'\s+'), ' ')}';
            final unread = widget.ledger.isUnread(
                uid: widget.uid,
                conversationId: widget.doc.id,
                senderUid: sender,
                sentAt: timestamp);
            final theme = Theme.of(context);
            final c = theme.colorScheme;
            return Material(
              color: c.surfaceContainerLow,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                    color: unread
                        ? c.primary.withValues(alpha: .54)
                        : c.outlineVariant),
              ),
              child: InkWell(
                onTap: widget.onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(13, 11, 11, 11),
                  child: Row(children: [
                    ChatPeerAvatar(name: widget.peerName),
                    const SizedBox(width: 11),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(
                              widget.peerName.isEmpty
                                  ? widget.peerRole
                                  : widget.peerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall
                                  ?.copyWith(color: c.primary)),
                          Text(preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color:
                                    unread ? c.onSurface : c.onSurfaceVariant,
                                fontWeight:
                                    unread ? FontWeight.w700 : FontWeight.w400,
                              )),
                        ])),
                    const SizedBox(width: 7),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (timestamp != null)
                            Text(
                                chatTimeText(context, timestamp, compact: true),
                                style: theme.textTheme.labelSmall
                                    ?.copyWith(color: c.onSurfaceVariant)),
                          const SizedBox(height: 4),
                          if (unread)
                            Semantics(
                              label: 'Unread message',
                              child:
                                  Icon(Icons.circle, size: 8, color: c.primary),
                            )
                          else
                            Icon(Icons.chevron_right_rounded,
                                size: 16, color: c.onSurfaceVariant),
                        ]),
                  ]),
                ),
              ),
            );
          },
        ),
      );
}

class _Conversation extends StatefulWidget {
  const _Conversation({
    required this.doc,
    required this.title,
    required this.uid,
    required this.bookId,
    required this.peerId,
    required this.peerRole,
    required this.listingKind,
    this.peerName = '',
  });

  final DocumentReference<Map<String, dynamic>> doc;
  final String title, uid, bookId, peerId, peerRole, listingKind, peerName;

  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversation>
    with WidgetsBindingObserver {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  late Stream<QuerySnapshot<Map<String, dynamic>>> _messages;
  late Future<String> _name;
  int _limit = 75;
  String? _newest, _queuedSendId, _queuedText, _failedText;
  DateTime? _latestIncoming;
  bool _away = false, _jump = false, _openingBook = false, _markingSeen = false;
  bool get _nearLatest => !_scroll.hasClients || _scroll.offset < 105;
  bool get _atLatest => !_scroll.hasClients || _scroll.offset < 32;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_handleScroll);
    _messages = _watchMessages(widget.doc, _limit);
    _name = _loadPeerName();
  }

  Future<String> _loadPeerName() async {
    if (widget.peerName.isNotEmpty) return widget.peerName;
    if (widget.peerId.isEmpty) return '';
    try {
      final doc = await _db
          .collection(FirestorePaths.users)
          .doc(widget.peerId)
          .get()
          .timeout(const Duration(seconds: 6));
      return _asText(doc.data()?['name']).trim();
    } catch (_) {
      return '';
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _away = state != AppLifecycleState.resumed;
    if (!_away) _sawLatest();
  }

  void _handleScroll() {
    if (_nearLatest) {
      if (_jump && mounted) setState(() => _jump = false);
      _sawLatest();
    }
  }

  void _sawLatest() {
    final latest = _latestIncoming;
    if (latest == null ||
        _away ||
        !_atLatest ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        _markingSeen) {
      return;
    }
    final ledger = ChatSeenState.instance;
    final seen = ledger.lastSeen(widget.uid, widget.doc.id);
    if (seen != null && !latest.isAfter(seen)) return;
    _markingSeen = true;
    unawaited(
        ledger.markSeen(widget.uid, widget.doc.id, latest).whenComplete(() {
      _markingSeen = false;
      if (mounted && _latestIncoming?.isAfter(latest) == true) _sawLatest();
    }));
  }

  void _toLatest() {
    if (!_scroll.hasClients || !_scroll.position.hasContentDimensions) return;
    if (_scroll.offset > 0.5) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(0);
      } else {
        unawaited(_scroll.animateTo(0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic));
      }
    }
    _sawLatest();
  }

  void _refresh({bool older = false}) {
    setState(() {
      if (older) _limit = (_limit + 75).clamp(0, 375);
      _messages = _watchMessages(widget.doc, _limit);
    });
  }

  void _observe(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    if (docs.isEmpty) return;
    final first = docs.first.id, idBefore = _newest;
    final isNew = idBefore != first;
    final shouldFollow = _nearLatest;
    _newest = first;
    for (final doc in docs) {
      if (doc.data()['fromUid'] == widget.uid) continue;
      final date = _asDate(doc.data()['sentAt']);
      if (date != null &&
          (_latestIncoming == null || date.isAfter(_latestIncoming!))) {
        _latestIncoming = date;
        break;
      }
    }
    final queued = _queuedSendId;
    final local = queued != null && docs.any((doc) => doc.id == queued);
    if (!isNew && !local) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (local) _unlock(queued, clear: true);
      if (shouldFollow) {
        _toLatest();
      } else if (idBefore != null && isNew && !_jump) {
        setState(() => _jump = true);
      }
    });
  }

  void _unlock(String? id, {required bool clear}) {
    if (id == null || _queuedSendId != id || !mounted) return;
    if (clear && _text.text.trim() == _queuedText) _text.clear();
    setState(() {
      _queuedSendId = null;
      _queuedText = null;
    });
  }

  Future<void> _send({String? retry}) async {
    final message = retry ?? _text.text.trim();
    if (_queuedSendId != null || message.isEmpty || message.length > 1000) {
      return;
    }
    final doc = widget.doc.collection('messages').doc();
    setState(() {
      _queuedSendId = doc.id;
      _queuedText = message;
      if (retry != null) _failedText = null;
    });
    try {
      final batch = _db.batch();
      batch.set(doc, {
        'fromUid': widget.uid,
        'body': message,
        'sentAt': FieldValue.serverTimestamp(),
      });
      batch.update(widget.doc, {'updatedAt': FieldValue.serverTimestamp()});
      await batch.commit();
      _unlock(doc.id, clear: true);
    } catch (_) {
      _unlock(doc.id, clear: false);
      if (mounted) {
        setState(() => _failedText = message);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Message could not be sent. Try again.'),
        ));
      }
    }
  }

  Future<void> _openListing() async {
    if (_openingBook || widget.bookId.isEmpty) return;
    setState(() => _openingBook = true);
    String? message;
    try {
      final doc = await _db
          .collection(FirestorePaths.books)
          .doc(widget.bookId)
          .get()
          .timeout(const Duration(seconds: 7));
      if (!mounted) return;
      if (doc.exists) {
        await Navigator.of(context).push<void>(MaterialPageRoute(
          builder: (_) => BookDetailsScreen(book: Book.fromDoc(doc)),
        ));
      } else {
        message = 'This book listing is no longer available.';
      }
    } catch (_) {
      message = 'Could not load the listing. Try again when online.';
    } finally {
      if (mounted) {
        setState(() => _openingBook = false);
        if (message != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
        }
        _sawLatest();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _text.dispose();
    _scroll.removeListener(_handleScroll);
    _scroll.dispose();
    super.dispose();
  }

  Widget _emptyArea(Widget child) => LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: child,
          ),
        ),
      );

  String get _listingLabel => switch (widget.listingKind) {
        'Exchange' => 'Swap listing',
        'Donate' => 'Donation listing',
        'Sell' => 'Book for sale',
        _ => 'Book listing',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: FutureBuilder(
          future: _name,
          builder: (context, snapshot) {
            final name = snapshot.data ?? widget.peerName;
            return Row(children: [
              ChatPeerAvatar(name: name, size: 35),
              const SizedBox(width: 9),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(name.isEmpty ? widget.peerRole : name,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('BOOK CHAT',
                        style: theme.textTheme.labelSmall?.copyWith(
                            color: c.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1)),
                  ])),
            ]);
          },
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 2, 15, 6),
            child: Material(
              color: c.surfaceContainerLow,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: c.outlineVariant)),
              child: ListTile(
                dense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: c.primaryContainer,
                  foregroundColor: c.onPrimaryContainer,
                  child: const Icon(Icons.auto_stories_outlined, size: 17),
                ),
                title: Text(widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                subtitle: Text(_listingLabel),
                trailing: _openingBook
                    ? const SizedBox.square(
                        dimension: 17,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : widget.bookId.isEmpty
                        ? null
                        : const Icon(Icons.open_in_new_rounded, size: 18),
                onTap:
                    _openingBook || widget.bookId.isEmpty ? null : _openListing,
              ),
            ),
          ),
          if (widget.listingKind == 'Exchange')
            ExchangePanel(chat: widget.doc, uid: widget.uid),
          Expanded(
            child: Stack(children: [
              StreamBuilder(
                stream: _messages,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _emptyArea(ErrorView(
                      message: 'Could not load this conversation.',
                      onRetry: _refresh,
                    ));
                  }
                  if (!snapshot.hasData) return const LoadingView();
                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) {
                    return _emptyArea(const EmptyView(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Start the conversation',
                      message:
                          'Ask about the book or arrange collection in a public place.',
                    ));
                  }
                  _observe(docs);
                  final hasOlder = docs.length >= _limit && _limit < 375;
                  return ListView.builder(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    reverse: true,
                    itemCount: docs.length + (hasOlder ? 1 : 0),
                    padding: const EdgeInsets.fromLTRB(16, 7, 16, 11),
                    itemBuilder: (context, i) {
                      if (i == docs.length) {
                        return Center(
                            child: TextButton.icon(
                          onPressed: () => _refresh(older: true),
                          icon: const Icon(Icons.expand_less_rounded),
                          label: const Text('Load older messages'),
                        ));
                      }
                      final doc = docs[i], data = doc.data();
                      final sent = _asDate(data['sentAt']);
                      final previous = i + 1 == docs.length
                          ? null
                          : _asDate(docs[i + 1].data()['sentAt']);
                      return Column(children: [
                        if (sent != null &&
                            !DateUtils.isSameDay(
                                sent.toLocal(), previous?.toLocal()))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Text(
                                MaterialLocalizations.of(context)
                                    .formatMediumDate(sent.toLocal()),
                                style: theme.textTheme.labelSmall
                                    ?.copyWith(color: c.onSurfaceVariant)),
                          ),
                        ChatMessageBubble(
                          key: ValueKey(doc.id),
                          mine: data['fromUid'] == widget.uid,
                          body: _asText(data['body']),
                          sentAt: sent,
                          pending: doc.metadata.hasPendingWrites,
                        ),
                      ]);
                    },
                  );
                },
              ),
              if (_jump)
                Positioned(
                  bottom: 8,
                  right: 16,
                  child: FilledButton.tonalIcon(
                    onPressed: _toLatest,
                    icon: const Icon(Icons.arrow_downward_rounded),
                    label: const Text('Latest messages'),
                  ),
                ),
            ]),
          ),
          if (_failedText case final failed?)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Icon(Icons.info_outline_rounded, color: c.error, size: 16),
                const SizedBox(width: 7),
                const Expanded(child: Text('A message wasn’t sent.')),
                TextButton(
                    onPressed: _queuedSendId != null
                        ? null
                        : () => _send(retry: failed),
                    child: const Text('Retry')),
                IconButton(
                  tooltip: 'Dismiss send error',
                  onPressed: () => setState(() => _failedText = null),
                  icon: const Icon(Icons.close_rounded),
                ),
              ]),
            ),
          Material(
            color: c.surface,
            child: DecoratedBox(
              decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.outlineVariant))),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 8, 13, 10),
                child:
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                      child: TextField(
                    controller: _text,
                    maxLength: 1000,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                        hintText: 'Write a message…', counterText: ''),
                  )),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _text,
                    builder: (context, value, _) => IconButton.filled(
                      tooltip: 'Send message',
                      onPressed:
                          _queuedSendId != null || value.text.trim().isEmpty
                              ? null
                              : () => _send(),
                      icon: _queuedSendId == null
                          ? const Icon(Icons.send_rounded)
                          : const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
