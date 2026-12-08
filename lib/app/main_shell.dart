import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/community/pages/community_page.dart';
import 'package:thriftio_mobile/features/event/pages/event_page.dart';
import 'package:thriftio_mobile/features/event/services/event_service.dart';
import 'package:thriftio_mobile/features/home/pages/home_page.dart';
import 'package:thriftio_mobile/features/marketplace/pages/marketplace_page.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';
import 'package:thriftio_mobile/features/outfit_builder/pages/outfit_builder_page.dart';

enum MainTab {
  home('Beranda', Icons.home_outlined, Icons.home_rounded),
  marketplace('Pasar', Icons.storefront_outlined, Icons.storefront_rounded),
  event('Event', Icons.event_outlined, Icons.event_rounded),
  community('Komunitas', Icons.forum_outlined, Icons.forum_rounded),
  outfit('Outfit', Icons.checkroom_outlined, Icons.checkroom_rounded);

  const MainTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.marketplaceService, this.eventService});

  final MarketplaceService? marketplaceService;
  final EventService? eventService;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = MainTab.home.index;
  CommunitySection _communitySection = CommunitySection.forum;

  void _selectTab(MainTab tab) {
    setState(() => _selectedIndex = tab.index);
  }

  void _openCommunitySection(CommunitySection section) {
    setState(() {
      _selectedIndex = MainTab.community.index;
      _communitySection = section;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    final pages = <Widget>[
      HomePage(
        onNavigateToMarketplace: () => _selectTab(MainTab.marketplace),
        onNavigateToEvent: () => _selectTab(MainTab.event),
        onNavigateToForum: () => _openCommunitySection(CommunitySection.forum),
        onNavigateToOutfit: () => _selectTab(MainTab.outfit),
      ),
      MarketplacePage(service: widget.marketplaceService),
      EventPage(
        isActive: _selectedIndex == MainTab.event.index,
        service: widget.eventService,
      ),
      CommunityPage(
        selectedSection: _communitySection,
        onSectionChanged: (section) =>
            setState(() => _communitySection = section),
      ),
      const OutfitBuilderPage(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.border, width: 1.5)),
        ),
        child: NavigationBar(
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
      ),
    );
  }
}
