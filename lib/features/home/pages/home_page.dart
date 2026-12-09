import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/event/models/event.dart';
import 'package:thriftio_mobile/features/event/pages/event_detail_page.dart';
import 'package:thriftio_mobile/features/forum/models/forum_post.dart';
import 'package:thriftio_mobile/features/forum/pages/forum_post_detail_page.dart';
import 'package:thriftio_mobile/features/forum/widgets/forum_network_image.dart';
import 'package:thriftio_mobile/features/home/services/home_feed_service.dart';
import 'package:thriftio_mobile/features/marketplace/models/marketplace_item.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';
import 'package:thriftio_mobile/shared/widgets/thriftio_app_bar.dart';

/// Landing Page / Beranda Thrift.io (terhubung ke data live Marketplace, Event, & Forum).
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.feedService,
    this.onNavigateToMarketplace,
    this.onNavigateToEvent,
    this.onNavigateToForum,
    this.onNavigateToOutfit,
  });

  final HomeFeedService? feedService;
  final VoidCallback? onNavigateToMarketplace;
  final VoidCallback? onNavigateToEvent;
  final VoidCallback? onNavigateToForum;
  final VoidCallback? onNavigateToOutfit;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeFeedService _feedService;
  late final bool _ownsService;

  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  bool _isLoading = true;

  List<MarketplaceItem> _products = const [];
  List<String> _categories = const ['Semua'];
  Event? _featuredEvent;
  ForumPost? _topForumPost;
  String? _productsError;
  String? _eventError;
  String? _forumError;

  final Set<String> _wishlistedIds = {};

  @override
  void initState() {
    super.initState();
    _ownsService = widget.feedService == null;
    _feedService =
        widget.feedService ??
        HomeFeedService(
          authTokenProvider: () => mounted
              ? context
                    .getInheritedWidgetOfExactType<AuthScope>()
                    ?.notifier
                    ?.token
              : null,
        );
    _loadFeed();
  }

  @override
  void dispose() {
    if (_ownsService) {
      _feedService.dispose();
    }
    super.dispose();
  }

  Future<void> _loadFeed() async {
    setState(() => _isLoading = true);
    final data = await _feedService.loadFeed();
    if (!mounted) return;
    setState(() {
      _products = data.products;
      _categories = data.categories;
      if (!_categories.contains(_selectedCategory)) {
        _selectedCategory = 'Semua';
      }
      _featuredEvent = data.featuredEvent;
      _topForumPost = data.topForumPost;
      _productsError = data.productsError;
      _eventError = data.eventError;
      _forumError = data.forumError;
      _wishlistedIds
        ..clear()
        ..addAll(data.products.where((p) => p.wishlisted).map((p) => p.id));
      _isLoading = false;
    });
  }

  List<MarketplaceItem> get _filteredProducts {
    final q = _searchQuery.trim().toLowerCase();
    return _products
        .where((item) {
          final matchesCategory =
              _selectedCategory == 'Semua' ||
              item.categoryName.toLowerCase() ==
                  _selectedCategory.toLowerCase();
          final matchesQuery =
              q.isEmpty ||
              item.title.toLowerCase().contains(q) ||
              item.categoryName.toLowerCase().contains(q) ||
              item.sellerUsername.toLowerCase().contains(q);
          return matchesCategory && matchesQuery;
        })
        .take(4)
        .toList(growable: false);
  }

  Future<void> _toggleWishlist(MarketplaceItem item) async {
    final token = context
        .getInheritedWidgetOfExactType<AuthScope>()
        ?.notifier
        ?.token
        ?.trim();
    if (token == null || token.isEmpty) {
      _showSnackBar('Silakan login terlebih dahulu untuk menyimpan wishlist.');
      return;
    }

    final wasWished = _wishlistedIds.contains(item.id);
    setState(() {
      if (wasWished) {
        _wishlistedIds.remove(item.id);
      } else {
        _wishlistedIds.add(item.id);
      }
    });

    try {
      await _feedService.marketplaceService.toggleWishlist(
        item.id,
        token: token,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (wasWished) {
          _wishlistedIds.add(item.id);
        } else {
          _wishlistedIds.remove(item.id);
        }
      });
      final msg = e is MarketplaceApiException
          ? e.message
          : 'Gagal memperbarui wishlist.';
      _showSnackBar(msg);
    }
  }

  Future<void> _openEventDetail(Event event) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventDetailPage(
          event: event,
          service: _feedService.eventService,
        ),
      ),
    );
  }

  Future<void> _openForumDetail(ForumPost post) async {
    final updated = await Navigator.of(context).push<ForumPost>(
      MaterialPageRoute(
        builder: (_) => ForumPostDetailPage(
          post: post,
          service: _feedService.forumService,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _topForumPost = updated);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final products = _filteredProducts;

    return Scaffold(
      appBar: const ThriftioAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadFeed,
        color: c.hero,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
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
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = _categories[index];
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

            // 4. Pilihan & New Arrivals (Live Marketplace)
            _SectionHeader(
              title: 'Pilihan & New Arrivals',
              actionLabel: 'Lihat semua →',
              onActionTap: widget.onNavigateToMarketplace,
            ),
            const SizedBox(height: 10),
            if (_isLoading && _products.isEmpty)
              _SectionLoadingCard(color: c.hero)
            else if (_productsError != null && _products.isEmpty)
              _SectionRetryCard(
                message: _productsError!,
                onRetry: _loadFeed,
              )
            else if (products.isEmpty)
              NeoCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: Text(
                      'Belum ada barang yang cocok dengan filter ini.',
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
                  return _LiveProductCard(
                    item: item,
                    isWishlisted: isWished,
                    onToggleWishlist: () => _toggleWishlist(item),
                    onTap: widget.onNavigateToMarketplace,
                  );
                },
              ),
            const SizedBox(height: 22),

            // 5. Bazar Thrift Terdekat (Live Event)
            _SectionHeader(
              title: 'Bazar Thrift Terdekat',
              actionLabel: 'Buka peta →',
              onActionTap: widget.onNavigateToEvent,
            ),
            const SizedBox(height: 10),
            if (_isLoading && _featuredEvent == null)
              _SectionLoadingCard(color: c.hero)
            else if (_featuredEvent != null)
              _LiveEventMiniCard(
                event: _featuredEvent!,
                onTap: () => _openEventDetail(_featuredEvent!),
              )
            else if (_eventError != null)
              _SectionRetryCard(message: _eventError!, onRetry: _loadFeed)
            else
              NeoCard(
                onTap: widget.onNavigateToEvent,
                child: Text(
                  'Belum ada bazar terdekat saat ini. Ketuk untuk melihat peta event.',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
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
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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

            // 7. Top Diskusi Forum (Live Forum)
            _SectionHeader(
              title: 'Top Diskusi Forum',
              actionLabel: 'Ke forum →',
              onActionTap: widget.onNavigateToForum,
            ),
            const SizedBox(height: 10),
            if (_isLoading && _topForumPost == null)
              _SectionLoadingCard(color: c.hero)
            else if (_topForumPost != null)
              _LiveForumHighlightCard(
                post: _topForumPost!,
                onTap: () => _openForumDetail(_topForumPost!),
              )
            else if (_forumError != null)
              _SectionRetryCard(message: _forumError!, onRetry: _loadFeed)
            else
              NeoCard(
                onTap: widget.onNavigateToForum,
                child: Text(
                  'Belum ada diskusi komunitas. Mulai obrolan pertama di Forum!',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionLoadingCard extends StatelessWidget {
  const _SectionLoadingCard({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return NeoCard(
      shadowOffset: 0,
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        ),
      ),
    );
  }
}

class _SectionRetryCard extends StatelessWidget {
  const _SectionRetryCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      shadowOffset: 0,
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12.5, color: c.textSecondary),
            ),
          ),
          const SizedBox(width: 10),
          NeoButton(
            label: 'Muat Ulang',
            compact: true,
            variant: NeoButtonVariant.outline,
            onPressed: onRetry,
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
                hintText: 'Cari preloved, kategori, atau penjual...',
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

class _LiveProductCard extends StatelessWidget {
  const _LiveProductCard({
    required this.item,
    required this.isWishlisted,
    required this.onToggleWishlist,
    this.onTap,
  });

  final MarketplaceItem item;
  final bool isWishlisted;
  final VoidCallback onToggleWishlist;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final hasImage = item.imageUrl != null && item.imageUrl!.trim().isNotEmpty;
    final sellerHandle = item.sellerUsername.isEmpty
        ? ''
        : (item.sellerUsername.startsWith('@')
              ? item.sellerUsername
              : '@${item.sellerUsername}');

    return NeoCard(
      padding: EdgeInsets.zero,
      borderRadius: 14,
      shadowOffset: 3,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12.5),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasImage)
                    ForumNetworkImage(
                      imageUrl: item.imageUrl!,
                      height: 150,
                      borderRadius: 0,
                      enablePreviewOnTap: false,
                    )
                  else
                    Container(
                      color: c.surfaceAlt,
                      child: Center(
                        child: Icon(
                          Icons.checkroom_outlined,
                          size: 40,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: NeoPill(
                      label: item.conditionDisplay,
                      backgroundColor: _conditionColor(item.condition, c),
                      foregroundColor: AppColors.ink,
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: InkWell(
                      customBorder: const CircleBorder(),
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
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.categoryName.isNotEmpty && sellerHandle.isNotEmpty
                      ? '${item.categoryName} · $sellerHandle'
                      : (item.categoryName.isNotEmpty
                            ? item.categoryName
                            : sellerHandle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: c.textSecondary),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatRupiah(item.price),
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

  Color _conditionColor(String condition, ThriftioColors c) {
    final lower = condition.toLowerCase();
    if (lower.contains('new') || lower.contains('baru')) return c.category;
    if (lower.contains('good') || lower.contains('preloved')) return c.mustard;
    return c.surfaceAlt;
  }
}

class _LiveEventMiniCard extends StatelessWidget {
  const _LiveEventMiniCard({required this.event, this.onTap});

  final Event event;
  final VoidCallback? onTap;

  static const _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MEI',
    'JUN',
    'JUL',
    'AGU',
    'SEP',
    'OKT',
    'NOV',
    'DES',
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final day = event.date.day.toString().padLeft(2, '0');
    final month = _months[event.date.month - 1];
    final feeLabel = event.registrationFee <= 0
        ? 'Gratis'
        : _formatRupiah(event.registrationFee.toStringAsFixed(0));

    return NeoCard(
      padding: const EdgeInsets.all(12),
      shadowOffset: 3,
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
                  day,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                    color: c.textOnAccent,
                  ),
                ),
                Text(
                  month,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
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
                  event.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${event.location} · ${event.time}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    NeoPill(
                      label: event.category,
                      backgroundColor: c.mustard,
                      foregroundColor: AppColors.ink,
                    ),
                    NeoPill(
                      label: feeLabel,
                      backgroundColor: c.category,
                      foregroundColor: AppColors.ink,
                    ),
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

class _LiveForumHighlightCard extends StatelessWidget {
  const _LiveForumHighlightCard({required this.post, this.onTap});

  final ForumPost post;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      padding: const EdgeInsets.all(14),
      shadowOffset: 3,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NeoPill(
                label: post.categoryCode,
                backgroundColor: c.mustard,
                foregroundColor: AppColors.ink,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${post.authorHandle} · ${post.formatRelativeTime()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            post.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              height: 1.3,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                post.isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 15,
                color: c.accent,
              ),
              const SizedBox(width: 4),
              Text(
                '${post.totalLikes} suka',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(width: 14),
              Icon(
                Icons.chat_bubble_outline_rounded,
                size: 14,
                color: c.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                '${post.totalComments} balasan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _formatRupiah(String rawPrice) {
  final parsed = double.tryParse(rawPrice.replaceAll(',', '.'));
  if (parsed == null) return 'Rp $rawPrice';
  final digits = parsed.round().toString();
  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    if (i > 0 && remaining % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return 'Rp $buffer';
}
