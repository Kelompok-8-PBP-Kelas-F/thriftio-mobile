import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:thriftio_mobile/app/api_config.dart';
import 'package:thriftio_mobile/features/forum/models/forum_comment.dart';
import 'package:thriftio_mobile/features/forum/models/forum_post.dart';

class ForumService {
  ForumService({
    http.Client? client,
    String? baseUrl,
    this.authToken,
    this.authTokenProvider,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _baseUrlOverride = baseUrl;

  final http.Client _client;
  final bool _ownsClient;
  final String? _baseUrlOverride;
  final String? authToken;
  final String? Function()? authTokenProvider;

  String get baseUrl {
    final raw = _baseUrlOverride ?? ApiConfig.baseUrl;
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }

  Map<String, String> _headers({bool jsonBody = false}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
    };
    final token = (authTokenProvider?.call() ?? authToken)?.trim();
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

  Future<ForumLikeResult> toggleLike(String postId) async {
    final uri = Uri.parse('$baseUrl/api/v1/forum/posts/$postId/like/');
    final response = await _client.post(uri, headers: _headers());

    if (response.statusCode != 200) {
      throw ForumServiceException(
        _extractErrorMessage(
          response,
          'Gagal memperbarui suka (HTTP ${response.statusCode}).',
        ),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const ForumServiceException('Format respons like tidak valid.');
    }

    return ForumLikeResult(
      liked: decoded['liked'] == true,
      totalLikes: (decoded['total_likes'] as num?)?.toInt() ?? 0,
    );
  }

  Future<ForumCommentsPageData> fetchComments(
    String postId, {
    String sort = 'newest',
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/forum/posts/$postId/comments/')
        .replace(queryParameters: {'sort': sort});
    final response = await _client.get(uri, headers: _headers());

    if (response.statusCode != 200) {
      throw ForumServiceException(
        _extractErrorMessage(
          response,
          'Gagal memuat komentar (HTTP ${response.statusCode}).',
        ),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const ForumServiceException('Format data komentar tidak valid.');
    }

    final rawList = decoded['comments'];
    final comments = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map(ForumComment.fromJson)
            .toList(growable: false)
        : const <ForumComment>[];
    final total = (decoded['total_comments'] as num?)?.toInt() ?? comments.length;

    return ForumCommentsPageData(comments: comments, totalComments: total);
  }

  Future<CreatedForumCommentResult> createComment(
    String postId,
    String content,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/forum/posts/$postId/comments/');
    final response = await _client.post(
      uri,
      headers: _headers(jsonBody: true),
      body: jsonEncode({'content': content.trim()}),
    );

    if (response.statusCode != 201) {
      throw ForumServiceException(
        _extractErrorMessage(
          response,
          'Gagal mengirim komentar (HTTP ${response.statusCode}).',
        ),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic> ||
        decoded['comment'] is! Map<String, dynamic>) {
      throw const ForumServiceException('Format respons komentar tidak valid.');
    }

    final comment = ForumComment.fromJson(
      decoded['comment'] as Map<String, dynamic>,
    );
    final total = (decoded['total_comments'] as num?)?.toInt() ?? 0;

    return CreatedForumCommentResult(comment: comment, totalComments: total);
  }

  Future<int> deleteComment(String commentId) async {
    final uri = Uri.parse('$baseUrl/api/v1/forum/comments/$commentId/');
    final response = await _client.delete(uri, headers: _headers());

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw ForumServiceException(
        _extractErrorMessage(
          response,
          'Gagal menghapus komentar (HTTP ${response.statusCode}).',
        ),
      );
    }

    if (response.bodyBytes.isEmpty) return 0;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic> && decoded['total_comments'] is num) {
        return (decoded['total_comments'] as num).toInt();
      }
    } catch (_) {
      // Ignore non-JSON body on 200/204.
    }
    return 0;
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
      return 'Silakan login terlebih dahulu untuk melakukan aksi ini.';
    }
    if (response.statusCode == 404) {
      return 'Data forum tidak ditemukan.';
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
    if (_ownsClient) {
      _client.close();
    }
  }
}

class ForumLikeResult {
  const ForumLikeResult({
    required this.liked,
    required this.totalLikes,
  });

  final bool liked;
  final int totalLikes;
}

class ForumServiceException implements Exception {
  const ForumServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
