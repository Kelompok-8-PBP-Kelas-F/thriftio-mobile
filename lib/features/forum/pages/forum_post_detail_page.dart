import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/forum/models/forum_comment.dart';
import 'package:thriftio_mobile/features/forum/models/forum_post.dart';
import 'package:thriftio_mobile/features/forum/services/forum_service.dart';
import 'package:thriftio_mobile/features/forum/widgets/forum_network_image.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class ForumPostDetailPage extends StatefulWidget {
  const ForumPostDetailPage({
    super.key,
    required this.post,
    required this.service,
  });

  final ForumPost post;
  final ForumService service;

  @override
  State<ForumPostDetailPage> createState() => _ForumPostDetailPageState();
}

class _ForumPostDetailPageState extends State<ForumPostDetailPage> {
  final TextEditingController _commentController = TextEditingController();

  late ForumPost _post;
  List<ForumComment> _comments = const [];
  String _sort = 'newest';
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isTogglingLike = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.service.fetchComments(
        _post.id,
        sort: _sort,
      );
      if (!mounted) return;
      setState(() {
        _comments = result.comments;
        _post = _post.copyWith(totalComments: result.totalComments);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is ForumServiceException
            ? e.message
            : 'Tidak dapat memuat komentar.';
        _isLoading = false;
      });
    }
  }

  Future<void> _submitComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      final result = await widget.service.createComment(_post.id, content);
      if (!mounted) return;
      _commentController.clear();
      setState(() {
        _comments = _sort == 'oldest'
            ? [..._comments, result.comment]
            : [result.comment, ..._comments];
        _post = _post.copyWith(totalComments: result.totalComments);
        _isSubmitting = false;
      });
      _showSnackBar('Komentar berhasil ditambahkan.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final message = e is ForumServiceException
          ? e.message
          : 'Gagal mengirim komentar.';
      _showSnackBar(message);
    }
  }

  Future<void> _confirmAndDeleteComment(ForumComment comment) async {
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
          'Hapus Komentar?',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: c.textPrimary,
          ),
        ),
        content: Text(
          'Komentar ini akan dihapus secara permanen.',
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
      final totalComments = await widget.service.deleteComment(comment.id);
      if (!mounted) return;
      setState(() {
        _comments = _comments
            .where((item) => item.id != comment.id)
            .toList(growable: false);
        _post = _post.copyWith(totalComments: totalComments);
      });
      _showSnackBar('Komentar berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      final message = e is ForumServiceException
          ? e.message
          : 'Gagal menghapus komentar.';
      _showSnackBar(message);
    }
  }

  Future<void> _toggleLike() async {
    if (_isTogglingLike) return;
    setState(() => _isTogglingLike = true);
    try {
      final result = await widget.service.toggleLike(_post.id);
      if (!mounted) return;
      setState(() {
        _post = _post.copyWith(
          isLiked: result.liked,
          totalLikes: result.totalLikes,
        );
        _isTogglingLike = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isTogglingLike = false);
      final message = e is ForumServiceException
          ? e.message
          : 'Gagal memperbarui suka.';
      _showSnackBar(message);
    }
  }

  void _changeSort(String nextSort) {
    if (_sort == nextSort) return;
    setState(() => _sort = nextSort);
    _loadComments();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  (Color, Color) _categoryBadgeColors(String code, ThriftioColors c) {
    return switch (code) {
      'QUESTION' => (c.mustard, AppColors.ink),
      'OOTD' => (c.category, AppColors.ink),
      'INSPO' => (c.accent, c.textOnAccent),
      _ => (c.surfaceAlt, c.textPrimary),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final (pillBg, pillFg) = _categoryBadgeColors(_post.categoryCode, c);

    return PopScope<ForumPost>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop(_post);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leadingWidth: 56,
          leading: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Center(
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).pop(_post),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: c.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.border, width: 1.5),
                  ),
                  child: Icon(
                    Icons.chevron_left_rounded,
                    size: 20,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          title: Text(
            'Detail Diskusi',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadComments,
                color: c.hero,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  children: [
                    NeoCard(
                      borderRadius: 12,
                      shadowOffset: 3,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${_post.authorHandle} · ${_post.formatRelativeTime()}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: c.textSecondary,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              NeoPill(
                                label: _post.categoryCode,
                                backgroundColor: pillBg,
                                foregroundColor: pillFg,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _post.title,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                              height: 1.35,
                              letterSpacing: -0.2,
                            ),
                          ),
                          if (_post.content.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              _post.content,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: c.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ],
                          if (_post.imageUrl != null) ...[
                            const SizedBox(height: 12),
                            ForumNetworkImage(
                              imageUrl: _post.imageUrl!,
                              caption: _post.imageCaption,
                              height: 220,
                              hugImageBounds: true,
                            ),
                            if (_post.imageCaption != null &&
                                _post.imageCaption!.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                _post.imageCaption!,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontStyle: FontStyle.italic,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: _isTogglingLike ? null : _toggleLike,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.surfaceAlt,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: c.border,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _post.isLiked
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        size: 14,
                                        color: _post.isLiked
                                            ? c.accent
                                            : c.textPrimary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${_post.totalLikes} Suka',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: _post.isLiked
                                              ? c.accent
                                              : c.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '${_post.totalComments} Balasan',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Balasan Komunitas (${_post.totalComments})',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        _SortPill(
                          label: 'Terbaru',
                          selected: _sort == 'newest',
                          onTap: () => _changeSort('newest'),
                        ),
                        const SizedBox(width: 6),
                        _SortPill(
                          label: 'Terlama',
                          selected: _sort == 'oldest',
                          onTap: () => _changeSort('oldest'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ..._buildCommentsSection(context),
                  ],
                ),
              ),
            ),
            _CommentComposerBar(
              controller: _commentController,
              isSubmitting: _isSubmitting,
              onSubmit: _submitComment,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCommentsSection(BuildContext context) {
    final c = context.thriftColors;

    if (_isLoading) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Center(child: CircularProgressIndicator(color: c.hero)),
        ),
      ];
    }

    if (_errorMessage != null) {
      return [
        NeoCard(
          shadowOffset: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Gagal memuat balasan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _errorMessage!,
                style: TextStyle(fontSize: 12, color: c.textSecondary),
              ),
              const SizedBox(height: 10),
              NeoButton(
                label: 'Coba Lagi',
                icon: Icons.refresh_rounded,
                compact: true,
                onPressed: _loadComments,
              ),
            ],
          ),
        ),
      ];
    }

    if (_comments.isEmpty) {
      return [
        NeoCard(
          shadowOffset: 0,
          child: Text(
            'Belum ada balasan. Jadilah yang pertama berkomentar!',
            style: TextStyle(fontSize: 12.5, color: c.textSecondary),
          ),
        ),
      ];
    }

    return [
      for (int i = 0; i < _comments.length; i++) ...[
        _CommentCard(
          comment: _comments[i],
          onDelete: _comments[i].canDelete
              ? () => _confirmAndDeleteComment(_comments[i])
              : null,
        ),
        if (i < _comments.length - 1) const SizedBox(height: 10),
      ],
    ];
  }
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({
    required this.comment,
    this.onDelete,
  });

  final ForumComment comment;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authorColor = isDark ? c.mustard : c.hero;

    return NeoCard(
      borderRadius: 12,
      shadowOffset: 0,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${comment.authorHandle} · ${comment.formatRelativeTime()}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: authorColor,
                        letterSpacing: 0.2,
                      ),
                    ),
                    if (comment.isPostAuthor)
                      NeoPill(
                        label: 'Penulis',
                        backgroundColor: c.surfaceAlt,
                        foregroundColor: c.textPrimary,
                      ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Hapus Komentar',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: c.accent,
                  ),
                  onPressed: onDelete,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            comment.content,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              color: c.textPrimary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SortPill extends StatelessWidget {
  const _SortPill({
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
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? c.hero : c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.border, width: 1.2),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: selected ? c.textOnHero : c.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _CommentComposerBar extends StatelessWidget {
  const _CommentComposerBar({
    required this.controller,
    required this.isSubmitting,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool isSubmitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border, width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  maxLength: 2000,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSubmit(),
                  style: TextStyle(fontSize: 13, color: c.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Tulis balasanmu...',
                    hintStyle: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    counterText: '',
                    filled: true,
                    fillColor: c.canvas,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(color: c.border, width: 1.5),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(color: c.border, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(color: c.hero, width: 2),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Kirim Komentar',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: isSubmitting ? null : onSubmit,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: c.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.border, width: 1.5),
                    ),
                    child: isSubmitting
                        ? Padding(
                            padding: const EdgeInsets.all(11),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: c.textOnAccent,
                            ),
                          )
                        : Icon(
                            Icons.send_rounded,
                            size: 18,
                            color: c.textOnAccent,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
