import 'package:flutter/material.dart';

const _mustard = Color(0xFFF4C34E);
const _forest = Color(0xFF1E4A3C);
const _cream = Color(0xFFFFF5DA);
const _orange = Color(0xFFE86124);
const _ink = Color(0xFF111111);

void main() {
  runApp(const ThriftioApp());
}

class ThriftioApp extends StatelessWidget {
  const ThriftioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thrift.io',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _mustard,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: _forest,
      ),
      home: const ThriftioHomePage(),
    );
  }
}

class ThriftioHomePage extends StatefulWidget {
  const ThriftioHomePage({super.key});

  @override
  State<ThriftioHomePage> createState() => _ThriftioHomePageState();
}

class _ThriftioHomePageState extends State<ThriftioHomePage> {
  static const _pages = [
    _NavigationPage('Marketplace', Icons.storefront_outlined, Icons.storefront),
    _NavigationPage('Event', Icons.event_outlined, Icons.event),
    _NavigationPage('Berita', Icons.article_outlined, Icons.article),
    _NavigationPage('Forum', Icons.forum_outlined, Icons.forum),
    _NavigationPage('Outfit', Icons.checkroom_outlined, Icons.checkroom),
  ];

  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _forest,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _Header(),
            Expanded(
              child: _selectedIndex == 0
                  ? const _MarketplacePage()
                  : _PlaceholderPage(pageName: _pages[_selectedIndex].label),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: [
          for (final page in _pages)
            NavigationDestination(
              icon: Icon(page.icon),
              selectedIcon: Icon(page.selectedIcon),
              label: page.label,
            ),
        ],
      ),
    );
  }
}

class _NavigationPage {
  const _NavigationPage(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _mustard,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const Text(
            'Thrift.io',
            style: TextStyle(
              color: _ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          IconButton(icon: Icon(Icons.person), onPressed: () {}),
          // const SizedBox(width: 8),
          // _HeaderButton(label: 'Daftar', filled: true, onPressed: () {}),
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: filled ? _orange : _cream,
          foregroundColor: filled ? Colors.white : _ink,
          side: const BorderSide(color: _ink, width: 2),
          shape: const RoundedRectangleBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 13),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
        child: Text(label),
      ),
    );
  }
}

class _MarketplacePage extends StatelessWidget {
  const _MarketplacePage();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 30, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thrift.io · Slow fashion & conscious shopping',
            style: TextStyle(
              color: _mustard,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Gaya yang dikurasi,\nbumi yang terjaga.',
            style: TextStyle(
              color: _mustard,
              fontSize: 38,
              height: 1.12,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Marketplace pakaian preloved pilihan, bazar thrift terdekat, '
            'dan komunitas yang percaya bahwa gaya terbaik tidak harus selalu baru.',
            style: TextStyle(color: _cream, fontSize: 17, height: 1.3),
          ),
          const SizedBox(height: 22),
          _HeroButton(
            label: 'Eksplorasi Katalog  →',
            backgroundColor: const Color(0xFFF8D46E),
            foregroundColor: _ink,
            onPressed: () {},
          ),
          const SizedBox(height: 18),
          _HeroButton(
            label: 'Bazar Terdekat',
            backgroundColor: _orange,
            foregroundColor: Colors.white,
            onPressed: () {},
          ),
          const SizedBox(height: 22),
          const _FeatureCard(),
        ],
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          side: const BorderSide(color: _ink, width: 2),
          shape: const RoundedRectangleBorder(),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        child: Text(label),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 330,
      width: double.infinity,
      decoration: BoxDecoration(
        color: _mustard,
        border: Border.all(color: _ink, width: 2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(
            top: 10,
            left: 20,
            child: _RoundBadge(
              label: '100%\nPreloved',
              backgroundColor: Color(0xFF8DAF88),
              rotation: -0.16,
            ),
          ),
          const Positioned(
            top: 28,
            right: 20,
            child: _RoundBadge(
              label: 'Slow\nFashion',
              backgroundColor: _cream,
              rotation: 0.16,
            ),
          ),
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.image_outlined, size: 40, color: _ink),
              SizedBox(height: 8),
              Text(
                'Foto banner: trucker jacket + celana wide-leg',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Positioned(
            bottom: 20,
            right: 22,
            child: Transform.rotate(
              angle: 0.14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: _orange,
                  border: Border.all(color: _ink, width: 2),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: const Text(
                  'Eco-Friendly',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundBadge extends StatelessWidget {
  const _RoundBadge({
    required this.label,
    required this.backgroundColor,
    required this.rotation,
  });

  final String label;
  final Color backgroundColor;
  final double rotation;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotation,
      child: Container(
        width: 96,
        height: 96,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          border: Border.all(color: _ink, width: 2),
          boxShadow: const [BoxShadow(color: _ink, offset: Offset(3, 4))],
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _ink,
            fontSize: 14,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.pageName});

  final String pageName;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'Ini halaman $pageName',
        style: const TextStyle(
          color: _mustard,
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
