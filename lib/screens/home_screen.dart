import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_exception.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/book.dart';
import '../services/book_service.dart';
import '../services/favorite_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/book_grid.dart';
import '../widgets/marketplace_filters.dart';
import '../widgets/state_views.dart';
import 'book_details_screen.dart';
import 'saved_screen.dart';

/// Home and Explore share the same live marketplace and filter behavior.
/// Injectable streams let tests exercise the exact production widgets.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.explore = false,
    this.onExplore,
    this.listings,
    this.savedBooks,
    this.onToggleFavorite,
    this.viewerName,
  });
  final bool explore;
  final VoidCallback? onExplore;
  final Stream<List<Book>>? listings;
  final Stream<List<Book>>? savedBooks;
  final Future<void> Function(Book book, bool isSaved)? onToggleFavorite;
  final String? viewerName;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _bookService = BookService();
  final _favorites = FavoriteService();
  final _search = TextEditingController();
  final _pending = <String>{};
  late final User? _user =
      widget.listings == null ? FirebaseAuth.instance.currentUser : null;
  late Stream<List<Book>> _books = _watchBooks();
  late final Stream<List<Book>> _saved = widget.savedBooks ??
      (_user == null
          ? Stream<List<Book>>.value(const [])
          : _favorites.watchFavoriteBooks(_user.uid));
  String _mode = 'All';
  String _category = AppConstants.allCategories;
  String _query = '';
  MarketplaceFilters _advanced = const MarketplaceFilters();
  bool _liveUnavailable = false;
  int _streamGeneration = 0;
  bool get _canSave => widget.onToggleFavorite != null || _user != null;
  int get _activeFilterCount =>
      _advanced.activeCount +
      (_mode != 'All' && !_advanced.hasPrice ? 1 : 0) +
      (_category != AppConstants.allCategories ? 1 : 0);
  bool get _showFiltered => _query.trim().isNotEmpty || _activeFilterCount > 0;

  Stream<List<Book>> _watchBooks() {
    final generation = ++_streamGeneration;
    return widget.listings ??
        _bookService.watchMarketplaceBooks(onLiveError: (_) {
          Future<void>.delayed(Duration.zero, () {
            if (mounted &&
                !_liveUnavailable &&
                generation == _streamGeneration) {
              setState(() => _liveUnavailable = true);
            }
          });
        });
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.listings != oldWidget.listings) _books = _watchBooks();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(Book book) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => BookDetailsScreen(book: book)),
      );

  void _openSaved() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SavedScreen()),
      );

  void _goExplore() {
    if (widget.onExplore != null) {
      widget.onExplore!();
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => HomeScreen(
              explore: true,
              listings: widget.listings,
              savedBooks: widget.savedBooks,
              onToggleFavorite: widget.onToggleFavorite,
              viewerName: widget.viewerName,
            )));
  }

  void _reset() {
    _search.clear();
    setState(() {
      _mode = 'All';
      _category = AppConstants.allCategories;
      _query = '';
      _advanced = const MarketplaceFilters();
    });
  }

  Future<void> _setFavorite(Book book, bool isSaved) async {
    if (!_canSave || !_pending.add(book.bookId)) return;
    setState(() {});
    try {
      final custom = widget.onToggleFavorite;
      if (custom != null) {
        await custom(book, isSaved);
      } else if (isSaved) {
        await _favorites.removeFavorite(_user!.uid, book.bookId);
      } else {
        await _favorites.addFavorite(_user!.uid, book.bookId);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update your saved books.')),
        );
      }
    } finally {
      _pending.remove(book.bookId);
      if (mounted) setState(() {});
    }
  }

  Future<void> _filters() async {
    FocusScope.of(context).unfocus();
    final chosen = await showModalBottomSheet<_FilterSelection>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(
        initial: _advanced,
        initialMode: _mode,
        initialCategory: _category,
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _advanced = chosen.filters;
      _mode = chosen.mode;
      _category = chosen.category;
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _liveUnavailable = false;
      _books = _watchBooks();
    });
  }

  List<Widget> _top() => [
        SliverToBoxAdapter(child: _searchBar()),
        const SliverToBoxAdapter(child: SizedBox(height: 6)),
      ];

  Widget _searchBar() {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 9),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
              textInputAction: TextInputAction.search,
              style: theme.textTheme.bodyMedium,
              decoration: InputDecoration(
                fillColor: dark ? c.surfaceContainer : const Color(0xfffafaf8),
                hintText: 'Title, author, ISBN or city',
                hintMaxLines: 1,
                hintStyle: theme.textTheme.bodySmall?.copyWith(
                  color: c.onSurfaceVariant,
                ),
                prefixIcon: const Icon(Icons.search_rounded, size: 21),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          IconButton(
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: c.secondaryContainer,
              foregroundColor: c.onSecondaryContainer,
            ),
            tooltip: 'Sort and filter listings',
            onPressed: _filters,
            icon: Badge.count(
              count: _activeFilterCount,
              isLabelVisible: _activeFilterCount > 0,
              child: const Icon(Icons.tune_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _results(BuildContext context,
      AsyncSnapshot<List<Book>> snapshot, Set<String> savedIds) {
    if (snapshot.hasError && !snapshot.hasData) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorView(
            message: errorMessage(snapshot.error),
            onRetry: _refresh,
          ),
        ),
      ];
    }
    if (!snapshot.hasData) {
      return [
        _MarketplaceLoading(showBanner: !widget.explore && !_showFiltered)
      ];
    }
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final all = snapshot.data!;
    final results = filterMarketplace(
      all,
      query: _query,
      transaction: _mode,
      category: _category,
      filters: _advanced,
    );
    final defaultView = !widget.explore && !_showFiltered;
    final firstName = (widget.viewerName ?? _user?.displayName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .first;
    final affordable = defaultView
        ? all
            .where((book) =>
                book.type == AppConstants.typeSell && book.price <= 500)
            .take(3)
            .toList()
        : const <Book>[];
    return [
      if (_liveUnavailable)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 3, 20, 10),
          sliver: SliverToBoxAdapter(
            child: Material(
              color: c.secondaryContainer,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 3, 5, 3),
                child: Row(
                  children: [
                    Icon(Icons.cloud_off_outlined,
                        size: 19, color: c.onSecondaryContainer),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(
                            'Live listings unavailable. Showing the starter shelf.',
                            style: t.bodySmall
                                ?.copyWith(color: c.onSecondaryContainer))),
                    TextButton(onPressed: _refresh, child: const Text('Retry')),
                  ],
                ),
              ),
            ),
          ),
        ),
      if (defaultView)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 17),
          sliver: SliverToBoxAdapter(
            child: _ReadAgainBanner(name: firstName, onExplore: _goExplore),
          ),
        ),
      if (results.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                EmptyView(
                  icon: all.isEmpty
                      ? Icons.menu_book_outlined
                      : Icons.search_off_rounded,
                  title:
                      all.isEmpty ? 'The shelf is empty' : 'No matching books',
                  message: all.isEmpty
                      ? 'New listings will appear here.'
                      : 'Try another search or broaden your filters.',
                ),
                if (_showFiltered)
                  OutlinedButton(
                      onPressed: _reset, child: const Text('Reset filters')),
              ],
            ),
          ),
        )
      else ...[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 11),
          sliver: SliverToBoxAdapter(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                      defaultView ? 'Recently added' : 'Browse listings',
                      style:
                          t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 8),
                if (_showFiltered)
                  TextButton(onPressed: _reset, child: const Text('Reset'))
                else
                  Text('${results.length} available',
                      style:
                          t.labelMedium?.copyWith(color: c.onSurfaceVariant)),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          sliver: SliverBookGrid(
            books: defaultView ? results.take(6).toList() : results,
            onBookTap: _open,
            overlayBuilder: !_canSave
                ? null
                : (book) {
                    final saved = savedIds.contains(book.bookId);
                    return IconButton(
                      tooltip: saved ? 'Remove bookmark' : 'Save book',
                      style: IconButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        backgroundColor: c.secondaryContainer,
                        foregroundColor: c.onSecondaryContainer,
                      ),
                      onPressed: _pending.contains(book.bookId)
                          ? null
                          : () => _setFavorite(book, saved),
                      icon: Icon(
                          saved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: 19),
                    );
                  },
          ),
        ),
        if (affordable.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Affordable reads', style: t.titleLarge),
                  const SizedBox(height: 4),
                  Text('Listed at ${formatPrice(500)} or less',
                      style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                  const SizedBox(height: 9),
                  for (final book in affordable)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.auto_stories_outlined),
                        title: Text(book.title,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: Text(formatPrice(book.price)),
                        onTap: () => _open(book),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 12)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final bg = dark ? theme.colorScheme.surface : Colors.white;
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: Row(
          children: [
            const AppLogo(size: 32),
            const SizedBox(width: 9),
            Flexible(
              child: Text(widget.explore ? 'Explore' : 'BookSwap',
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Saved books',
            onPressed: _openSaved,
            icon: const Icon(Icons.bookmark_border_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: StreamBuilder<List<Book>>(
            stream: _books,
            builder: (context, snapshot) => StreamBuilder<List<Book>>(
              stream: _saved,
              builder: (context, saved) {
                final ids = (saved.data ?? const <Book>[])
                    .map((book) => book.bookId)
                    .toSet();
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: CustomScrollView(
                    key: PageStorageKey(
                        widget.explore ? 'explore-scroll' : 'home-scroll'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      ..._top(),
                      ..._results(context, snapshot, ids),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

typedef _FilterSelection = ({
  MarketplaceFilters filters,
  String mode,
  String category,
});

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.initial,
    required this.initialMode,
    required this.initialCategory,
  });
  final MarketplaceFilters initial;
  final String initialMode;
  final String initialCategory;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  final _form = GlobalKey<FormState>();
  late final _min =
      TextEditingController(text: _plain(widget.initial.minPrice));
  late final _max =
      TextEditingController(text: _plain(widget.initial.maxPrice));
  late MarketplaceSort _sort = widget.initial.sort;
  late String _mode = widget.initialMode;
  late String _category = widget.initialCategory;
  bool get _canFilterPrice => _mode == 'All' || _mode == AppConstants.typeSell;

  static const _types = [
    ('All', 'All books', Icons.auto_stories_outlined),
    (AppConstants.typeSell, 'Buy', Icons.sell_outlined),
    (AppConstants.typeExchange, 'Swap', Icons.swap_horiz_rounded),
    (AppConstants.typeDonate, 'Donate', Icons.volunteer_activism_outlined),
  ];
  late final Set<String> _conditions = {...widget.initial.conditions};

  static String _plain(double? value) =>
      value == null ? '' : value.toString().replaceFirst(RegExp(r'\.0$'), '');
  double? _price(String value) =>
      double.tryParse(value.trim().replaceAll(',', ''));
  String? _validate(String? value) {
    if ((value ?? '').trim().isEmpty) return null;
    final number = _price(value!);
    if (number == null || !number.isFinite || number < 0 || number > 10000000) {
      return 'Enter a valid price';
    }
    return null;
  }

  void _apply() {
    if (!_form.currentState!.validate()) return;
    final filters = MarketplaceFilters(
      sort: _sort,
      conditions: Set<String>.unmodifiable(_conditions),
      minPrice: _canFilterPrice ? _price(_min.text) : null,
      maxPrice: _canFilterPrice ? _price(_max.text) : null,
    );
    Navigator.pop<_FilterSelection>(context, (
      filters: filters,
      mode: filters.hasPrice ? AppConstants.typeSell : _mode,
      category: _category,
    ));
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          22, 2, 22, 23 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(
                  child: Text('Refine your search', style: text.titleLarge)),
              TextButton(
                onPressed: () => setState(() {
                  _sort = MarketplaceSort.newest;
                  _mode = 'All';
                  _category = AppConstants.allCategories;
                  _conditions.clear();
                  _form.currentState?.reset();
                  _min.clear();
                  _max.clear();
                }),
                child: const Text('Clear'),
              ),
            ]),
            const SizedBox(height: 10),
            Text('Listing type', style: text.titleSmall),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 2,
              children: [
                for (final (value, label, icon) in _types)
                  ChoiceChip(
                    avatar: Icon(icon, size: 16),
                    label: Text(label),
                    selected: _mode == value,
                    onSelected: (_) => setState(() {
                      _mode = value;
                      if (!_canFilterPrice) {
                        _min.clear();
                        _max.clear();
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey(('category', _category)),
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                const DropdownMenuItem(
                  value: AppConstants.allCategories,
                  child: Text('All categories'),
                ),
                for (final category in AppConstants.categories)
                  DropdownMenuItem(
                    value: category,
                    child: Text(category, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<MarketplaceSort>(
              key: ValueKey(_sort),
              initialValue: _sort,
              decoration: const InputDecoration(labelText: 'Sort by'),
              items: const [
                DropdownMenuItem(
                    value: MarketplaceSort.newest, child: Text('Newest first')),
                DropdownMenuItem(
                    value: MarketplaceSort.priceLow,
                    child: Text('Price: low to high')),
                DropdownMenuItem(
                    value: MarketplaceSort.priceHigh,
                    child: Text('Price: high to low')),
                DropdownMenuItem(
                    value: MarketplaceSort.title, child: Text('Title: A to Z')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _sort = value);
              },
            ),
            const SizedBox(height: 17),
            Text('Book condition', style: text.titleSmall),
            const SizedBox(height: 5),
            Wrap(
              spacing: 8,
              runSpacing: 2,
              children: [
                for (final condition in AppConstants.conditions)
                  FilterChip(
                    label: Text(condition),
                    selected: _conditions.contains(condition),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _conditions.add(condition);
                      } else {
                        _conditions.remove(condition);
                      }
                    }),
                  ),
              ],
            ),
            if (_canFilterPrice) ...[
              const SizedBox(height: 15),
              Text('Sale price range', style: text.titleSmall),
              const SizedBox(height: 6),
              Text('Prices apply to books for sale.', style: text.bodySmall),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _min,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Minimum', prefixText: 'â‚¹ '),
                      validator: _validate,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: TextFormField(
                      controller: _max,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Maximum', prefixText: 'â‚¹ '),
                      validator: (value) {
                        final issue = _validate(value);
                        if (issue != null) return issue;
                        final a = _price(_min.text);
                        final b = _price(value ?? '');
                        return a != null && b != null && b < a
                            ? 'Below minimum'
                            : null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Wrap(
                spacing: 7,
                children: [
                  for (final budget in const [250, 500, 1000])
                    ActionChip(
                        label: Text('Under ${formatPrice(budget)}'),
                        onPressed: () {
                          _min.clear();
                          _max.text = '$budget';
                          _form.currentState?.validate();
                        }),
                ],
              ),
            ],
            const SizedBox(height: 13),
            FilledButton(onPressed: _apply, child: const Text('Apply filters')),
          ],
        ),
      ),
    );
  }
}

class _ReadAgainBanner extends StatelessWidget {
  const _ReadAgainBanner({required this.name, this.onExplore});
  final String name;
  final VoidCallback? onExplore;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [Color(0xff12382d), Color(0xff1b553f)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
          ),
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _BookSpines())),
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 20, 18, 17),
              child: SizedBox(
                width: MediaQuery.sizeOf(context).width < 360 ? 184 : 215,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          name.isEmpty
                              ? 'THE CIRCULAR SHELF'
                              : 'HELLO, ${name.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Color(0xffedca89),
                              fontSize: 10,
                              letterSpacing: 1.8,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 9),
                      Text('Give books a\nsecond life.',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(color: const Color(0xfff9f4e7))),
                      const SizedBox(height: 7),
                      const Text('Keep stories alive.',
                          style: TextStyle(
                              color: Color(0xffd5e4d7), fontSize: 12)),
                      if (onExplore != null) ...[
                        const SizedBox(height: 5),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: const Color(0xffffd58d),
                              padding: EdgeInsets.zero),
                          onPressed: onExplore,
                          label: const Text('Explore books'),
                          icon: const Icon(Icons.arrow_outward, size: 15),
                          iconAlignment: IconAlignment.end,
                        ),
                      ],
                    ]),
              ),
            ),
          ]),
        ),
      );
}

class _BookSpines extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 292) return;
    final center = Offset(size.width - 50, size.height / 2);
    final line = Paint()
      ..color = const Color(0xff54836a)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final radius in [45.0, 63.0, 82.0]) {
      canvas.drawCircle(center, radius, line);
    }
    canvas.save();
    canvas.translate(size.width - 71, size.height / 2 + 13);
    canvas.rotate(-math.pi / 12);
    for (final (x, height, color) in [
      (-4.0, 70.0, const Color(0xffd9ac62)),
      (11.0, 88.0, const Color(0xffe7daca)),
      (26.0, 76.0, const Color(0xff6e9881)),
    ]) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, -height / 2, 12, height),
              const Radius.circular(2)),
          Paint()..color = color);
      canvas.drawLine(
          Offset(x + 3, -height / 2 + 8),
          Offset(x + 9, -height / 2 + 8),
          Paint()
            ..color = const Color(0xff294d40)
            ..strokeWidth = 1);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BookSpines oldDelegate) => false;
}

class _MarketplaceLoading extends StatelessWidget {
  const _MarketplaceLoading({required this.showBanner});
  final bool showBanner;

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.surfaceContainerHigh;
    Widget box(double height, double radius) => Container(
          height: height,
          decoration: BoxDecoration(
              color: fill, borderRadius: BorderRadius.circular(radius)),
        );
    return SliverToBoxAdapter(
      child: Semantics(
        label: 'Loading book listings',
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showBanner) ...[
                box(158, 24),
                const SizedBox(height: 17),
              ],
              SizedBox(width: 138, child: box(17, 7)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: box(208, 18)),
                  const SizedBox(width: 12),
                  Expanded(child: box(208, 18)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

