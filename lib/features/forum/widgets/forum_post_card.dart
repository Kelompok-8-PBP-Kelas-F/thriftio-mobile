import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/forum/models/forum_post.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class ForumPostCard extends StatelessWidget {
  const ForumPostCard({
    super.key,
    required this.post,
    this.onTap,
  });

  final ForumPost post;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final (pillBg, pillFg) = _categoryBadgeColors(post.categoryCode, c);

    return NeoCard(
      borderRadius: 12,
      shadowOffset: 2,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${post.authorHandle} · ${post.formatRelativeTime()}',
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
                label: post.categoryCode,
                backgroundColor: pillBg,
                foregroundColor: pillFg,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            post.title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
              height: 1.35,
            ),
          ),
          if (post.content.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              post.content,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
                color: c.textSecondary,
                height: 1.45,
              ),
            ),
          ],
          if (post.imageUrl != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 180),
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.border, width: 1.2),
                ),
                child: Image.network(
                  post.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              _StatItem(
                icon: post.isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                iconColor: post.isLiked ? c.accent : c.textPrimary,
                textColor: post.isLiked ? c.accent : c.textSecondary,
                label: '${post.totalLikes} suka',
              ),
              const SizedBox(width: 16),
              _StatItem(
                icon: Icons.chat_bubble_outline_rounded,
                iconColor: c.textPrimary,
                textColor: c.textSecondary,
                label: '${post.totalComments} balasan',
              ),
            ],
          ),
        ],
      ),
    );
  }

  (Color, Color) _categoryBadgeColors(String code, ThriftioColors c) {
    return switch (code) {
      'QUESTION' => (c.mustard, AppColors.ink),
      'OOTD' => (c.category, AppColors.ink),
      'INSPO' => (c.accent, c.textOnAccent),
      _ => (c.surfaceAlt, c.textPrimary),
    };
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    required this.iconColor,
    required this.textColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final Color textColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: textColor,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
