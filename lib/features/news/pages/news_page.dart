import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/news/models/news_article.dart';
import 'package:thriftio_mobile/features/news/services/news_service.dart';
import 'package:thriftio_mobile/features/news/widgets/news_article_card.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';
import 'package:url_launcher/url_launcher.dart';

class NewsPage extends StatefulWidget {
  const NewsPage({super.key, this.service});

  final NewsService? service;

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  late final NewsService _service;
  late final bool _ownsService;
  final TextEditingController _searchController = TextEditingController();

  List<NewsArticle> _articles = const [];
  String _activeQuery = '';
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? NewsService();
    _loadArticles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsService) {
      _service.dispose();
    }
    super.dispose();
  }

  Future<void> _loadArticles({String? query}) async {
    final targetQuery = (query ?? _activeQuery).trim();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _activeQuery = targetQuery;
    });

    try {
      final results = await _service.fetchArticles(query: targetQuery);
      if (!mounted) return;
      setState(() {
        _articles = results;
        _isLoading = false;
      });
    } on NewsApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _articles = const [];
        _errorMessage = error.message;
        _isLoading = false;
      });
    }
  }

  void _submitSearch() {
    FocusScope.of(context).unfocus();
    _loadArticles(query: _searchController.text);
  }

  void _clearSearch() {
    FocusScope.of(context).unfocus();
    _searchController.clear();
    _loadArticles(query: '');
  }

  Future<void> _confirmAndOpenArticle(NewsArticle article) async {
    final uri = Uri.tryParse(article.url);
    if (uri == null || !uri.hasScheme) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan artikel tidak valid.')),
      );
      return;
    }

    final shouldOpen = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _ExternalLinkWarningDialog(uri: uri),
    );

    if (shouldOpen != true || !mounted) return;

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka tautan artikel.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return RefreshIndicator(
      color: c.accent,
      onRefresh: () => _loadArticles(query: _activeQuery),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Text(
            'ARTIKEL PILIHAN TENTANG FASHION, THRIFTING, DAN GAYA HIDUP BERKELANJUTAN.',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              height: 1.4,
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          _NewsSearchBar(
            controller: _searchController,
            hasActiveQuery: _activeQuery.isNotEmpty,
            onSearch: _submitSearch,
            onClear: _clearSearch,
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const _NewsLoadingState()
          else if (_errorMessage != null)
            _NewsErrorState(
              message: _errorMessage!,
              onRetry: () => _loadArticles(query: _activeQuery),
            )
          else if (_articles.isEmpty)
            _NewsEmptyState(
              query: _activeQuery,
              onClearSearch: _clearSearch,
            )
          else ...[
            Text(
              _activeQuery.isNotEmpty
                  ? 'Menampilkan ${_articles.length} hasil untuk “$_activeQuery”.'
                  : 'Menampilkan ${_articles.length} berita terbaru.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            if (_activeQuery.isNotEmpty)
              for (final article in _articles) ...[
                NewsArticleCard(
                  article: article,
                  onReadMore: () => _confirmAndOpenArticle(article),
                ),
                const SizedBox(height: 14),
              ]
            else ...[
              _SectionHeading(label: '01 / Berita Teratas'),
              const SizedBox(height: 10),
              NewsArticleCard(
                article: _articles.first,
                isHeadline: true,
                onReadMore: () => _confirmAndOpenArticle(_articles.first),
              ),
              if (_articles.length > 1) ...[
                const SizedBox(height: 14),
                TopStoriesCard(
                  articles: _articles.skip(1).take(3).toList(),
                  onReadArticle: _confirmAndOpenArticle,
                ),
              ],
              if (_articles.length > 4) ...[
                const SizedBox(height: 20),
                _SectionHeading(label: '02 / Berita Lainnya'),
                const SizedBox(height: 10),
                for (final article in _articles.skip(4)) ...[
                  NewsArticleCard(
                    article: article,
                    onReadMore: () => _confirmAndOpenArticle(article),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ],
          ],
        ],
      ),
    );
  }
}

class _NewsSearchBar extends StatelessWidget {
  const _NewsSearchBar({
    required this.controller,
    required this.hasActiveQuery,
    required this.onSearch,
    required this.onClear,
  });

  final TextEditingController controller;
  final bool hasActiveQuery;
  final VoidCallback onSearch;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: c.shadow,
                      offset: const Offset(2.5, 2.5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => onSearch(),
                  style: TextStyle(fontSize: 13.5, color: c.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Cari judul, topik, atau sumber berita...',
                    hintStyle: TextStyle(fontSize: 13, color: c.textSecondary),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: c.textSecondary,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            NeoButton(
              label: 'Cari',
              icon: Icons.search_rounded,
              compact: true,
              onPressed: onSearch,
            ),
          ],
        ),
        if (hasActiveQuery) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: onClear,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                child: Text(
                  'Hapus pencarian',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: c.accent,
                    decoration: TextDecoration.underline,
                    decorationColor: c.accent,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, thickness: 1.5, color: c.border),
        const SizedBox(height: 10),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: c.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _NewsLoadingState extends StatelessWidget {
  const _NewsLoadingState();

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return NeoCard(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Column(
        children: [
          CircularProgressIndicator(color: c.accent),
          const SizedBox(height: 14),
          Text(
            'Memuat berita fashion...',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _NewsErrorState extends StatelessWidget {
  const _NewsErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return NeoCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline_rounded, color: c.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Gagal Memuat Berita',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          NeoButton(
            label: 'Coba Lagi',
            icon: Icons.refresh_rounded,
            variant: NeoButtonVariant.mustard,
            compact: true,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

class _NewsEmptyState extends StatelessWidget {
  const _NewsEmptyState({required this.query, required this.onClearSearch});

  final String query;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return NeoCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            query.isNotEmpty
                ? 'Tidak ada berita yang cocok dengan “$query”. Coba kata kunci lain.'
                : 'Belum ada artikel fashion yang ditemukan.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: c.textSecondary,
            ),
          ),
          if (query.isNotEmpty) ...[
            const SizedBox(height: 14),
            NeoButton(
              label: 'Hapus pencarian',
              variant: NeoButtonVariant.outline,
              compact: true,
              onPressed: onClearSearch,
            ),
          ],
        ],
      ),
    );
  }
}

class _ExternalLinkWarningDialog extends StatelessWidget {
  const _ExternalLinkWarningDialog({required this.uri});

  final Uri uri;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: NeoCard(
        padding: const EdgeInsets.all(20),
        borderRadius: 16,
        shadowOffset: 5,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Anda akan membuka website lain',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Anda akan diarahkan ke situs lain untuk membaca artikel ini.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: c.textSecondary,
              ),
            ),
            if (uri.host.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: c.border, width: 1.2),
                ),
                child: Text(
                  uri.host,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                NeoButton(
                  label: 'Batal',
                  variant: NeoButtonVariant.outline,
                  compact: true,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                const SizedBox(width: 10),
                NeoButton(
                  label: 'Lanjutkan',
                  variant: NeoButtonVariant.forest,
                  compact: true,
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
