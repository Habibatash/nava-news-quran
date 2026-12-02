import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_controller.dart';
import '../l10n/nava_strings.dart';
import '../features/messaging/chat_inbox_screen.dart';
import 'categories_screen.dart';
import 'home_screen.dart';
import 'quran_screen.dart';
import 'more_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  final List<int> _tabHistory = [];
  DateTime? _lastBackPress;

  void _selectTab(int value) {
    if (value == _index) return;
    _tabHistory.add(_index);
    setState(() => _index = value);
  }

  void _handleRootBack() {
    while (_tabHistory.isNotEmpty && _tabHistory.last == _index) {
      _tabHistory.removeLast();
    }
    if (_tabHistory.isNotEmpty) {
      setState(() => _index = _tabHistory.removeLast());
      _lastBackPress = null;
      return;
    }
    if (_index != 0) {
      setState(() => _index = 0);
      _lastBackPress = null;
      return;
    }
    final now = DateTime.now();
    final previous = _lastBackPress;
    if (previous != null && now.difference(previous) <= const Duration(seconds: 2)) {
      _lastBackPress = null;
      SystemNavigator.pop();
      return;
    }
    _lastBackPress = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(NavaStrings.of(context).get('back_exit_hint')),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final pages = [
      const HomeScreen(),
      const CategoriesScreen(),
      const QuranScreen(),
      const ChatInboxScreen(),
      MoreScreen(controller: widget.controller),
    ];

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }
        _handleRootBack();
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _selectTab,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: strings.get('home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view_rounded),
            label: strings.get('categories'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book_rounded),
            label: strings.get('quran'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.forum_outlined),
            selectedIcon: const Icon(Icons.forum_rounded),
            label: strings.get('messages'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.more_horiz_rounded),
            selectedIcon: const Icon(Icons.more_rounded),
            label: strings.get('more'),
          ),
        ],
      ),
    ),
    );
  }
}
