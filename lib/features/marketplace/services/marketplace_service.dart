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
  Uri get _wishlistEndpoint => Uri.parse(
    _baseUrlOverride == null
        ? ApiConfig.marketplaceWishlistEndpoint
        : '$_baseUrl/api/v1/marketplace/wishlist/',
  );
  Uri get _sellerItemsEndpoint => Uri.parse(
    _baseUrlOverride == null
        ? ApiConfig.marketplaceSellerItemsEndpoint
        : '$_baseUrl/api/v1/marketplace/seller/items/',
  );

  Future<MarketplaceItemPage> fetchItems({
    String? query,
    String? categoryId,
    String? condition,
    String sort = 'newest',
    int page = 1,
    int pageSize = 20,
    String? authToken,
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
    final json = await _getJson(uri, authToken: authToken);
    try {
      return MarketplaceItemPage.fromJson(json, baseUri: _baseUri);
    } on FormatException {
      throw const MarketplaceApiException(_defaultError);
    }
  }

  Future<MarketplaceItem> fetchItem(String id, {String? authToken}) async {
    final uri = _itemsEndpoint.resolve('$id/');
    final json = await _getJson(uri, authToken: authToken);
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
        ? json['results'] ?? json['categories']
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

  Future<MarketplaceItemPage> fetchSellerItems({
    required String token,
    int page = 1,
    int pageSize = 20,
  }) async {
    final uri = _sellerItemsEndpoint.replace(
      queryParameters: {'page': '$page', 'page_size': '$pageSize'},
    );
    final json = await _getJson(uri, authToken: token);
    try {
      return MarketplaceItemPage.fromJson(json, baseUri: _baseUri);
    } on FormatException {
      throw const MarketplaceApiException(_defaultError);
    }
  }

  Future<MarketplaceItem> createSellerItem(
    MarketplaceItemDraft draft, {
    required String token,
  }) {
    return _saveSellerItem('POST', _sellerItemsEndpoint, draft, token: token);
  }

  Future<MarketplaceItem> updateSellerItem(
    String itemId,
    MarketplaceItemDraft draft, {
    required String token,
  }) {
    return _saveSellerItem(
      'PATCH',
      _sellerItemsEndpoint.resolve('$itemId/'),
      draft,
      token: token,
    );
  }

  Future<void> deleteSellerItem(String itemId, {required String token}) {
    return _send(
      'DELETE',
      _sellerItemsEndpoint.resolve('$itemId/'),
      token: token,
    );
  }

  Future<MarketplaceItem> _saveSellerItem(
    String method,
    Uri uri,
    MarketplaceItemDraft draft, {
    required String token,
  }) async {
    final imageBytes = draft.imageBytes;
    late final http.Response response;
    if (imageBytes == null) {
      response = await _request(
        uri,
        method: method,
        token: token,
        jsonBody: draft.toJson(),
      );
    } else {
      final fileName = draft.imageName?.trim();
      if (imageBytes.isEmpty || fileName == null || fileName.isEmpty) {
        throw const MarketplaceApiException('File gambar tidak valid.');
      }

      final request = http.MultipartRequest(method, uri)
        ..headers.addAll(_headers(token: token, jsonBody: false))
        ..fields.addAll(draft.toFields())
        ..files.add(
          http.MultipartFile.fromBytes('image', imageBytes, filename: fileName),
        );
      try {
        final streamed = await _client.send(request).timeout(_timeout);
        response = await http.Response.fromStream(streamed).timeout(_timeout);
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

    _throwForResponse(response);
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map) {
        throw const FormatException('Invalid item response.');
      }
      return MarketplaceItem.fromJson(
        Map<String, dynamic>.from(decoded),
        baseUri: _baseUri,
      );
    } on FormatException {
      throw const MarketplaceApiException('Format respons barang tidak valid.');
    }
  }

  Future<List<MarketplaceItem>> fetchWishlist({required String token}) async {
    final json = await _getJson(_wishlistEndpoint, authToken: token);
    final rawItems = json is List
        ? json
        : json is Map<String, dynamic>
        ? json['results'] ?? json['items'] ?? json['wishlist']
        : null;
    if (rawItems is! List) {
      throw const MarketplaceApiException(_defaultError);
    }

    try {
      return rawItems
          .map((rawEntry) {
            if (rawEntry is! Map) {
              throw const FormatException('Invalid wishlist item.');
            }
            final entry = Map<String, dynamic>.from(rawEntry);
            final nestedItem = entry['item_detail'] ?? entry['item'];
            final item = nestedItem is Map
                ? Map<String, dynamic>.from(nestedItem)
                : entry;
            return MarketplaceItem.fromJson(item, baseUri: _baseUri);
          })
          .toList(growable: false);
    } on FormatException {
      throw const MarketplaceApiException(
        'Format respons wishlist tidak valid.',
      );
    }
  }

  Future<void> addToWishlist(String itemId, {required String token}) async {
    await _send(
      'POST',
      _wishlistEndpoint,
      token: token,
      jsonBody: {'item': itemId},
    );
  }

  Future<void> removeFromWishlist(String itemId, {required String token}) {
    return _send('DELETE', _wishlistEndpoint.resolve('$itemId/'), token: token);
  }

  Future<void> toggleWishlist(String itemId, {required String token}) {
    return _send(
      'POST',
      _wishlistEndpoint.resolve('toggle/$itemId/'),
      token: token,
    );
  }

  Future<dynamic> _getJson(Uri uri, {String? authToken}) async {
    final response = await _request(uri, method: 'GET', token: authToken);
    _throwForResponse(response);
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const MarketplaceApiException(_defaultError);
    }
  }

  Future<void> _send(
    String method,
    Uri uri, {
    required String token,
    Map<String, Object?>? jsonBody,
  }) async {
    final response = await _request(
      uri,
      method: method,
      token: token,
      jsonBody: jsonBody,
    );
    _throwForResponse(response);
  }

  Future<http.Response> _request(
    Uri uri, {
    required String method,
    String? token,
    Map<String, Object?>? jsonBody,
  }) async {
    final request = http.Request(method, uri)
      ..headers.addAll(_headers(token: token, jsonBody: jsonBody != null));
    if (jsonBody != null) request.body = jsonEncode(jsonBody);

    try {
      final streamed = await _client.send(request).timeout(_timeout);
      return await http.Response.fromStream(streamed).timeout(_timeout);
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

  Map<String, String> _headers({String? token, required bool jsonBody}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
    };
    final authToken = token?.trim();
    if (authToken != null) {
      if (authToken.isEmpty) {
        throw const MarketplaceApiException(
          'Silakan login untuk mengakses wishlist.',
        );
      }
      headers['Authorization'] = 'Token $authToken';
    }
    return headers;
  }

  void _throwForResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw MarketplaceApiException(
        _extractError(response) ??
            'Gagal memuat marketplace (HTTP ${response.statusCode}).',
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
