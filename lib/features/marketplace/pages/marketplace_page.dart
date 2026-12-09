import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/marketplace/models/marketplace_item.dart';
import 'package:thriftio_mobile/features/marketplace/pages/marketplace_profile_page.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';
import 'package:thriftio_mobile/features/marketplace/widgets/seller_inventory_sheet.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';
import 'package:thriftio_mobile/shared/widgets/thriftio_app_bar.dart';

class MarketplacePage extends StatefulWidget {
  const MarketplacePage({super.key, this.service});

  final MarketplaceService? service;

  @override
  State<MarketplacePage> createState() => _MarketplacePageState();
}

class _MarketplacePageState extends State<MarketplacePage> {
  final _searchController = TextEditingController();
  late final MarketplaceService _service;
  late final bool _ownsService;
  late Future<_MarketplaceCatalogData> _catalogFuture;
  String? _authToken;
  bool _catalogInitialized = false;
  Timer? _searchDebounce;
  String? _selectedCategoryId;
  String? _selectedCondition;
  final Map<String, bool> _wishlistOverrides = {};
  int _page = 1;
  _ProductSort _sort = _ProductSort.newest;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? MarketplaceService();
    _ownsService = widget.service == null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = AuthScope.maybeOf(context)?.token;
    if (!_catalogInitialized || token != _authToken) {
      if (_catalogInitialized) _wishlistOverrides.clear();
      _authToken = token;
      _catalogInitialized = true;
      _catalogFuture = _fetchCatalog();
    }
  }

  Future<_MarketplaceCatalogData> _fetchCatalog() async {
    final responses = await Future.wait<Object>([
      _service.fetchCategories(),
      _service.fetchItems(
        query: _searchController.text,
        categoryId: _selectedCategoryId,
        condition: _selectedCondition,
        sort: _sort.apiValue,
        page: _page,
        authToken: _authToken,
      ),
    ]);
    return _MarketplaceCatalogData(
      categories: responses[0] as List<MarketplaceCategory>,
      itemPage: responses[1] as MarketplaceItemPage,
    );
  }

  void _reload({bool resetPage = false}) {
    setState(() {
      if (resetPage) _page = 1;
      _catalogFuture = _fetchCatalog();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    if (_ownsService) _service.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _reload(resetPage: true);
    });
  }

  Future<bool> _toggleWishlist(MarketplaceItem product) async {
    final token = _authToken;
    if (token == null || token.isEmpty) {
      _promptLogin();
      return false;
    }

    final wasWishlisted = _wishlistOverrides[product.id] ?? product.wishlisted;
    setState(() => _wishlistOverrides[product.id] = !wasWishlisted);
    try {
      await _service.toggleWishlist(product.id, token: token);
      if (!mounted) return false;
      setState(() => _wishlistOverrides.remove(product.id));
      _reload();
      return true;
    } on MarketplaceApiException catch (error) {
      if (!mounted) return false;
      setState(() => _wishlistOverrides.remove(product.id));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
      return false;
    }
  }

  void _promptLogin() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Login untuk menyimpan item ke wishlist.'),
        action: SnackBarAction(
          label: 'Login',
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
        ),
      ),
    );
  }

  void _openMarketplaceProfile() {
    final token = _authToken;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Login untuk membuka profil marketplace.'),
          action: SnackBarAction(
            label: 'Login',
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => MarketplaceProfilePage(service: _service),
      ),
    );
  }

  void _showWishlist() {
    final token = _authToken;
    if (token == null || token.isEmpty) {
      _promptLogin();
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.thriftColors.surface,
      showDragHandle: true,
      builder: (context) => _WishlistSheet(
        service: _service,
        token: token,
        onChanged: () => _reload(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ThriftioAppBar(title: 'Pasar'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _SearchField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            onClear: () {
              _searchController.clear();
              _searchDebounce?.cancel();
              _reload(resetPage: true);
            },
          ),
          const SizedBox(height: 16),
          _MarketplaceBanner(onSellTap: _showSellDialog),
          const SizedBox(height: 22),
          FutureBuilder<_MarketplaceCatalogData>(
            future: _catalogFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 56),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return _CatalogError(
                  message: snapshot.error is MarketplaceApiException
                      ? (snapshot.error! as MarketplaceApiException).message
                      : 'Marketplace tidak dapat dimuat.',
                  onRetry: () => _reload(),
                );
              }
              final catalog = snapshot.data;
              if (catalog == null) {
                return _CatalogError(
                  message: 'Data marketplace tidak tersedia.',
                  onRetry: () => _reload(),
                );
              }
              return _buildCatalog(context, catalog);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCatalog(BuildContext context, _MarketplaceCatalogData catalog) {
    final c = context.thriftColors;
    final products = catalog.itemPage.items;
    final categories = catalog.categories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
            NeoButton(
              label: 'Toko Saya',
              icon: Icons.storefront_outlined,
              compact: true,
              variant: NeoButtonVariant.mustard,
              onPressed: _openMarketplaceProfile,
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: _showWishlist,
              tooltip: 'Wishlist',
              icon: Icon(Icons.favorite_border_rounded, color: c.accent),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _SortButton(
              selected: _sort,
              onSelected: (sort) {
                setState(() {
                  _sort = sort;
                  _page = 1;
                  _catalogFuture = _fetchCatalog();
                });
              },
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
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _CategoryChip(
                key: const ValueKey('marketplace-category-all'),
                label: 'Semua',
                selected: _selectedCategoryId == null,
                onTap: () {
                  setState(() {
                    _selectedCategoryId = null;
                    _page = 1;
                    _catalogFuture = _fetchCatalog();
                  });
                },
              ),
              for (final category in categories) ...[
                const SizedBox(width: 8),
                _CategoryChip(
                  key: ValueKey('marketplace-category-${category.id}'),
                  label: category.name,
                  selected: _selectedCategoryId == category.id,
                  onTap: () {
                    setState(() {
                      _selectedCategoryId = category.id;
                      _page = 1;
                      _catalogFuture = _fetchCatalog();
                    });
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              '${catalog.itemPage.totalCount} item',
              style: TextStyle(
                color: c.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_selectedCondition != null) ...[
              const SizedBox(width: 8),
              NeoPill(
                label: _conditionLabel(_selectedCondition!),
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
                _selectedCategoryId = null;
                _selectedCondition = null;
                _page = 1;
                _catalogFuture = _fetchCatalog();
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
                isWishlisted:
                    _wishlistOverrides[product.id] ?? product.wishlisted,
                onWishlistTap: () {
                  _toggleWishlist(product);
                },
                onTap: () => _showProductDetails(context, product),
              );
            },
          ),
        if (_page > 1 || catalog.itemPage.hasNext) ...[
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Halaman $_page',
                style: TextStyle(
                  color: c.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                children: [
                  if (_page > 1)
                    NeoButton(
                      label: 'Sebelumnya',
                      variant: NeoButtonVariant.outline,
                      compact: true,
                      onPressed: () => _changePage(_page - 1),
                    ),
                  if (_page > 1 && catalog.itemPage.hasNext)
                    const SizedBox(width: 8),
                  if (catalog.itemPage.hasNext)
                    NeoButton(
                      label: 'Berikutnya',
                      variant: NeoButtonVariant.mustard,
                      compact: true,
                      onPressed: () => _changePage(_page + 1),
                    ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }

  void _changePage(int page) {
    setState(() {
      _page = page;
      _catalogFuture = _fetchCatalog();
    });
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
      setState(() {
        _selectedCondition = condition;
        _page = 1;
        _catalogFuture = _fetchCatalog();
      });
    }
  }

  void _showProductDetails(BuildContext context, MarketplaceItem product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.thriftColors.surface,
      showDragHandle: true,
      builder: (context) => _ProductDetailsSheet(
        service: _service,
        product: product,
        authToken: _authToken,
        isWishlisted: _wishlistOverrides[product.id] ?? product.wishlisted,
        onWishlistTap: () => _toggleWishlist(product),
      ),
    );
  }

  Future<void> _showSellDialog() async {
    final token = _authToken;
    if (token == null || token.isEmpty) {
      _promptLogin();
      return;
    }

    try {
      final catalog = await _catalogFuture;
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.thriftColors.surface,
        showDragHandle: true,
        builder: (context) => SellerInventorySheet(
          service: _service,
          token: token,
          categories: catalog.categories,
          onChanged: () => _reload(),
        ),
      );
    } on MarketplaceApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

class _MarketplaceCatalogData {
  const _MarketplaceCatalogData({
    required this.categories,
    required this.itemPage,
  });

  final List<MarketplaceCategory> categories;
  final MarketplaceItemPage itemPage;
}

enum _ProductSort {
  newest('newest'),
  oldest('oldest'),
  priceAscending('price_asc'),
  priceDescending('price_desc');

  const _ProductSort(this.apiValue);
  final String apiValue;
}

String _conditionLabel(String condition) => switch (condition) {
  'new' => 'Baru',
  'preloved' => 'Preloved',
  'used' => 'Bekas',
  _ => condition,
};

class _CatalogError extends StatelessWidget {
  const _CatalogError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: NeoCard(
        child: Column(
          children: [
            Icon(Icons.cloud_off_rounded, color: c.accent, size: 34),
            const SizedBox(height: 10),
            Text(
              'Gagal memuat marketplace',
              style: TextStyle(
                color: c.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 14),
            NeoButton(label: 'Coba Lagi', compact: true, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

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
    super.key,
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
        PopupMenuItem(value: _ProductSort.oldest, child: Text('Terlama')),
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

  final MarketplaceItem product;
  final bool isWishlisted;
  final VoidCallback onWishlistTap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final itemColor = _productColor(product.categoryName, c);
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
                    child: product.imageUrl == null
                        ? Icon(
                            _marketplaceCategoryIcon(product.categoryName),
                            size: 58,
                            color: c.textPrimary.withValues(alpha: 0.72),
                          )
                        : Image.network(
                            product.imageUrl!,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              _marketplaceCategoryIcon(product.categoryName),
                              size: 58,
                              color: c.textPrimary.withValues(alpha: 0.72),
                            ),
                          ),
                  ),
                  Positioned(
                    top: 9,
                    left: 9,
                    child: NeoPill(
                      label: product.conditionDisplay,
                      backgroundColor: c.surface,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Tooltip(
                      message: isWishlisted
                          ? 'Hapus dari wishlist'
                          : 'Simpan ke wishlist',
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
                  '${product.categoryName} · @${product.sellerUsername}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.textSecondary, fontSize: 10),
                ),
                const SizedBox(height: 7),
                Text(
                  _formatMarketplacePrice(product.price),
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
    final options = <String?>[null, 'new', 'preloved', 'used'];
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
                title: Text(
                  option == null ? 'Semua kondisi' : _conditionLabel(option),
                ),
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
    required this.service,
    required this.product,
    required this.authToken,
    required this.isWishlisted,
    required this.onWishlistTap,
  });

  final MarketplaceService service;
  final MarketplaceItem product;
  final String? authToken;
  final bool isWishlisted;
  final Future<bool> Function() onWishlistTap;

  @override
  State<_ProductDetailsSheet> createState() => _ProductDetailsSheetState();
}

class _ProductDetailsSheetState extends State<_ProductDetailsSheet> {
  late bool _isWishlisted;
  late Future<MarketplaceItem> _itemFuture;
  bool _wishlistRequestPending = false;

  @override
  void initState() {
    super.initState();
    _isWishlisted = widget.isWishlisted;
    _itemFuture = widget.service.fetchItem(
      widget.product.id,
      authToken: widget.authToken,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return FutureBuilder<MarketplaceItem>(
      future: _itemFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          final message = snapshot.error is MarketplaceApiException
              ? (snapshot.error! as MarketplaceApiException).message
              : 'Detail barang tidak dapat dimuat.';
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  NeoButton(
                    label: 'Coba Lagi',
                    compact: true,
                    onPressed: () {
                      setState(() {
                        _itemFuture = widget.service.fetchItem(
                          widget.product.id,
                          authToken: widget.authToken,
                        );
                      });
                    },
                  ),
                ],
              ),
            ),
          );
        }
        return _buildDetails(context, snapshot.data!);
      },
    );
  }

  Widget _buildDetails(BuildContext context, MarketplaceItem product) {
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
              child: product.imageUrl == null
                  ? Icon(
                      _marketplaceCategoryIcon(product.categoryName),
                      size: 76,
                      color: c.textSecondary,
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        product.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          _marketplaceCategoryIcon(product.categoryName),
                          size: 76,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            NeoPill(
              label: product.conditionDisplay,
              backgroundColor: c.category,
            ),
            const SizedBox(height: 10),
            Text(
              product.title,
              style: TextStyle(
                color: c.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${product.categoryName} · dijual oleh @${product.sellerUsername}',
              style: TextStyle(color: c.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 10),
            Text(
              _formatMarketplacePrice(product.price),
              style: TextStyle(
                color: c.accent,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              product.description.isEmpty
                  ? 'Temukan item preloved pilihan dan beri kesempatan baru '
                        'untuk pakaian favorit ini.'
                  : product.description,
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
                    label: product.isAvailable ? 'Hubungi penjual' : 'Terjual',
                    icon: Icons.chat_bubble_outline_rounded,
                    onPressed: product.isAvailable
                        ? () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Fitur chat akan segera hadir.'),
                              ),
                            );
                          }
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  onPressed: _wishlistRequestPending
                      ? null
                      : () async {
                          setState(() => _wishlistRequestPending = true);
                          final succeeded = await widget.onWishlistTap();
                          if (!mounted) return;
                          setState(() {
                            if (succeeded) {
                              _isWishlisted = !_isWishlisted;
                            }
                            _wishlistRequestPending = false;
                          });
                        },
                  tooltip: _isWishlisted
                      ? 'Hapus dari wishlist'
                      : 'Simpan ke wishlist',
                  icon: Icon(
                    _wishlistRequestPending
                        ? Icons.hourglass_top_rounded
                        : _isWishlisted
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

IconData _marketplaceCategoryIcon(String category) =>
    switch (category.toLowerCase()) {
      'outerwear' || 'jacket' => Icons.checkroom_outlined,
      'bawahan' || 'pants' => Icons.dry_cleaning_outlined,
      'atasan' || 'shirt' => Icons.style_outlined,
      'sepatu' || 'shoes' => Icons.hiking_outlined,
      _ => Icons.checkroom_outlined,
    };

class _WishlistSheet extends StatefulWidget {
  const _WishlistSheet({
    required this.service,
    required this.token,
    required this.onChanged,
  });

  final MarketplaceService service;
  final String token;
  final VoidCallback onChanged;

  @override
  State<_WishlistSheet> createState() => _WishlistSheetState();
}

class _WishlistSheetState extends State<_WishlistSheet> {
  late Future<List<MarketplaceItem>> _wishlistFuture;

  @override
  void initState() {
    super.initState();
    _wishlistFuture = widget.service.fetchWishlist(token: widget.token);
  }

  Future<List<MarketplaceItem>> _removeAndReload(MarketplaceItem item) async {
    await widget.service.removeFromWishlist(item.id, token: widget.token);
    widget.onChanged();
    return widget.service.fetchWishlist(token: widget.token);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wishlist',
              style: TextStyle(
                color: c.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<MarketplaceItem>>(
              future: _wishlistFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 42),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  final message = snapshot.error is MarketplaceApiException
                      ? (snapshot.error! as MarketplaceApiException).message
                      : 'Wishlist tidak dapat dimuat.';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      children: [
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: c.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        NeoButton(
                          label: 'Coba Lagi',
                          compact: true,
                          onPressed: () {
                            setState(() {
                              _wishlistFuture = widget.service.fetchWishlist(
                                token: widget.token,
                              );
                            });
                          },
                        ),
                      ],
                    ),
                  );
                }

                final items = snapshot.data!;
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        'Belum ada item tersimpan.',
                        style: TextStyle(color: c.textSecondary),
                      ),
                    ),
                  );
                }

                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.55,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => Divider(color: c.surfaceAlt),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${item.categoryName} · ${_formatMarketplacePrice(item.price)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: c.textSecondary),
                        ),
                        trailing: IconButton(
                          tooltip: 'Hapus dari wishlist',
                          onPressed: () {
                            setState(() {
                              _wishlistFuture = _removeAndReload(item);
                            });
                          },
                          icon: Icon(Icons.favorite_rounded, color: c.accent),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _formatMarketplacePrice(String rawPrice) {
  final amount = num.tryParse(rawPrice);
  if (amount == null) return rawPrice;

  final digits = amount.toInt().toString();
  final formatted = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      formatted.write('.');
    }
    formatted.write(digits[index]);
  }
  return 'Rp $formatted';
}
