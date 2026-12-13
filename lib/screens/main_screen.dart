import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../features/marketplace/market_inbox.dart';
import 'add_edit_book_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _current = 0;
  int _formVersion = 0;
  final _visited = <int>{0};

  void _select(int index) {
    if (index == _current) return;
    HapticFeedback.selectionClick();
    setState(() {
      _visited.add(index);
      _current = index;
    });
  }

  void _listed() => setState(() {
        _formVersion++;
        _current = 0;
      });

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(onExplore: () => _select(1)),
      const HomeScreen(explore: true),
      AddEditBookScreen(key: ValueKey(_formVersion), onSaved: _listed),
      const MarketInbox(),
      ProfileScreen(onSell: () => _select(2)),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _current,
        children: [
          for (var i = 0; i < pages.length; i++)
            _visited.contains(i)
                ? HeroMode(enabled: i == _current, child: pages[i])
                : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom != 0
          ? null
          : _BookSwapNavigation(selected: _current, onSelect: _select),
    );
  }
}

class _BookSwapNavigation extends StatelessWidget {
  const _BookSwapNavigation({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  static const tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.explore_outlined, Icons.explore_rounded, 'Explore'),
    (Icons.add_rounded, Icons.add_rounded, 'Sell'),
    (Icons.forum_outlined, Icons.forum_rounded, 'Messages'),
    (Icons.person_outline, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceContainer,
        border: Border(top: BorderSide(color: c.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => onSelect(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 180),
                                width: i == 2 ? 49 : 46,
                                height: i == 2 ? 38 : 34,
                                decoration: BoxDecoration(
                                  color: i == 2
                                      ? c.primary
                                      : i == selected
                                          ? c.primaryContainer
                                          : Colors.transparent,
                                  borderRadius:
                                      BorderRadius.circular(i == 2 ? 14 : 30),
                                  boxShadow: i == 2
                                      ? [
                                          BoxShadow(
                                              color: c.primary
                                                  .withValues(alpha: .25),
                                              blurRadius: 12,
                                              offset: const Offset(0, 3)),
                                        ]
                                      : const [],
                                ),
                                child: Icon(
                                  i == selected ? tabs[i].$2 : tabs[i].$1,
                                  size: i == 2 ? 27 : 22,
                                  color: i == 2
                                      ? c.onPrimary
                                      : i == selected
                                          ? c.onPrimaryContainer
                                          : c.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                tabs[i].$3,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: i == selected || i == 2
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: i == selected
                                        ? c.primary
                                        : c.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
