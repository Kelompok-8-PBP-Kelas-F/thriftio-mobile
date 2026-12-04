import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:thriftio_mobile/features/forum/models/forum_post.dart';

class ForumService {
  ForumService({
    http.Client? client,
    String? baseUrl,
    this.authToken,
  }) : _client = client ?? http.Client(),
       baseUrl = baseUrl ?? _envBaseUrl;

  static const String defaultBaseUrl =
      'https://luthfi-ahmad51-thriftio.pws.cs.ui.ac.id';

  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: defaultBaseUrl,
  );

  final http.Client _client;
  final String baseUrl;
  final String? authToken;

  Map<String, String> _headers({bool jsonBody = false}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
    };
    final token = authToken?.trim();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Token $token';
    }
    return headers;
  }

  Future<List<ForumPost>> fetchPosts({String? query, String? sort}) async {
    final queryParams = <String, String>{};
    if (query != null && query.trim().isNotEmpty) {
      queryParams['q'] = query.trim();
    }
    if (sort != null && sort.trim().isNotEmpty) {
      queryParams['sort'] = sort.trim();
    }

    final uri = Uri.parse('$baseUrl/api/v1/forum/posts/').replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final response = await _client.get(uri, headers: _headers());

    if (response.statusCode != 200) {
      throw ForumServiceException(
        _extractErrorMessage(
          response,
          'Gagal memuat forum (HTTP ${response.statusCode}).',
        ),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const ForumServiceException('Format data forum tidak valid.');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ForumPost.fromJson)
        .toList(growable: false);
  }

  Future<ForumPost> fetchPostDetail(String id) async {
    final uri = Uri.parse('$baseUrl/api/v1/forum/posts/$id/');
    final response = await _client.get(uri, headers: _headers());

    if (response.statusCode != 200) {
      throw ForumServiceException(
        _extractErrorMessage(
          response,
          'Gagal memuat detail thread (HTTP ${response.statusCode}).',
        ),
      );
    }

    return _decodePost(response);
  }

  Future<ForumPost> createPost(ForumPostInput input) async {
    final uri = Uri.parse('$baseUrl/api/v1/forum/posts/');
    final response = await _client.post(
      uri,
      headers: _headers(jsonBody: true),
      body: jsonEncode(input.toJson()),
    );

    if (response.statusCode != 201) {
      throw ForumServiceException(
        _extractErrorMessage(
          response,
          'Gagal membuat thread forum (HTTP ${response.statusCode}).',
        ),
      );
    }

    return _decodePost(response);
  }

  Future<ForumPost> updatePost(String id, ForumPostInput input) async {
    final uri = Uri.parse('$baseUrl/api/v1/forum/posts/$id/');
    final response = await _client.patch(
      uri,
      headers: _headers(jsonBody: true),
      body: jsonEncode(input.toJson()),
    );

    if (response.statusCode != 200) {
      throw ForumServiceException(
        _extractErrorMessage(
          response,
          'Gagal memperbarui thread forum (HTTP ${response.statusCode}).',
        ),
      );
    }

    return _decodePost(response);
  }

  Future<void> deletePost(String id) async {
    final uri = Uri.parse('$baseUrl/api/v1/forum/posts/$id/');
    final response = await _client.delete(uri, headers: _headers());

    if (response.statusCode != 204 && response.statusCode != 200) {
      throw ForumServiceException(
        _extractErrorMessage(
          response,
          'Gagal menghapus thread forum (HTTP ${response.statusCode}).',
        ),
      );
    }
  }

  ForumPost _decodePost(http.Response response) {
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const ForumServiceException('Format data thread tidak valid.');
    }
    return ForumPost.fromJson(decoded);
  }

  String _extractErrorMessage(http.Response response, String fallback) {
    if (response.statusCode == 401) {
      return 'Silakan login terlebih dahulu untuk mengelola thread forum.';
    }
    if (response.statusCode == 404) {
      return 'Thread forum tidak ditemukan.';
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final direct = decoded['error'] ?? decoded['detail'];
        if (direct is String && direct.trim().isNotEmpty) {
          return direct.trim();
        }
        final errors = decoded['errors'];
        if (errors is Map<String, dynamic>) {
          for (final entry in errors.entries) {
            final value = entry.value;
            if (value is List && value.isNotEmpty) {
              return '${entry.key}: ${value.first}';
            }
            if (value is String && value.trim().isNotEmpty) {
              return '${entry.key}: ${value.trim()}';
            }
          }
        }
      }
    } catch (_) {
      // Ignore non-JSON error body and return fallback.
    }

    return fallback;
  }

  void dispose() {
    _client.close();
  }
}

class ForumServiceException implements Exception {
  const ForumServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
