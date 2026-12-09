import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/auth/widgets/auth_widgets.dart';
import 'package:thriftio_mobile/features/marketplace/models/marketplace_item.dart';
import 'package:thriftio_mobile/features/marketplace/pages/marketplace_profile_page.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';
import 'package:thriftio_mobile/features/marketplace/widgets/seller_inventory_sheet.dart';
import 'package:thriftio_mobile/features/profile/models/user_profile.dart';
import 'package:thriftio_mobile/features/profile/pages/edit_profile_page.dart';
import 'package:thriftio_mobile/features/profile/services/profile_service.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    this.username,
    this.profileService,
    this.marketplaceService,
  });

  final String? username;
  final ProfileService? profileService;
  final MarketplaceService? marketplaceService;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileService _profileService;
  late final bool _ownsProfileService;
  late final MarketplaceService _marketplaceService;
  late final bool _ownsMarketplaceService;

  String? _authToken;
  String? _authUsername;
  bool _initialized = false;
  Future<UserProfile>? _profileFuture;
  UserProfile? _overrideProfile;
  final Map<String, bool> _wishlistOverrides = {};

  static const _pastelColors = [
    Color(0xFFC8D5B9),
    Color(0xFF8FC0A9),
    Color(0xFFFAF3DD),
    Color(0xFFD4A373),
  ];

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    _ownsProfileService = widget.profileService == null;
    _marketplaceService = widget.marketplaceService ?? MarketplaceService();
    _ownsMarketplaceService = widget.marketplaceService == null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.maybeOf(context);
    final token = auth?.token;
    final authUsername = auth?.user?.username;

    if (!_initialized ||
        token != _authToken ||
        authUsername != _authUsername) {
      _initialized = true;
      _authToken = token;
      _authUsername = authUsername;
      _overrideProfile = null;
      _wishlistOverrides.clear();
      _profileFuture = _buildProfileFuture(token);
    }
  }

  Future<UserProfile>? _buildProfileFuture(String? token) {
    final targetUsername = widget.username?.trim();
    if (targetUsername != null && targetUsername.isNotEmpty) {
      return _profileService.fetchUserProfile(targetUsername, token: token);
    }
    if (token != null && token.isNotEmpty) {
      return _profileService.fetchMyProfile(token: token);
    }
    return null;
  }

  Future<void> _reloadProfile() async {
    final future = _buildProfileFuture(_authToken);
    if (future == null) return;
    setState(() {
      _overrideProfile = null;
      _wishlistOverrides.clear();
      _profileFuture = future;
    });
    await future.catchError((_) => throw Exception());
  }

  Future<void> _openEditProfile(UserProfile profile) async {
    final token = _authToken;
    if (token == null || token.isEmpty) return;

    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute<UserProfile>(
        builder: (_) => EditProfilePage(
          initialProfile: profile,
          token: token,
          service: _profileService,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _overrideProfile = updated;
      });
    }
  }

  Future<void> _openWishlist() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MarketplaceProfilePage(
          service: _marketplaceService,
          initialSection: MarketplaceProfileSection.buyer,
        ),
      ),
    );
    if (mounted) {
      _reloadProfile();
    }
  }

  Future<void> _openSellerInventory() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MarketplaceProfilePage(
          service: _marketplaceService,
          initialSection: MarketplaceProfileSection.seller,
        ),
      ),
    );
    if (mounted) {
      _reloadProfile();
    }
  }

  Future<void> _openCreateFirstListing() async {
    final token = _authToken;
    if (token == null || token.isEmpty) return;

    try {
      final categories = await _marketplaceService.fetchCategories();
      if (!mounted) return;
      final saved = await showModalBottomSheet<MarketplaceItem>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.thriftColors.surface,
        showDragHandle: true,
        builder: (_) => MarketplaceItemFormSheet(
          service: _marketplaceService,
          token: token,
          categories: categories,
        ),
      );
      if (saved != null && mounted) {
        _reloadProfile();
      }
    } on MarketplaceApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<bool> _toggleWishlist(MarketplaceItem item) async {
    final token = _authToken;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Masuk untuk menyimpan item ke wishlist.'),
          action: SnackBarAction(
            label: 'Masuk',
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
          ),
        ),
      );
      return false;
    }

    final currentWishlisted = _wishlistOverrides[item.id] ?? item.wishlisted;
    final nextWishlisted = !currentWishlisted;
    try {
      await _marketplaceService.toggleWishlist(
        item.id,
        token: token,
      );
      if (mounted) {
        setState(() {
          _wishlistOverrides[item.id] = nextWishlisted;
        });
      }
      return nextWishlisted;
    } on MarketplaceApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
      return currentWishlisted;
    }
  }

  void _showListingDetail(MarketplaceItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.thriftColors.surface,
      showDragHandle: true,
      builder: (_) => _ProfileListingDetailSheet(
        item: item,
        initialWishlisted: _wishlistOverrides[item.id] ?? item.wishlisted,
        onToggleWishlist: () => _toggleWishlist(item),
      ),
    );
  }

  @override
  void dispose() {
    if (_ownsProfileService) _profileService.dispose();
    if (_ownsMarketplaceService) _marketplaceService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final auth = AuthScope.maybeOf(context);
    final future = _profileFuture;

    if (future == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: _GuestProfileView(c: c),
        ),
      );
    }

    final targetUsername = widget.username?.trim();
    final appBarTitle = (targetUsername != null && targetUsername.isNotEmpty)
        ? '@$targetUsername'
        : 'Profil';

    return Scaffold(
      appBar: AppBar(title: Text(appBarTitle)),
      body: FutureBuilder<UserProfile>(
        future: future,
        builder: (context, snapshot) {
          final profile = _overrideProfile ?? snapshot.data;

          if (snapshot.connectionState == ConnectionState.waiting &&
              profile == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError && profile == null) {
            final message = snapshot.error is ProfileApiException
                ? (snapshot.error! as ProfileApiException).message
                : 'Profil tidak dapat dimuat.';
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: NeoCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 36,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      NeoButton(
                        label: 'Coba Lagi',
                        icon: Icons.refresh_rounded,
                        variant: NeoButtonVariant.mustard,
                        onPressed: _reloadProfile,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          if (profile == null) {
            return const SizedBox.shrink();
          }

          return RefreshIndicator(
            onRefresh: _reloadProfile,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                _ProfileHeaderCard(
                  profile: profile,
                  onEditTap: profile.isOwner
                      ? () => _openEditProfile(profile)
                      : null,
                  onWishlistTap: profile.isOwner ? _openWishlist : null,
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        profile.isOwner
                            ? 'Listing kamu'
                            : 'Listing dari @${profile.username}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    if (profile.isOwner && profile.listings.isNotEmpty)
                      NeoButton(
                        label: 'Kelola',
                        icon: Icons.inventory_2_outlined,
                        variant: NeoButtonVariant.outline,
                        compact: true,
                        onPressed: _openSellerInventory,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (profile.listings.isEmpty)
                  NeoCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        children: [
                          Text(
                            'Belum ada listing.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: c.textSecondary,
                            ),
                          ),
                          if (profile.isOwner) ...[
                            const SizedBox(height: 14),
                            NeoButton(
                              label: 'Buat listing pertama',
                              variant: NeoButtonVariant.primary,
                              compact: true,
                              onPressed: _openCreateFirstListing,
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: profile.listings.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                    itemBuilder: (context, index) {
                      final item = profile.listings[index];
                      return _ProfileListingCard(
                        item: item,
                        placeholderColor:
                            _pastelColors[index % _pastelColors.length],
                        onTap: () => _showListingDetail(item),
                      );
                    },
                  ),
                if (profile.isOwner && auth != null) ...[
                  const SizedBox(height: 24),
                  AuthSubmitButton(
                    label: 'Keluar',
                    variant: NeoButtonVariant.primary,
                    onPressed: () async {
                      await auth.logout();
                      if (!context.mounted) return;
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        AppRoutes.root,
                        (_) => false,
                      );
                    },
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _GuestProfileView extends StatelessWidget {
  const _GuestProfileView({required this.c});

  final ThriftioColors c;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mode Tamu',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Masuk atau buat akun Thrift.io untuk menyimpan wishlist, ikut diskusi forum, dan membangun outfit.',
                style: TextStyle(
                  fontSize: 13,
                  height: 19 / 13,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              AuthSubmitButton(
                label: 'Masuk',
                variant: NeoButtonVariant.primary,
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.login),
              ),
              const SizedBox(height: 10),
              AuthSubmitButton(
                label: 'Daftar Sekarang',
                variant: NeoButtonVariant.mustard,
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.register),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.profile,
    this.onEditTap,
    this.onWishlistTap,
  });

  final UserProfile profile;
  final VoidCallback? onEditTap;
  final VoidCallback? onWishlistTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return NeoCard(
      shadowOffset: 4,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProfileAvatar(
                initial: profile.initial,
                avatarUrl: profile.avatarUrl,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${profile.username}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                    ),
                    if (profile.isOwner && onEditTap != null) ...[
                      const SizedBox(height: 10),
                      NeoButton(
                        label: 'Edit profil',
                        icon: Icons.edit_outlined,
                        variant: NeoButtonVariant.outline,
                        compact: true,
                        onPressed: onEditTap,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (profile.bio.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              profile.bio.trim(),
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: c.textPrimary,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              if (profile.location.trim().isNotEmpty)
                _MetaItem(
                  icon: Icons.location_on_outlined,
                  label: profile.location.trim(),
                ),
              if (profile.dateJoined != null)
                _MetaItem(
                  icon: Icons.calendar_today_outlined,
                  label: 'Bergabung ${_formatMonthYear(profile.dateJoined!)}',
                ),
              _MetaItem(
                icon: Icons.shopping_bag_outlined,
                label: '${profile.listingsCount} listing aktif',
              ),
              if (profile.isOwner && onWishlistTap != null)
                InkWell(
                  onTap: onWishlistTap,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.favorite_border_rounded,
                          size: 15,
                          color: c.accent,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Wishlist saya',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.initial, this.avatarUrl});

  final String initial;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final hasAvatar = avatarUrl != null && avatarUrl!.isNotEmpty;

    return Container(
      width: 72,
      height: 72,
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.mustard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border, width: 1.5),
      ),
      child: hasAvatar
          ? Image.network(
              avatarUrl!,
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Text(
                initial,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            )
          : Text(
              initial,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: c.textSecondary),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(fontSize: 12.5, color: c.textSecondary),
        ),
      ],
    );
  }
}

class _ProfileListingCard extends StatelessWidget {
  const _ProfileListingCard({
    required this.item,
    required this.placeholderColor,
    required this.onTap,
  });

  final MarketplaceItem item;
  final Color placeholderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return NeoCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: placeholderColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                border: Border(
                  bottom: BorderSide(color: c.border, width: 1.5),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                  ? Image.network(
                      item.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Center(
                        child: Icon(
                          Icons.image_outlined,
                          size: 32,
                          color: AppColors.ink.withValues(alpha: 0.25),
                        ),
                      ),
                    )
                  : Center(
                      child: Icon(
                        Icons.image_outlined,
                        size: 32,
                        color: AppColors.ink.withValues(alpha: 0.25),
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.conditionDisplay,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatRupiah(item.price),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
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

class _ProfileListingDetailSheet extends StatefulWidget {
  const _ProfileListingDetailSheet({
    required this.item,
    required this.initialWishlisted,
    required this.onToggleWishlist,
  });

  final MarketplaceItem item;
  final bool initialWishlisted;
  final Future<bool> Function() onToggleWishlist;

  @override
  State<_ProfileListingDetailSheet> createState() =>
      _ProfileListingDetailSheetState();
}

class _ProfileListingDetailSheetState
    extends State<_ProfileListingDetailSheet> {
  late bool _wishlisted = widget.initialWishlisted;
  bool _toggling = false;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final item = widget.item;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.imageUrl != null && item.imageUrl!.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 16 / 10,
                  child: Image.network(
                    item.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: c.surfaceAlt,
                      child: Icon(
                        Icons.image_outlined,
                        size: 42,
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatRupiah(item.price),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: c.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _wishlisted
                      ? 'Hapus dari wishlist'
                      : 'Simpan ke wishlist',
                  onPressed: _toggling
                      ? null
                      : () async {
                          setState(() => _toggling = true);
                          final updated = await widget.onToggleWishlist();
                          if (mounted) {
                            setState(() {
                              _wishlisted = updated;
                              _toggling = false;
                            });
                          }
                        },
                  icon: Icon(
                    _wishlisted
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: _wishlisted ? c.accent : c.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                NeoPill(label: item.conditionDisplay),
                if (item.categoryName.isNotEmpty)
                  NeoPill(
                    label: item.categoryName,
                    backgroundColor: c.surfaceAlt,
                    foregroundColor: c.textPrimary,
                  ),
              ],
            ),
            if (item.description.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                item.description.trim(),
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: c.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Penjual: @${item.sellerUsername}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: c.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatMonthYear(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final local = date.toLocal();
  final monthName = months[local.month - 1];
  return '$monthName ${local.year}';
}

String _formatRupiah(String rawPrice) {
  final cleaned = rawPrice.trim();
  final numeric = double.tryParse(cleaned);
  if (numeric == null) return 'Rp$cleaned';
  final intVal = numeric.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < intVal.length; i++) {
    final posFromRight = intVal.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(intVal[i]);
  }
  return 'Rp$buffer';
}
