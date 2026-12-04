import 'package:flutter/material.dart';

import 'add_edit_book_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'saved_screen.dart';

/// The signed-in shell: four tabs with a Material 3 bottom navigation bar.
///   Home | Sell | Saved | Profile
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  /// Changing this number gives the Sell form a new key, which throws away the
  /// old form state, so the form is empty again after a successful listing.
  int _sellFormVersion = 0;

  /// Called by the Sell tab after a book was listed: go back to Home.
  void _onBookListed() {
    setState(() {
      _sellFormVersion++;
      _currentIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Hide the bar while the keyboard is open so the Sell form has more room.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    final pages = <Widget>[
      const HomeScreen(),
      AddEditBookScreen(
        key: ValueKey('sell-form-$_sellFormVersion'),
        onSaved: _onBookListed,
      ),
      const SavedScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      // IndexedStack keeps every tab alive, so search text and scroll
      // positions survive switching tabs.
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: keyboardOpen
          ? null
          : NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) =>
                  setState(() => _currentIndex = index),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.add_circle_outline),
                  selectedIcon: Icon(Icons.add_circle),
                  label: 'Sell',
                ),
                NavigationDestination(
                  icon: Icon(Icons.favorite_border),
                  selectedIcon: Icon(Icons.favorite),
                  label: 'Saved',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            ),
    );
  }
}
