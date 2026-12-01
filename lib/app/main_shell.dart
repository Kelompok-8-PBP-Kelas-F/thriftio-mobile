import 'package:flutter/material.dart';
import 'package:thriftio_mobile/features/event/pages/event_page.dart';
import 'package:thriftio_mobile/features/forum/pages/forum_page.dart';
import 'package:thriftio_mobile/features/marketplace/pages/marketplace_page.dart';
import 'package:thriftio_mobile/features/news/pages/news_page.dart';
import 'package:thriftio_mobile/features/outfit_builder/pages/outfit_builder_page.dart';

enum MainTab {
  marketplace('Marketplace', Icons.storefront_outlined, Icons.storefront),
  event('Event', Icons.event_outlined, Icons.event),
  news('Berita', Icons.article_outlined, Icons.article),
  forum('Forum', Icons.forum_outlined, Icons.forum),
  outfit('Outfit', Icons.checkroom_outlined, Icons.checkroom);

  const MainTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  // Urutannya harus sama dengan urutan di MainTab.
  static const _pages = <Widget>[
    MarketplacePage(),
    EventPage(),
    NewsPage(),
    ForumPage(),
    OutfitBuilderPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: [
          for (final tab in MainTab.values)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}
