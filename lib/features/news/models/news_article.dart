/// Model data artikel berita fashion dari endpoint `/api/v1/news/`.
class NewsArticle {
  const NewsArticle({
    required this.title,
    required this.description,
    required this.content,
    required this.url,
    required this.imageUrl,
    required this.sourceName,
    required this.author,
    this.publishedAt,
  });

  final String title;
  final String description;
  final String content;
  final String url;
  final String imageUrl;
  final String sourceName;
  final String author;
  final DateTime? publishedAt;

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    final rawSource = json['source_name'] ??
        (json['source'] is Map ? (json['source'] as Map)['name'] : json['source']);
    final rawPublishedAt = (json['published_at'] ?? json['publishedAt'] ?? '').toString().trim();

    return NewsArticle(
      title: (json['title'] ?? '').toString().trim(),
      description: (json['description'] ?? '').toString().trim(),
      content: (json['content'] ?? '').toString().trim(),
      url: (json['url'] ?? '').toString().trim(),
      imageUrl: (json['image_url'] ?? json['urlToImage'] ?? '').toString().trim(),
      sourceName: (rawSource ?? '').toString().trim(),
      author: (json['author'] ?? '').toString().trim(),
      publishedAt: rawPublishedAt.isNotEmpty ? DateTime.tryParse(rawPublishedAt) : null,
    );
  }
}
