import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/home/models/home_placeholder_data.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';
import 'package:thriftio_mobile/shared/widgets/thriftio_app_bar.dart';

class MarketplacePage extends StatefulWidget {
  const MarketplacePage({super.key});

  @override
  State<MarketplacePage> createState() => _MarketplacePageState();
}

class _MarketplacePageState extends State<MarketplacePage> {
  final _searchController = TextEditingController();
  final Set<String> _wishlistedIds = {'p-1'};
  String _selectedCategory = 'Semua';
  String? _selectedCondition;
  _ProductSort _sort = _ProductSort.newest;

  List<PlaceholderProduct> get _visibleProducts {
    final query = _searchController.text.trim().toLowerCase();
    final products = HomePlaceholderData.products.where((product) {
      final matchesCategory =
          _selectedCategory == 'Semua' || product.category == _selectedCategory;
      final matchesCondition =
          _selectedCondition == null || product.condition == _selectedCondition;
      final matchesQuery =
          query.isEmpty ||
          product.title.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query) ||
          product.seller.toLowerCase().contains(query);
      return matchesCategory && matchesCondition && matchesQuery;
    }).toList();

    switch (_sort) {
      case _ProductSort.newest:
        break;
      case _ProductSort.priceAscending:
        products.sort((a, b) => _priceOf(a).compareTo(_priceOf(b)));
      case _ProductSort.priceDescending:
        products.sort((a, b) => _priceOf(b).compareTo(_priceOf(a)));
    }
    return products;
  }

  int _priceOf(PlaceholderProduct product) =>
      int.parse(product.price.replaceAll(RegExp(r'[^0-9]'), ''));

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleWishlist(PlaceholderProduct product) {
    setState(() {
      if (!_wishlistedIds.add(product.id)) {
        _wishlistedIds.remove(product.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final products = _visibleProducts;

    return Scaffold(
      appBar: const ThriftioAppBar(title: 'Pasar'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _SearchField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            onClear: () {
              _searchController.clear();
              setState(() {});
            },
          ),
          const SizedBox(height: 16),
          _MarketplaceBanner(onSellTap: () => _showSellDialog(context)),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Temukan item favorit',
                  style: TextStyle(
                    color: c.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              _SortButton(
                selected: _sort,
                onSelected: (sort) => setState(() => _sort = sort),
              ),
              const SizedBox(width: 8),
              _FilterButton(
                isActive: _selectedCondition != null,
                onTap: () => _showConditionFilter(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: HomePlaceholderData.categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = HomePlaceholderData.categories[index];
                return _CategoryChip(
                  label: category,
                  selected: category == _selectedCategory,
                  onTap: () => setState(() => _selectedCategory = category),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                '${products.length} item',
                style: TextStyle(
                  color: c.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_selectedCondition != null) ...[
                const SizedBox(width: 8),
                NeoPill(
                  label: _selectedCondition!,
                  backgroundColor: c.category,
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (products.isEmpty)
            _EmptyResults(
              onClear: () {
                _searchController.clear();
                setState(() {
                  _selectedCategory = 'Semua';
                  _selectedCondition = null;
                });
              },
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
                childAspectRatio: 0.69,
              ),
              itemBuilder: (context, index) {
                final product = products[index];
                return _MarketplaceProductCard(
                  product: product,
                  isWishlisted: _wishlistedIds.contains(product.id),
                  onWishlistTap: () => _toggleWishlist(product),
                  onTap: () => _showProductDetails(context, product),
                );
              },
            ),
        ],
      ),
    );
  }

  Future<void> _showConditionFilter(BuildContext context) async {
    final condition = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: context.thriftColors.surface,
      showDragHandle: true,
      builder: (context) =>
          _ConditionFilterSheet(selectedCondition: _selectedCondition),
    );
    if (condition != _selectedCondition) {
      setState(() => _selectedCondition = condition);
    }
  }

  void _showProductDetails(BuildContext context, PlaceholderProduct product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.thriftColors.surface,
      showDragHandle: true,
      builder: (context) => _ProductDetailsSheet(
        product: product,
        isWishlisted: _wishlistedIds.contains(product.id),
        onWishlistTap: () => _toggleWishlist(product),
      ),
    );
  }

  void _showSellDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => const _SellItemDialog(),
    );
  }
}

enum _ProductSort { newest, priceAscending, priceDescending }

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border, width: 1.5),
        boxShadow: [
          BoxShadow(color: c.shadow, offset: const Offset(2, 2), blurRadius: 0),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: c.textSecondary, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              key: const ValueKey('marketplace-search'),
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: TextStyle(color: c.textPrimary, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'Cari baju, sepatu, atau toko...',
                hintStyle: TextStyle(color: c.textSecondary, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              onPressed: onClear,
              visualDensity: VisualDensity.compact,
              tooltip: 'Hapus pencarian',
              icon: Icon(Icons.close_rounded, color: c.textSecondary, size: 19),
            ),
        ],
      ),
    );
  }
}

class _MarketplaceBanner extends StatelessWidget {
  const _MarketplaceBanner({required this.onSellTap});

  final VoidCallback onSellTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      backgroundColor: c.hero,
      padding: const EdgeInsets.all(17),
      borderRadius: 16,
      shadowOffset: 3,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GIVE IT A SECOND LIFE',
                  style: TextStyle(
                    color: c.textOnHeroAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Gaya unik,\ncerita berlanjut.',
                  style: TextStyle(
                    color: c.textOnHero,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 12),
                NeoButton(
                  label: 'Jual barang',
                  icon: Icons.add_rounded,
                  variant: NeoButtonVariant.mustard,
                  compact: true,
                  onPressed: onSellTap,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: c.mustard,
              shape: BoxShape.circle,
              border: Border.all(color: c.border, width: 1.5),
            ),
            child: Icon(
              Icons.recycling_rounded,
              size: 48,
              color: c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.hero : c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.border, width: 1.4),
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
          label,
          style: TextStyle(
            color: selected ? c.textOnHero : c.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.selected, required this.onSelected});

  final _ProductSort selected;
  final ValueChanged<_ProductSort> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return PopupMenuButton<_ProductSort>(
      initialValue: selected,
      onSelected: onSelected,
      tooltip: 'Urutkan produk',
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (context) => const [
        PopupMenuItem(value: _ProductSort.newest, child: Text('Terbaru')),
        PopupMenuItem(
          value: _ProductSort.priceAscending,
          child: Text('Harga terendah'),
        ),
        PopupMenuItem(
          value: _ProductSort.priceDescending,
          child: Text('Harga tertinggi'),
        ),
      ],
      child: _ToolbarButton(
        icon: Icons.swap_vert_rounded,
        label: 'Urutkan',
        isActive: false,
        foreground: c.textPrimary,
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.isActive, required this.onTap});

  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return GestureDetector(
      onTap: onTap,
      child: _ToolbarButton(
        icon: Icons.tune_rounded,
        label: 'Filter',
        isActive: isActive,
        foreground: isActive ? c.accent : c.textPrimary,
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: isActive ? c.surfaceAlt : c.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border, width: 1.3),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketplaceProductCard extends StatelessWidget {
  const _MarketplaceProductCard({
    required this.product,
    required this.isWishlisted,
    required this.onWishlistTap,
    required this.onTap,
  });

  final PlaceholderProduct product;
  final bool isWishlisted;
  final VoidCallback onWishlistTap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final itemColor = _productColor(product.category, c);
    return NeoCard(
      padding: EdgeInsets.zero,
      borderRadius: 13,
      shadowOffset: 2,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: itemColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(11.5),
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(
                      product.icon,
                      size: 58,
                      color: c.textPrimary.withValues(alpha: 0.72),
                    ),
                  ),
                  Positioned(
                    top: 9,
                    left: 9,
                    child: NeoPill(
                      label: product.condition,
                      backgroundColor: c.surface,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: c.surface,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onWishlistTap,
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: Icon(
                            isWishlisted
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isWishlisted ? c.accent : c.textPrimary,
                            size: 17,
                          ),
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
                  product.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: c.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${product.category} · ${product.seller}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.textSecondary, fontSize: 10),
                ),
                const SizedBox(height: 7),
                Text(
                  product.price,
                  style: TextStyle(
                    color: c.accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _productColor(String category, ThriftioColors colors) {
    return switch (category) {
      'Outerwear' => colors.mustard.withValues(alpha: 0.38),
      'Bawahan' => colors.category.withValues(alpha: 0.45),
      'Atasan' => colors.accent.withValues(alpha: 0.2),
      _ => colors.surfaceAlt,
    };
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 38, color: c.textSecondary),
          const SizedBox(height: 10),
          Text(
            'Barangnya belum ketemu',
            style: TextStyle(
              color: c.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Coba kata kunci atau filter yang berbeda.',
            textAlign: TextAlign.center,
            style: TextStyle(color: c.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 14),
          NeoButton(
            label: 'Reset pencarian',
            variant: NeoButtonVariant.outline,
            compact: true,
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}

class _ConditionFilterSheet extends StatelessWidget {
  const _ConditionFilterSheet({required this.selectedCondition});

  final String? selectedCondition;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final options = <String?>[null, 'Baru', 'Preloved', 'Bekas'];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kondisi barang',
              style: TextStyle(
                color: c.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Pilih kondisi barang yang ingin kamu lihat.',
              style: TextStyle(color: c.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            for (final option in options)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(option ?? 'Semua kondisi'),
                trailing: selectedCondition == option
                    ? Icon(Icons.check_circle_rounded, color: c.accent)
                    : null,
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductDetailsSheet extends StatefulWidget {
  const _ProductDetailsSheet({
    required this.product,
    required this.isWishlisted,
    required this.onWishlistTap,
  });

  final PlaceholderProduct product;
  final bool isWishlisted;
  final VoidCallback onWishlistTap;

  @override
  State<_ProductDetailsSheet> createState() => _ProductDetailsSheetState();
}

class _ProductDetailsSheetState extends State<_ProductDetailsSheet> {
  late bool _isWishlisted;

  @override
  void initState() {
    super.initState();
    _isWishlisted = widget.isWishlisted;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 190,
              width: double.infinity,
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                border: Border.all(color: c.border, width: 1.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                widget.product.icon,
                size: 76,
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            NeoPill(
              label: widget.product.condition,
              backgroundColor: c.category,
            ),
            const SizedBox(height: 10),
            Text(
              widget.product.title,
              style: TextStyle(
                color: c.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.product.category} · dijual oleh ${widget.product.seller}',
              style: TextStyle(color: c.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 10),
            Text(
              widget.product.price,
              style: TextStyle(
                color: c.accent,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Temukan item preloved pilihan dan beri kesempatan baru untuk '
              'pakaian favorit ini.',
              style: TextStyle(
                color: c.textPrimary,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: NeoButton(
                    label: 'Hubungi penjual',
                    icon: Icons.chat_bubble_outline_rounded,
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Fitur chat akan segera hadir.'),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  onPressed: () {
                    widget.onWishlistTap();
                    setState(() => _isWishlisted = !_isWishlisted);
                  },
                  tooltip: _isWishlisted
                      ? 'Hapus dari wishlist'
                      : 'Simpan ke wishlist',
                  icon: Icon(
                    _isWishlisted
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: _isWishlisted ? c.accent : c.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SellItemDialog extends StatelessWidget {
  const _SellItemDialog();

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return AlertDialog(
      backgroundColor: c.surface,
      title: Text(
        'Jual barang preloved',
        style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800),
      ),
      content: Text(
        'Buat listing pertamamu dan bantu pakaian favorit menemukan pemilik baru.',
        style: TextStyle(color: c.textSecondary, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Nanti', style: TextStyle(color: c.textSecondary)),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Form jual barang akan segera hadir.'),
              ),
            );
          },
          child: const Text('Mulai'),
        ),
      ],
    );
  }
}
