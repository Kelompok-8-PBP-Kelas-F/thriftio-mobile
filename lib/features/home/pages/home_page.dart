import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/home/models/home_placeholder_data.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';
import 'package:thriftio_mobile/shared/widgets/thriftio_app_bar.dart';

/// Landing Page / Beranda Thrift.io (sesuai desain Figma 04 & 18 Dark Mode).
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.onNavigateToMarketplace,
    this.onNavigateToEvent,
    this.onNavigateToForum,
    this.onNavigateToOutfit,
  });

  final VoidCallback? onNavigateToMarketplace;
  final VoidCallback? onNavigateToEvent;
  final VoidCallback? onNavigateToForum;
  final VoidCallback? onNavigateToOutfit;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  final Set<String> _wishlistedIds = {'p-1'};

  List<PlaceholderProduct> get _filteredProducts {
    return HomePlaceholderData.products.where((item) {
      final matchesCategory =
          _selectedCategory == 'Semua' || item.category == _selectedCategory;
      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.seller.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  void _toggleWishlist(String id) {
    setState(() {
      if (_wishlistedIds.contains(id)) {
        _wishlistedIds.remove(id);
      } else {
        _wishlistedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final products = _filteredProducts;

    return Scaffold(
      appBar: const ThriftioAppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // 1. Search Bar
          _SearchBarField(
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 16),

          // 2. Hero Promo Banner
          NeoCard(
            backgroundColor: c.hero,
            padding: const EdgeInsets.all(18),
            borderRadius: 16,
            shadowOffset: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SLOW FASHION · CURATED DROP',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: c.textOnHeroAccent,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Temukan gaya unik,\ntanpa limbah baru.',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    color: c.textOnHero,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: NeoButton(
                        label: 'Jelajah Pasar',
                        variant: NeoButtonVariant.mustard,
                        compact: true,
                        onPressed: widget.onNavigateToMarketplace,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NeoButton(
                        label: 'Bazar Dekatmu',
                        variant: NeoButtonVariant.primary,
                        compact: true,
                        onPressed: widget.onNavigateToEvent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Category Filter Chips
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: HomePlaceholderData.categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = HomePlaceholderData.categories[index];
                final selected = cat == _selectedCategory;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? c.hero : c.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: c.border, width: 1.5),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: c.shadow,
                                offset: const Offset(2, 2),
                                blurRadius: 0,
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected ? c.textOnHero : c.textPrimary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // 4. Pilihan & New Arrivals
          _SectionHeader(
            title: 'Pilihan & New Arrivals',
            actionLabel: 'Lihat semua →',
            onActionTap: widget.onNavigateToMarketplace,
          ),
          const SizedBox(height: 10),
          if (products.isEmpty)
            NeoCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Text(
                    'Belum ada barang placeholder untuk filter ini.',
                    style: TextStyle(fontSize: 13, color: c.textSecondary),
                  ),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemBuilder: (context, index) {
                final item = products[index];
                final isWished = _wishlistedIds.contains(item.id);
                return _ProductPlaceholderCard(
                  item: item,
                  isWishlisted: isWished,
                  onToggleWishlist: () => _toggleWishlist(item.id),
                  onTap: widget.onNavigateToMarketplace,
                );
              },
            ),
          const SizedBox(height: 22),

          // 5. Bazar Thrift Terdekat
          _SectionHeader(
            title: 'Bazar Thrift Terdekat',
            actionLabel: 'Buka peta →',
            onActionTap: widget.onNavigateToEvent,
          ),
          const SizedBox(height: 10),
          _EventMiniCard(
            event: HomePlaceholderData.featuredEvent,
            onTap: widget.onNavigateToEvent,
          ),
          const SizedBox(height: 16),

          // 6. Outfit Builder Studio Banner
          NeoCard(
            backgroundColor: c.category,
            padding: const EdgeInsets.all(14),
            shadowOffset: 2,
            onTap: widget.onNavigateToOutfit,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: c.mustard,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.border, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    size: 20,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Outfit Builder Studio',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Mix & match foto bajumu · auto hapus background',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                NeoPill(
                  label: 'Coba →',
                  backgroundColor: c.hero,
                  foregroundColor: c.textOnHero,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 7. Top Diskusi Forum
          _SectionHeader(
            title: 'Top Diskusi Forum',
            actionLabel: 'Ke forum →',
            onActionTap: widget.onNavigateToForum,
          ),
          const SizedBox(height: 10),
          _ForumHighlightCard(
            post: HomePlaceholderData.topForum,
            onTap: widget.onNavigateToForum,
          ),
        ],
      ),
    );
  }
}

class _SearchBarField extends StatelessWidget {
  const _SearchBarField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 20, color: c.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              style: TextStyle(fontSize: 13.5, color: c.textPrimary),
              decoration: InputDecoration(
                hintText: 'Cari preloved, bazar Depok, tips...',
                hintStyle: TextStyle(fontSize: 13, color: c.textSecondary),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    this.onActionTap,
  });

  final String title;
  final String actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: c.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
        GestureDetector(
          onTap: onActionTap,
          child: Text(
            actionLabel,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: c.accent,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProductPlaceholderCard extends StatelessWidget {
  const _ProductPlaceholderCard({
    required this.item,
    required this.isWishlisted,
    required this.onToggleWishlist,
    this.onTap,
  });

  final PlaceholderProduct item;
  final bool isWishlisted;
  final VoidCallback onToggleWishlist;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      padding: EdgeInsets.zero,
      borderRadius: 12,
      shadowOffset: 2,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(10.5),
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(
                      item.icon,
                      size: 44,
                      color: c.textSecondary,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: NeoPill(
                      label: item.condition,
                      backgroundColor: c.category,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: onToggleWishlist,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: c.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.border, width: 1.2),
                        ),
                        child: Icon(
                          isWishlisted
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 15,
                          color: isWishlisted ? c.accent : c.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.category} · ${item.seller}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item.price,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: c.accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EventMiniCard extends StatelessWidget {
  const _EventMiniCard({required this.event, this.onTap});

  final PlaceholderEvent event;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      padding: const EdgeInsets.all(12),
      shadowOffset: 2,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 58,
            decoration: BoxDecoration(
              color: c.accent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.border, width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  event.day,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: c.textOnAccent,
                    height: 1.05,
                  ),
                ),
                Text(
                  event.month,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: c.textOnAccent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: c.textSecondary,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        '${event.location} · ${event.distance}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    NeoPill(label: event.category, backgroundColor: c.mustard),
                    const SizedBox(width: 6),
                    NeoPill(label: event.fee, backgroundColor: c.category),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ForumHighlightCard extends StatelessWidget {
  const _ForumHighlightCard({required this.post, this.onTap});

  final PlaceholderForumPost post;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      padding: const EdgeInsets.all(14),
      shadowOffset: 2,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NeoPill(
            label: '${post.category} · ${post.author}',
            backgroundColor: c.mustard,
          ),
          const SizedBox(height: 8),
          Text(
            post.title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              height: 1.3,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${post.likes} suka · ${post.replies} balasan · ${post.timeAgo}',
            style: TextStyle(
              fontSize: 12,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
