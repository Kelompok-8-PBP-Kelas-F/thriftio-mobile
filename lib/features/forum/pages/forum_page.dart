import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/forum/models/forum_post.dart';
import 'package:thriftio_mobile/features/forum/pages/forum_post_detail_page.dart';
import 'package:thriftio_mobile/features/forum/pages/forum_post_form_page.dart';
import 'package:thriftio_mobile/features/forum/services/forum_service.dart';
import 'package:thriftio_mobile/features/forum/widgets/forum_post_card.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class ForumPage extends StatefulWidget {
  const ForumPage({super.key, this.service});

  final ForumService? service;

  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  late final ForumService _service;
  late final bool _ownsService;

  ForumCategoryFilter _selectedCategory = ForumCategoryFilter.all;
  List<ForumPost> _posts = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service =
        widget.service ??
        ForumService(
          authTokenProvider: () => mounted
              ? context
                    .getInheritedWidgetOfExactType<AuthScope>()
                    ?.notifier
                    ?.token
              : null,
        );
    _loadPosts();
  }

  @override
  void dispose() {
    if (_ownsService) {
      _service.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPosts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final posts = await _service.fetchPosts();
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is ForumServiceException
            ? e.message
            : 'Tidak dapat terhubung ke server forum.';
        _isLoading = false;
      });
    }
  }

  List<ForumPost> get _filteredPosts {
    final code = _selectedCategory.categoryCode;
    if (code == null) return _posts;
    return _posts
        .where((post) => post.categoryCode == code)
        .toList(growable: false);
  }

  Future<void> _openDetail(ForumPost post) async {
    final updated = await Navigator.of(context).push<ForumPost>(
      MaterialPageRoute(
        builder: (_) => ForumPostDetailPage(
          post: post,
          service: _service,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _posts = [
        for (final item in _posts) item.id == updated.id ? updated : item,
      ];
    });
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context).push<ForumPost>(
      MaterialPageRoute(
        builder: (_) => ForumPostFormPage(service: _service),
      ),
    );
    if (created == null || !mounted) return;
    setState(() {
      _posts = [created, ..._posts];
    });
    _showSnackBar('Thread berhasil dibuat.');
  }

  Future<void> _openEditForm(ForumPost post) async {
    final updated = await Navigator.of(context).push<ForumPost>(
      MaterialPageRoute(
        builder: (_) => ForumPostFormPage(
          service: _service,
          initialPost: post,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _posts = [
        for (final item in _posts) item.id == updated.id ? updated : item,
      ];
    });
    _showSnackBar('Thread berhasil diperbarui.');
  }

  Future<void> _confirmAndDelete(ForumPost post) async {
    final c = context.thriftColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: c.border, width: 1.5),
        ),
        title: Text(
          'Hapus Thread?',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: c.textPrimary,
          ),
        ),
        content: Text(
          'Thread "${post.title}" akan dihapus secara permanen.',
          style: TextStyle(color: c.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Batal', style: TextStyle(color: c.textSecondary)),
          ),
          NeoButton(
            label: 'Hapus',
            compact: true,
            variant: NeoButtonVariant.primary,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _service.deletePost(post.id);
      if (!mounted) return;
      setState(() {
        _posts = _posts
            .where((item) => item.id != post.id)
            .toList(growable: false);
      });
      _showSnackBar('Thread berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      final message = e is ForumServiceException
          ? e.message
          : 'Gagal menghapus thread forum.';
      _showSnackBar(message);
    }
  }

  Future<void> _toggleLike(ForumPost post) async {
    try {
      final result = await _service.toggleLike(post.id);
      if (!mounted) return;
      setState(() {
        _posts = [
          for (final item in _posts)
            item.id == post.id
                ? item.copyWith(
                    isLiked: result.liked,
                    totalLikes: result.totalLikes,
                  )
                : item,
        ];
      });
    } catch (e) {
      if (!mounted) return;
      final message = e is ForumServiceException
          ? e.message
          : 'Gagal memperbarui suka.';
      _showSnackBar(message);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  bool _canCreatePost(AuthController? auth) {
    if (auth == null) return true;
    return auth.isAuthenticated;
  }

  bool _canManagePost(ForumPost post, AuthController? auth) {
    if (auth == null) return true;
    final user = auth.user;
    if (user == null) return false;
    return user.isSuperuser || user.username == post.authorUsername;
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    final canCreate = _canCreatePost(auth);

    return Stack(
      children: [
        Column(
          children: [
            _CategoryChipsBar(
              selected: _selectedCategory,
              onSelected: (filter) =>
                  setState(() => _selectedCategory = filter),
            ),
            const SizedBox(height: 12),
            Expanded(child: _buildBody(context, auth)),
          ],
        ),
        if (canCreate)
          Positioned(
            right: 16,
            bottom: 16,
            child: NeoButton(
              label: 'Buat Thread',
              icon: Icons.add_rounded,
              variant: NeoButtonVariant.primary,
              compact: true,
              onPressed: _openCreateForm,
            ),
          ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, AuthController? auth) {
    final c = context.thriftColors;

    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: c.hero),
      );
    }

    if (_errorMessage != null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gagal memuat diskusi forum',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _errorMessage!,
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
                const SizedBox(height: 12),
                NeoButton(
                  label: 'Coba Lagi',
                  icon: Icons.refresh_rounded,
                  compact: true,
                  onPressed: _loadPosts,
                ),
              ],
            ),
          ),
        ],
      );
    }

    final posts = _filteredPosts;
    if (posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadPosts,
        color: c.hero,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            NeoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Belum ada diskusi',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectedCategory == ForumCategoryFilter.all
                        ? 'Thread forum dari komunitas akan muncul di sini.'
                        : 'Belum ada thread pada kategori ${_selectedCategory.label}.',
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPosts,
      color: c.hero,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 84),
        itemCount: posts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final post = posts[index];
          final canManage = _canManagePost(post, auth);
          return ForumPostCard(
            post: post,
            onTap: () => _openDetail(post),
            onLike: () => _toggleLike(post),
            onEdit: canManage ? () => _openEditForm(post) : null,
            onDelete: canManage ? () => _confirmAndDelete(post) : null,
          );
        },
      ),
    );
  }
}

class _CategoryChipsBar extends StatelessWidget {
  const _CategoryChipsBar({
    required this.selected,
    required this.onSelected,
  });

  final ForumCategoryFilter selected;
  final ValueChanged<ForumCategoryFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: ForumCategoryFilter.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = ForumCategoryFilter.values[index];
          final isSelected = filter == selected;

          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onSelected(filter),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                constraints: const BoxConstraints(minWidth: 88),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? c.hero : c.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: c.border, width: 1.5),
                  boxShadow: isSelected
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
                  filter.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? c.textOnHero : c.textPrimary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
