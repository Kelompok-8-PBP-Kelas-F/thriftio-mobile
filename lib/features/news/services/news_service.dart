import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:thriftio_mobile/app/api_config.dart';
import 'package:thriftio_mobile/features/news/models/news_article.dart';

class NewsApiException implements Exception {
  const NewsApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NewsService {
  NewsService({http.Client? client, this.baseUrl})
      : _client = client ?? http.Client(),
        _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;
  final String? baseUrl;

  static const Duration _timeout = Duration(seconds: 12);
  static const String defaultErrorMessage =
      'Berita fashion tidak tersedia saat ini. Silakan coba lagi nanti.';

  Uri _buildUri(String query) {
    final endpoint = baseUrl != null
        ? '${baseUrl!.endsWith('/') ? baseUrl!.substring(0, baseUrl!.length - 1) : baseUrl!}/api/v1/news/'
        : ApiConfig.newsEndpoint;
    final uri = Uri.parse(endpoint);
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: {'q': trimmed});
  }

  Future<List<NewsArticle>> fetchArticles({String query = ''}) async {
    try {
      final response = await _client
          .get(
            _buildUri(query),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(_timeout);

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const NewsApiException(defaultErrorMessage);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final serverError = decoded['error']?.toString().trim();
        throw NewsApiException(
          serverError != null && serverError.isNotEmpty
              ? serverError
              : defaultErrorMessage,
        );
      }

      final rawArticles = decoded['articles'];
      if (rawArticles is! List) {
        throw const NewsApiException(defaultErrorMessage);
      }

      return rawArticles
          .whereType<Map>()
          .map(
            (item) => NewsArticle.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on NewsApiException {
      rethrow;
    } on TimeoutException {
      throw const NewsApiException(
        'Koneksi ke server berita habis waktu. Silakan coba lagi.',
      );
    } on FormatException {
      throw const NewsApiException(defaultErrorMessage);
    } catch (_) {
      throw const NewsApiException(
        'Tidak dapat terhubung ke server berita. Periksa koneksi Anda.',
      );
    }
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
