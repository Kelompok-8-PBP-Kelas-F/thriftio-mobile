// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/marketplace/models/marketplace_item.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';
import 'package:thriftio_mobile/features/marketplace/widgets/seller_inventory_sheet.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

enum MarketplaceProfileSection { buyer, seller }

class MarketplaceProfilePage extends StatefulWidget {
  const MarketplaceProfilePage({
    super.key,
    required this.service,
    this.initialSection = MarketplaceProfileSection.seller,
  });

  final MarketplaceService service;
  final MarketplaceProfileSection initialSection;

  @override
  State<MarketplaceProfilePage> createState() => _MarketplaceProfilePageState();
}

class _MarketplaceProfilePageState extends State<MarketplaceProfilePage> {
  late MarketplaceProfileSection _section;
  String? _authToken;
  String _username = '';
  bool _profileInitialized = false;
  Future<List<MarketplaceItem>>? _sellerItemsFuture;
  Future<List<MarketplaceCategory>>? _categoriesFuture;
  Future<List<MarketplaceItem>>? _wishlistFuture;
  final Set<String> _updatingItems = {};
  final Set<String> _removingWishlistItems = {};

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.maybeOf(context);
    final token = auth?.token;
    final username = auth?.user?.username ?? '';
    if (!_profileInitialized || token != _authToken || username != _username) {
      _profileInitialized = true;
      _authToken = token;
      _username = username;
      _updatingItems.clear();
      _removingWishlistItems.clear();
      if (token == null || token.isEmpty) {
        _sellerItemsFuture = null;
        _categoriesFuture = null;
        _wishlistFuture = null;
      } else {
        _sellerItemsFuture = _fetchAllSellerItems(token);
        _categoriesFuture = widget.service.fetchCategories();
        _wishlistFuture = _section == MarketplaceProfileSection.buyer
            ? widget.service.fetchWishlist(token: token)
            : null;
      }
    }
  }

  Future<List<MarketplaceItem>> _fetchAllSellerItems(String token) async {
    final items = <MarketplaceItem>[];
    var page = 1;
    late MarketplaceItemPage result;
    do {
      result = await widget.service.fetchSellerItems(token: token, page: page);
      items.addAll(result.items);
      page++;
    } while (result.hasNext);
    return items;
  }

  void _loadWishlist() {
    final token = _authToken;
    if (token != null && token.isNotEmpty) {
      _wishlistFuture ??= widget.service.fetchWishlist(token: token);
    }
  }

  void _selectSection(MarketplaceProfileSection section) {
    setState(() {
      _section = section;
      if (section == MarketplaceProfileSection.buyer) _loadWishlist();
    });
  }

  void _reloadSellerItems() {
    final token = _authToken;
    if (token == null || token.isEmpty) return;
    setState(() {
      _sellerItemsFuture = _fetchAllSellerItems(token);
    });
  }

  void _reloadWishlist() {
    final token = _authToken;
    if (token == null || token.isEmpty) return;
    setState(() {
      _wishlistFuture = widget.service.fetchWishlist(token: token);
    });
  }

  Future<void> _openItemForm({MarketplaceItem? item}) async {
    final token = _authToken;
    final categoriesFuture = _categoriesFuture;
    if (token == null || categoriesFuture == null) return;
    try {
      final categories = await categoriesFuture;
      if (!mounted || token != _authToken) return;
      final savedItem = await showModalBottomSheet<MarketplaceItem>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.thriftColors.surface,
        showDragHandle: true,
        builder: (context) => MarketplaceItemFormSheet(
          service: widget.service,
          token: token,
          categories: categories,
          initialItem: item,
        ),
      );
      if (savedItem != null && mounted) _reloadSellerItems();
    } on MarketplaceApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _toggleAvailability(MarketplaceItem item) async {
    final token = _authToken;
    if (token == null || token.isEmpty) return;
    final categoryId = item.categoryId;
    if (categoryId == null) {
      _showMessage('Kategori barang tidak tersedia untuk diperbarui.');
      return;
    }
    setState(() => _updatingItems.add(item.id));
    try {
      await widget.service.updateSellerItem(
        item.id,
        MarketplaceItemDraft(
          title: item.title,
          description: item.description,
          price: item.price,
          condition: item.condition,
          categoryId: categoryId,
          isAvailable: !item.isAvailable,
        ),
        token: token,
      );
      if (mounted) _reloadSellerItems();
    } on MarketplaceApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _updatingItems.remove(item.id));
    }
  }

  Future<void> _removeWishlistItem(MarketplaceItem item) async {
    final token = _authToken;
    if (token == null || token.isEmpty) return;
    setState(() => _removingWishlistItems.add(item.id));
    try {
      await widget.service.removeFromWishlist(item.id, token: token);
      if (mounted) _reloadWishlist();
    } on MarketplaceApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _removingWishlistItems.remove(item.id));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    if (_authToken == null || _authToken!.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil Marketplace')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Login untuk mengakses profil marketplace.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.textSecondary),
                ),
                const SizedBox(height: 12),
                NeoButton(
                  label: 'Login',
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.login),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Marketplace')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          NeoCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: c.mustard,
                  foregroundColor: c.textPrimary,
                  child: Text(
                    _username.isEmpty
                        ? '?'
                        : _username.characters.first.toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Pembeli & Penjual',
                        style: TextStyle(color: c.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.verified_outlined, color: c.hero),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _ProfileSectionSwitch(selected: _section, onSelected: _selectSection),
          const SizedBox(height: 18),
          if (_section == MarketplaceProfileSection.seller)
            _buildSellerSection(context)
          else
            _buildBuyerSection(context),
        ],
      ),
    );
  }

  Widget _buildSellerSection(BuildContext context) {
    final c = context.thriftColors;
    final future = _sellerItemsFuture;
    if (future == null) return const SizedBox.shrink();
    return FutureBuilder<List<MarketplaceItem>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 56),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return _ProfileLoadError(
            message: snapshot.error is MarketplaceApiException
                ? (snapshot.error! as MarketplaceApiException).message
                : 'Toko tidak dapat dimuat.',
            onRetry: _reloadSellerItems,
          );
        }

        final items = snapshot.data!;
        final activeCount = items.where((item) => item.isAvailable).length;
        final soldCount = items.length - activeCount;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.hero,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: c.shadow,
                    offset: const Offset(3, 3),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Row(
                children: [
                  _SellerStat(value: '$activeCount', label: 'Aktif'),
                  _SellerStat(value: '$soldCount', label: 'Terjual'),
                  _SellerStat(value: '${items.length}', label: 'Semua barang'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Barang jualanku',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                NeoButton(
                  label: 'Tambah Barang',
                  icon: Icons.add_rounded,
                  compact: true,
                  variant: NeoButtonVariant.primary,
                  onPressed: () => _openItemForm(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              _EmptyProfileSection(
                icon: Icons.storefront_outlined,
                message: 'Toko masih kosong. Tambahkan barang pertamamu!',
              )
            else
              for (final item in items) ...[
                _SellerListingCard(
                  item: item,
                  isUpdating: _updatingItems.contains(item.id),
                  onEdit: () => _openItemForm(item: item),
                  onToggleAvailability: () => _toggleAvailability(item),
                ),
                const SizedBox(height: 12),
              ],
          ],
        );
      },
    );
  }

  Widget _buildBuyerSection(BuildContext context) {
    final future = _wishlistFuture;
    if (future == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return FutureBuilder<List<MarketplaceItem>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 56),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return _ProfileLoadError(
            message: snapshot.error is MarketplaceApiException
                ? (snapshot.error! as MarketplaceApiException).message
                : 'Wishlist tidak dapat dimuat.',
            onRetry: _reloadWishlist,
          );
        }

        final items = snapshot.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wishlist Saya',
              style: TextStyle(
                color: context.thriftColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const _EmptyProfileSection(
                icon: Icons.favorite_border_rounded,
                message: 'Belum ada barang tersimpan di wishlist.',
              )
            else
              for (final item in items) ...[
                _WishlistListingCard(
                  item: item,
                  isRemoving: _removingWishlistItems.contains(item.id),
                  onRemove: () => _removeWishlistItem(item),
                ),
                const SizedBox(height: 12),
              ],
          ],
        );
      },
    );
  }
}

class _ProfileSectionSwitch extends StatelessWidget {
  const _ProfileSectionSwitch({
    required this.selected,
    required this.onSelected,
  });

  final MarketplaceProfileSection selected;
  final ValueChanged<MarketplaceProfileSection> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final section in MarketplaceProfileSection.values) ...[
          if (section != MarketplaceProfileSection.values.first)
            const SizedBox(width: 10),
          Expanded(
            child: NeoButton(
              label: section == MarketplaceProfileSection.buyer
                  ? 'Pembeli'
                  : 'Penjual',
              icon: section == MarketplaceProfileSection.buyer
                  ? Icons.favorite_border_rounded
                  : Icons.storefront_outlined,
              variant: section == selected
                  ? NeoButtonVariant.mustard
                  : NeoButtonVariant.outline,
              onPressed: () => onSelected(section),
            ),
          ),
        ],
      ],
    );
  }
}

class _SellerStat extends StatelessWidget {
  const _SellerStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: c.textOnHero,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.textOnHero, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _SellerListingCard extends StatelessWidget {
  const _SellerListingCard({
    required this.item,
    required this.isUpdating,
    required this.onEdit,
    required this.onToggleAvailability,
  });

  final MarketplaceItem item;
  final bool isUpdating;
  final VoidCallback onEdit;
  final VoidCallback onToggleAvailability;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      padding: const EdgeInsets.all(10),
      borderRadius: 12,
      shadowOffset: 2,
      child: Column(
        children: [
          Row(
            children: [
              _ProfileItemImage(imageUrl: item.imageUrl, size: 52),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${item.categoryName} · ${item.conditionDisplay}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.textSecondary, fontSize: 10),
                    ),
                    Text(
                      _formatMarketplacePrice(item.price),
                      style: TextStyle(
                        color: c.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              NeoPill(
                label: item.isAvailable ? 'Tersedia' : 'Terjual',
                backgroundColor: item.isAvailable ? c.category : c.mustard,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: NeoButton(
                  label: 'Edit',
                  compact: true,
                  variant: NeoButtonVariant.outline,
                  onPressed: onEdit,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: NeoButton(
                  label: item.isAvailable ? 'Tandai Terjual' : 'Aktifkan Lagi',
                  compact: true,
                  variant: NeoButtonVariant.mustard,
                  onPressed: isUpdating ? null : onToggleAvailability,
                ),
              ),
              if (isUpdating) ...[
                const SizedBox(width: 8),
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _WishlistListingCard extends StatelessWidget {
  const _WishlistListingCard({
    required this.item,
    required this.isRemoving,
    required this.onRemove,
  });

  final MarketplaceItem item;
  final bool isRemoving;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      padding: const EdgeInsets.all(10),
      borderRadius: 12,
      shadowOffset: 2,
      child: Row(
        children: [
          _ProfileItemImage(imageUrl: item.imageUrl, size: 58),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: c.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${item.categoryName} · ${item.conditionDisplay}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.textSecondary, fontSize: 10),
                ),
                Text(
                  _formatMarketplacePrice(item.price),
                  style: TextStyle(
                    color: c.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: isRemoving ? null : onRemove,
            tooltip: 'Hapus dari wishlist',
            icon: isRemoving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.favorite_rounded, color: c.accent),
          ),
        ],
      ),
    );
  }
}

class _ProfileItemImage extends StatelessWidget {
  const _ProfileItemImage({required this.imageUrl, required this.size});

  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final url = imageUrl;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: c.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? Icon(Icons.checkroom_outlined, color: c.textSecondary, size: 27)
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(
                Icons.checkroom_outlined,
                color: c.textSecondary,
                size: 27,
              ),
            ),
    );
  }
}

class _EmptyProfileSection extends StatelessWidget {
  const _EmptyProfileSection({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Icon(icon, size: 34, color: c.textSecondary),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ProfileLoadError extends StatelessWidget {
  const _ProfileLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.textSecondary),
          ),
          const SizedBox(height: 12),
          NeoButton(label: 'Coba Lagi', compact: true, onPressed: onRetry),
        ],
      ),
    );
  }
}

String _formatMarketplacePrice(String value) {
  final amount = num.tryParse(value);
  if (amount == null) return 'Rp $value';
  final wholeAmount = amount.toInt().toString();
  final grouped = wholeAmount.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp $grouped';
}
