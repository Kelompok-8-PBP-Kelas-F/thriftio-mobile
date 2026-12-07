class ForumComment {
  const ForumComment({
    required this.id,
    required this.forumId,
    required this.authorUsername,
    required this.content,
    required this.createdAt,
    required this.createdAtFormatted,
    required this.isPostAuthor,
    required this.canDelete,
  });

  final String id;
  final String forumId;
  final String authorUsername;
  final String content;
  final DateTime createdAt;
  final String createdAtFormatted;
  final bool isPostAuthor;
  final bool canDelete;

  factory ForumComment.fromJson(Map<String, dynamic> json) {
    return ForumComment(
      id: json['id']?.toString() ?? '',
      forumId: json['forum_id']?.toString() ?? '',
      authorUsername: json['author_username'] as String? ?? 'anonim',
      content: json['content'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      createdAtFormatted: json['created_at_formatted'] as String? ?? '',
      isPostAuthor: json['is_post_author'] as bool? ?? false,
      canDelete: json['can_delete'] as bool? ?? false,
    );
  }

  String get authorHandle =>
      authorUsername.startsWith('@') ? authorUsername : '@$authorUsername';

  String formatRelativeTime({DateTime? now}) {
    final reference = (now ?? DateTime.now()).toUtc();
    final diff = reference.difference(createdAt.toUtc());

    if (diff.inSeconds < 60) return 'baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    if (createdAtFormatted.isNotEmpty) return createdAtFormatted;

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
    final local = createdAt.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }
}

class ForumCommentsPageData {
  const ForumCommentsPageData({
    required this.comments,
    required this.totalComments,
  });

  final List<ForumComment> comments;
  final int totalComments;
}

class CreatedForumCommentResult {
  const CreatedForumCommentResult({
    required this.comment,
    required this.totalComments,
  });

  final ForumComment comment;
  final int totalComments;
}
