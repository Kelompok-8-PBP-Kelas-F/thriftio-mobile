import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:thriftio_mobile/features/forum/models/forum_post.dart';

class ForumService {
  ForumService({
    http.Client? client,
    this.baseUrl = defaultBaseUrl,
  }) : _client = client ?? http.Client();

  static const String defaultBaseUrl =
      'https://luthfi-ahmad51-thriftio.pws.cs.ui.ac.id';

  final http.Client _client;
  final String baseUrl;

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

    final response = await _client.get(
      uri,
      headers: const {'Accept': 'application/json'},
    );

    if (response.statusCode != 200) {
      throw ForumServiceException(
        'Gagal memuat forum (HTTP ${response.statusCode}).',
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
