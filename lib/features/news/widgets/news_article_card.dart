import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/news/models/news_article.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

/// Kartu artikel berita fashion bergaya Refined Neo-Brutalist.
class NewsArticleCard extends StatelessWidget {
  const NewsArticleCard({
    super.key,
    required this.article,
    required this.onReadMore,
    this.isHeadline = false,
  });

  final NewsArticle article;
  final VoidCallback onReadMore;
  final bool isHeadline;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return NeoCard(
      padding: EdgeInsets.zero,
      borderRadius: 14,
      shadowOffset: 3.5,
      onTap: article.url.isNotEmpty ? onReadMore : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12.5)),
            child: AspectRatio(
              aspectRatio: isHeadline ? 16 / 9 : 16 / 10,
              child: _ArticleThumbnail(imageUrl: article.imageUrl),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.border, width: 1.5)),
            ),
            padding: EdgeInsets.all(isHeadline ? 16 : 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (article.sourceName.isNotEmpty || article.publishedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (article.sourceName.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: c.mustard,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: c.border, width: 1.2),
                            ),
                            child: Text(
                              article.sourceName.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        if (article.publishedAt != null)
                          Text(
                            _formatDate(article.publishedAt!),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: c.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                Text(
                  article.title.isNotEmpty ? article.title : 'Artikel Fashion',
                  style: TextStyle(
                    fontSize: isHeadline ? 19 : 16.5,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    color: c.textPrimary,
                  ),
                ),
                if (article.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    article.description,
                    maxLines: isHeadline ? 4 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: c.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _ReadArticleLink(
                  enabled: article.url.isNotEmpty,
                  onTap: onReadMore,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Panel daftar "Top Stories" untuk 3 artikel teratas setelah headline.
class TopStoriesCard extends StatelessWidget {
  const TopStoriesCard({
    super.key,
    required this.articles,
    required this.onReadArticle,
  });

  final List<NewsArticle> articles;
  final ValueChanged<NewsArticle> onReadArticle;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return NeoCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 14,
      shadowOffset: 3.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top Stories',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < articles.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, thickness: 1.5, color: c.border),
              ),
            _TopStoryItem(
              article: articles[i],
              onTap: () => onReadArticle(articles[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _TopStoryItem extends StatelessWidget {
  const _TopStoryItem({required this.article, required this.onTap});

  final NewsArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (article.sourceName.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              article.sourceName.toUpperCase(),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: c.textSecondary,
              ),
            ),
          ),
        Text(
          article.title.isNotEmpty ? article.title : 'Artikel Fashion',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            height: 1.3,
            color: c.textPrimary,
          ),
        ),
        if (article.description.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            article.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: c.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 8),
        _ReadArticleLink(
          enabled: article.url.isNotEmpty,
          onTap: onTap,
        ),
      ],
    );
  }
}

class _ReadArticleLink extends StatelessWidget {
  const _ReadArticleLink({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Baca artikel',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: enabled ? c.accent : c.textSecondary,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_forward_rounded,
              size: 15,
              color: enabled ? c.accent : c.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ArticleThumbnail extends StatelessWidget {
  const _ArticleThumbnail({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return const _NewsPlaceholderBanner();
    }

    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (context, error, stackTrace) =>
          const _NewsPlaceholderBanner(),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const _NewsPlaceholderBanner(isLoading: true);
      },
    );
  }
}

class _NewsPlaceholderBanner extends StatelessWidget {
  const _NewsPlaceholderBanner({this.isLoading = false});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Container(
      color: c.hero,
      alignment: Alignment.center,
      child: isLoading
          ? SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: c.textOnHeroAccent,
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.newspaper_rounded,
                  size: 32,
                  color: c.textOnHeroAccent,
                ),
                const SizedBox(height: 6),
                Text(
                  'Thrift.io News',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.textOnHero,
                  ),
                ),
              ],
            ),
    );
  }
}

String _formatDate(DateTime date) {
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
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}
