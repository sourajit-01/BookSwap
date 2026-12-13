import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/book.dart';
import '../../services/starter_catalog.dart';
import 'book_supabase_ai.dart';

/// Configured separately from the client, so there is no Gemini key here.
class BookAssistantScreen extends StatefulWidget {
  const BookAssistantScreen({super.key});

  @override
  State<BookAssistantScreen> createState() => _BookAssistantScreenState();
}

final _configuredUrl = bookAiEndpoint(bookAiSupabaseOrigin);

class _BookAssistantScreenState extends State<BookAssistantScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _http = http.Client();
  final _turns = <_Turn>[];
  User? _user;
  bool _sending = false;
  bool _loading = true;
  String? _failedQuestion;
  String? _error;
  String? _historyNotice;
  var _generation = 0;

  static const _starters = [
    'Find engineering books under ₹500',
    'Suggest a beginner programming book',
    'How can I donate old textbooks?',
    'Help me describe a used book',
  ];

  Uri? get _endpoint => _configuredUrl;

  DocumentReference<Map<String, dynamic>>? get _thread {
    final user = _user;
    if (user == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('assistant_threads')
        .doc('default');
  }

  @override
  void initState() {
    super.initState();
    // An unconfigured preview intentionally does not initialize/access Auth.
    if (_endpoint != null && FirebaseAuth.instance.currentUser != null) {
      _user = FirebaseAuth.instance.currentUser;
      unawaited(_load());
    } else {
      _loading = false;
    }
  }

  Future<void> _load() async {
    final version = _generation;
    try {
      final snap = await _thread?.get().timeout(const Duration(seconds: 8));
      final data = snap?.data()?['messages'];
      if (!mounted || version != _generation) return;
      if (data is List) {
        _turns.addAll(data.take(20).map(_Turn.decode).whereType<_Turn>());
      }
    } catch (_) {
      if (mounted && version == _generation) {
        _historyNotice = 'Saved history is unavailable. You can still chat.';
      }
    } finally {
      if (mounted && version == _generation) {
        setState(() => _loading = false);
        _goBottom();
      }
    }
  }

  Future<void> _save() async {
    final thread = _thread;
    final version = _generation;
    if (thread == null || _historyNotice != null) return;
    try {
      await thread.set({
        'messages': _turns.reversed
            .take(20)
            .toList()
            .reversed
            .map((turn) => turn.toMap())
            .toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 7));
    } catch (_) {
      if (mounted && version == _generation) {
        setState(
          () => _historyNotice =
              'Couldn’t save this conversation. It remains visible here.',
        );
      }
    }
  }

  void _goBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
          );
        }
      });

  Future<void> _clear() async {
    if (_sending) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear assistant history?'),
        content: const Text('This deletes your saved AI conversation.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear history'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final version = ++_generation;
    setState(() => _loading = true);
    try {
      await _thread?.delete().timeout(const Duration(seconds: 7));
      if (!mounted || version != _generation) return;
      setState(() {
        _turns.clear();
        _error = null;
        _failedQuestion = null;
        _historyNotice = null;
      });
    } catch (_) {
      if (mounted && version == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Couldn’t clear saved history. Try again online.'),
          ),
        );
      }
    } finally {
      if (mounted && version == _generation) setState(() => _loading = false);
    }
  }

  Future<void> _send(String value, {bool retry = false}) async {
    final prompt = value.trim();
    final user = _user;
    final endpoint = _endpoint;
    if (_sending ||
        _loading ||
        user == null ||
        endpoint == null ||
        prompt.isEmpty ||
        prompt.length > 1500) {
      return;
    }
    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      setState(() => _error = 'Sign in again before continuing this chat.');
      return;
    }
    _text.clear();
    if (!retry &&
        _failedQuestion != null &&
        _turns.isNotEmpty &&
        _turns.last.isUser &&
        _turns.last.text == _failedQuestion) {
      _turns.removeLast();
    }
    setState(() {
      _error = null;
      _failedQuestion = null;
      _sending = true;
      if (!retry) _turns.add(_Turn(true, prompt));
    });
    _goBottom();
    try {
      final token =
          await user.getIdToken(true).timeout(const Duration(seconds: 10));
      if (token == null || token.isEmpty) {
        throw const _AssistantError('Sign in again to use the assistant.');
      }
      final response = await requestBookAi(
        _http,
        endpoint,
        token,
        prompt,
      ).timeout(const Duration(seconds: 46));
      final Object? decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const _AssistantError('Unexpected response from the assistant.');
      }
      if (response.statusCode != 200) {
        final message = decoded['error'];
        throw _AssistantError(
          message is String && message.length < 250
              ? message
              : 'The assistant couldn’t answer. Try again.',
        );
      }
      final answer = decoded['answer'];
      if (answer is! String || answer.trim().isEmpty) {
        throw const _AssistantError('No answer came back. Try again.');
      }
      final matches = await _localRecommendations(prompt);
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }
      setState(() => _turns.add(_Turn(false, answer.trim(), matches)));
      await _save();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _failedQuestion = prompt;
        _error = error is _AssistantError
            ? error.message
            : error is TimeoutException
                ? 'The request took too long. Try again.'
                : 'Couldn’t connect to the assistant. Check your connection.';
      });
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _goBottom();
      }
    }
  }

  Future<List<_Recommendation>> _localRecommendations(String prompt) async {
    List<Book> samples = const [];
    List<Book> live = const [];
    try {
      samples = await StarterCatalog.bundled();
    } catch (_) {
      // The bundled catalog is optional, so a failure never blocks the reply.
    }
    try {
      final query = await FirebaseFirestore.instance
          .collection(FirestorePaths.books)
          .limit(120)
          .get()
          .timeout(const Duration(seconds: 4));
      live = [
        for (final row in query.docs)
          if (_recommendable(row.data()) && !Book.isStarterId(row.id))
            Book.fromDoc(row),
      ];
    } catch (_) {
      // Catalog cards are optional, and the bundled catalog still works.
    }
    return bookAiLocalMatches(prompt, [...live, ...samples])
        .map(
          (book) => _Recommendation(
            book.title,
            book.author,
            book.isExchange ? 'Swap' : book.type,
            book.type == AppConstants.typeSell ? book.price : null,
            book.isStarter,
          ),
        )
        .toList();
  }

  bool _recommendable(Map<String, dynamic> values) {
    String field(String key) =>
        (values[key] is String ? values[key] as String : '')
            .trim()
            .toLowerCase();
    const inactive = {
      'sold',
      'swapped',
      'donated',
      'removed',
      'closed',
      'inactive',
      'archived',
      'hidden',
      'reserved',
      'draft',
      'sold out',
      'pending',
      'unavailable',
      'deleted',
      'private',
      'disabled',
    };
    final type = values['type'];
    final price = values['price'];
    return field('title').isNotEmpty &&
        values['deleted'] != true &&
        values['archived'] != true &&
        values['isArchived'] != true &&
        !inactive.contains(field('status').replaceAll(RegExp(r'[_-]'), ' ')) &&
        !{
          'private',
          'unlisted',
          'hidden',
          'draft',
        }.contains(field('visibility')) &&
        {
          AppConstants.typeSell,
          AppConstants.typeExchange,
          AppConstants.typeDonate,
        }.contains(type) &&
        (type != AppConstants.typeSell ||
            price is num && price.isFinite && price >= 0);
  }

  @override
  void dispose() {
    _http.close();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ready = _endpoint != null && _user != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('BookSwap AI Assistant'),
        actions: [
          if (ready)
            IconButton(
              tooltip: 'Clear AI history',
              onPressed: _sending || _loading ? null : _clear,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (_loading) const LinearProgressIndicator(),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.auto_awesome_outlined,
                          color: colors.onPrimaryContainer,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Find your next read',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _endpoint == null
                              ? 'AI isn’t configured for this build. Set BOOK_AI_SUPABASE_ORIGIN to the BookSwap assistant project origin.'
                              : _user == null
                                  ? 'Sign in to use the AI assistant.'
                                  : 'Ask about books, prices and using BookSwap.',
                          style: TextStyle(color: colors.onPrimaryContainer),
                        ),
                      ],
                    ),
                  ),
                  if (ready && _turns.isEmpty && !_loading) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      children: [
                        for (final starter in _starters)
                          ActionChip(
                            label: Text(starter),
                            onPressed: _sending ? null : () => _send(starter),
                          ),
                      ],
                    ),
                  ],
                  if (_historyNotice != null) ...[
                    const SizedBox(height: 12),
                    Text(_historyNotice!, style: theme.textTheme.labelMedium),
                  ],
                  for (final turn in _turns) ...[
                    const SizedBox(height: 14),
                    _Bubble(turn: turn),
                  ],
                  if (_sending) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: 9),
                        const Text('BookSwap AI is thinking…'),
                      ],
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: colors.error)),
                    if (_failedQuestion != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _sending
                              ? null
                              : () => _send(_failedQuestion!, retry: true),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry'),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            if (ready)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _text,
                            maxLines: 3,
                            minLines: 1,
                            maxLength: 1500,
                            textInputAction: TextInputAction.newline,
                            decoration: const InputDecoration(
                              hintText: 'Ask about books…',
                              counterText: '',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          tooltip: 'Send question',
                          onPressed: _sending || _loading
                              ? null
                              : () => _send(_text.text),
                          icon: const Icon(Icons.arrow_upward_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Questions and recent replies go to Gemini. Don’t share private details.',
                      style: theme.textTheme.labelSmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.turn});
  final _Turn turn;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final schemeText =
        turn.isUser ? colors.onPrimaryContainer : colors.onSurface;
    return Align(
      alignment: turn.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: turn.isUser ? .83 : .95,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color:
                turn.isUser ? colors.primaryContainer : colors.surfaceContainer,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(turn.text, style: TextStyle(color: schemeText)),
                if (turn.books.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Catalog matches',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  for (final item in turn.books)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.menu_book_outlined),
                      title: Text(item.title),
                      subtitle: Text(
                        [
                          if (item.starter) 'Starter catalog · sample',
                          if (item.author.isNotEmpty) item.author,
                          if (item.price != null) formatPrice(item.price!),
                          if (item.price == null) item.type,
                        ].join(' • '),
                      ),
                    ),
                ],
                if (!turn.isUser)
                  TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: turn.text));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Answer copied.')),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_outlined, size: 16),
                    label: const Text('Copy'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Turn {
  const _Turn(this.isUser, this.text, [this.books = const []]);
  final bool isUser;
  final String text;
  final List<_Recommendation> books;

  Map<String, dynamic> toMap() => {
        'role': isUser ? 'user' : 'assistant',
        'text': text,
        if (books.isNotEmpty)
          'books': books.map((book) => book.toMap()).toList(),
      };

  static _Turn? decode(Object? row) {
    if (row is! Map || row['text'] is! String || row['role'] is! String) {
      return null;
    }
    final books = row['books'];
    return _Turn(
      row['role'] == 'user',
      row['text'] as String,
      books is List
          ? books
              .take(6)
              .map(_Recommendation.decode)
              .whereType<_Recommendation>()
              .toList()
          : const [],
    );
  }
}

class _Recommendation {
  const _Recommendation(
    this.title,
    this.author,
    this.type,
    this.price,
    this.starter,
  );
  final String title, author, type;
  final double? price;
  final bool starter;

  Map<String, dynamic> toMap() => {
        'title': title,
        'author': author,
        'type': type,
        'price': price,
        'starter': starter,
      };

  static _Recommendation? decode(Object? row) {
    if (row is! Map || row['title'] is! String) return null;
    final price = row['price'];
    return _Recommendation(
      row['title'] as String,
      row['author'] is String ? row['author'] as String : '',
      row['type'] is String ? row['type'] as String : '',
      price is num && price.isFinite && price >= 0 ? price.toDouble() : null,
      row['starter'] == true,
    );
  }
}

class _AssistantError implements Exception {
  const _AssistantError(this.message);
  final String message;
}
