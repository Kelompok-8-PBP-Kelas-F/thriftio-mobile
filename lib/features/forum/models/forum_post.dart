class ForumPost {
  const ForumPost({
    required this.id,
    required this.detailUrl,
    required this.authorUsername,
    required this.title,
    required this.content,
    required this.category,
    required this.categoryCode,
    this.imageUrl,
    this.imageCaption,
    required this.imageCount,
    required this.createdAt,
    required this.updatedAt,
    required this.totalLikes,
    required this.totalComments,
    required this.isLiked,
  });

  final String id;
  final String detailUrl;
  final String authorUsername;
  final String title;
  final String content;
  final String category;
  final String categoryCode;
  final String? imageUrl;
  final String? imageCaption;
  final int imageCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int totalLikes;
  final int totalComments;
  final bool isLiked;

  factory ForumPost.fromJson(Map<String, dynamic> json) {
    final rawCategory = (json['category'] as String? ?? 'Discussion').trim();
    final rawCode = (json['category_code'] as String? ?? rawCategory)
        .trim()
        .toUpperCase();

    return ForumPost(
      id: json['id']?.toString() ?? '',
      detailUrl: json['detail_url'] as String? ?? '',
      authorUsername: json['author_username'] as String? ?? 'anonim',
      title: json['title'] as String? ?? '',
      content: json['content'] as String? ?? '',
      category: rawCategory,
      categoryCode: rawCode,
      imageUrl: _nullIfBlank(json['image_url'] as String?),
      imageCaption: _nullIfBlank(json['image_caption'] as String?),
      imageCount: (json['image_count'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
      totalLikes: (json['total_likes'] as num?)?.toInt() ?? 0,
      totalComments: (json['total_comments'] as num?)?.toInt() ?? 0,
      isLiked: json['is_liked'] as bool? ?? false,
    );
  }

  /// Format handle penulis dengan prefix `@` sesuai desain Figma.
  String get authorHandle =>
      authorUsername.startsWith('@') ? authorUsername : '@$authorUsername';

  ForumPost copyWith({
    String? title,
    String? content,
    String? category,
    String? categoryCode,
    String? imageUrl,
    String? imageCaption,
    int? totalLikes,
    int? totalComments,
    bool? isLiked,
  }) {
    return ForumPost(
      id: id,
      detailUrl: detailUrl,
      authorUsername: authorUsername,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      categoryCode: categoryCode ?? this.categoryCode,
      imageUrl: imageUrl ?? this.imageUrl,
      imageCaption: imageCaption ?? this.imageCaption,
      imageCount: imageCount,
      createdAt: createdAt,
      updatedAt: updatedAt,
      totalLikes: totalLikes ?? this.totalLikes,
      totalComments: totalComments ?? this.totalComments,
      isLiked: isLiked ?? this.isLiked,
    );
  }

  /// Format waktu relatif singkat dalam Bahasa Indonesia.
  String formatRelativeTime({DateTime? now}) {
    final reference = (now ?? DateTime.now()).toUtc();
    final diff = reference.difference(createdAt.toUtc());

    if (diff.inSeconds < 60) return 'baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';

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

  static String? _nullIfBlank(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

enum ForumCategoryFilter {
  all('Semua', null),
  question('QUESTION', 'QUESTION'),
  ootd('OOTD', 'OOTD'),
  inspo('INSPO', 'INSPO'),
  discussion('DISCUSSION', 'DISCUSSION');

  const ForumCategoryFilter(this.label, this.categoryCode);

  final String label;
  final String? categoryCode;

  static const List<ForumCategoryFilter> editableCategories = [
    discussion,
    question,
    ootd,
    inspo,
  ];
}

class ForumPostInput {
  const ForumPostInput({
    required this.title,
    required this.content,
    required this.category,
    this.imageUrl,
    this.imageCaption,
  });

  final String title;
  final String content;
  final String category;
  final String? imageUrl;
  final String? imageCaption;

  Map<String, dynamic> toJson() {
    final trimmedImageUrl = imageUrl?.trim();
    final trimmedCaption = imageCaption?.trim();
    return {
      'title': title.trim(),
      'content': content.trim(),
      'category': category.trim().toUpperCase(),
      'image_url':
          (trimmedImageUrl == null || trimmedImageUrl.isEmpty) ? null : trimmedImageUrl,
      'image_caption':
          (trimmedCaption == null || trimmedCaption.isEmpty) ? '' : trimmedCaption,
    };
  }
}
