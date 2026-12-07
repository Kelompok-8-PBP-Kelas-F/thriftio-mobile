import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:thriftio_mobile/app/api_config.dart';
import 'package:thriftio_mobile/features/marketplace/models/marketplace_item.dart';

class MarketplaceApiException implements Exception {
  const MarketplaceApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MarketplaceService {
  MarketplaceService({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _ownsClient = client == null,
      _baseUrlOverride = baseUrl,
      _baseUrl = _normalizeBaseUrl(baseUrl ?? ApiConfig.baseUrl);

  final http.Client _client;
  final bool _ownsClient;
  final String? _baseUrlOverride;
  final String _baseUrl;

  static const Duration _timeout = Duration(seconds: 12);
  static const String _defaultError =
      'Marketplace tidak tersedia saat ini. Silakan coba lagi nanti.';

  static String _normalizeBaseUrl(String baseUrl) => baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;

  Uri get _baseUri => Uri.parse('$_baseUrl/');
  Uri get _itemsEndpoint => Uri.parse(
    _baseUrlOverride == null
        ? ApiConfig.marketplaceItemsEndpoint
        : '$_baseUrl/api/v1/marketplace/items/',
  );
  Uri get _categoriesEndpoint => Uri.parse(
    _baseUrlOverride == null
        ? ApiConfig.marketplaceCategoriesEndpoint
        : '$_baseUrl/api/v1/marketplace/categories/',
  );

  Future<MarketplaceItemPage> fetchItems({
    String? query,
    String? categoryId,
    String? condition,
    String sort = 'newest',
    int page = 1,
    int pageSize = 20,
  }) async {
    final params = <String, String>{
      'sort': sort,
      'page': '$page',
      'page_size': '$pageSize',
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (categoryId != null && categoryId.isNotEmpty) 'category': categoryId,
      if (condition != null && condition.isNotEmpty) 'condition': condition,
    };
    final uri = _itemsEndpoint.replace(queryParameters: params);
    final json = await _getJson(uri);
    try {
      return MarketplaceItemPage.fromJson(json, baseUri: _baseUri);
    } on FormatException {
      throw const MarketplaceApiException(_defaultError);
    }
  }

  Future<MarketplaceItem> fetchItem(String id) async {
    final uri = _itemsEndpoint.resolve('$id/');
    final json = await _getJson(uri);
    if (json is! Map) {
      throw const MarketplaceApiException(_defaultError);
    }
    try {
      return MarketplaceItem.fromJson(
        Map<String, dynamic>.from(json),
        baseUri: _baseUri,
      );
    } on FormatException {
      throw const MarketplaceApiException(_defaultError);
    }
  }

  Future<List<MarketplaceCategory>> fetchCategories() async {
    final json = await _getJson(_categoriesEndpoint);
    final rawCategories = json is List
        ? json
        : json is Map<String, dynamic>
        ? json['results']
        : null;
    if (rawCategories is! List) {
      throw const MarketplaceApiException(_defaultError);
    }

    try {
      return rawCategories
          .map((category) {
            if (category is! Map) {
              throw const FormatException('Invalid marketplace category.');
            }
            return MarketplaceCategory.fromJson(
              Map<String, dynamic>.from(category),
            );
          })
          .toList(growable: false);
    } on FormatException {
      throw const MarketplaceApiException(_defaultError);
    }
  }

  Future<dynamic> _getJson(Uri uri) async {
    try {
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw MarketplaceApiException(
          _extractError(response) ??
              'Gagal memuat marketplace (HTTP ${response.statusCode}).',
        );
      }

      try {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        throw const MarketplaceApiException(_defaultError);
      }
    } on MarketplaceApiException {
      rethrow;
    } on TimeoutException {
      throw const MarketplaceApiException(
        'Koneksi ke marketplace habis waktu. Silakan coba lagi.',
      );
    } on SocketException {
      throw const MarketplaceApiException(
        'Tidak dapat terhubung ke marketplace. Periksa koneksi Anda.',
      );
    } on http.ClientException {
      throw const MarketplaceApiException(
        'Tidak dapat terhubung ke marketplace. Periksa koneksi Anda.',
      );
    }
  }

  String? _extractError(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;

      for (final key in ['error', 'detail']) {
        final value = decoded[key];
        if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
      }

      final errors = decoded['errors'];
      if (errors is Map) {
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
    } on FormatException {
      return null;
    }
    return null;
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}
