import 'dart:typed_data';

class MarketplaceItem {
  const MarketplaceItem({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.condition,
    required this.conditionDisplay,
    required this.categoryId,
    required this.categoryName,
    required this.sellerUsername,
    required this.imageUrl,
    required this.isAvailable,
    required this.createdAt,
    required this.wishlisted,
  });

  final String id;
  final String title;
  final String description;
  final String price;
  final String condition;
  final String conditionDisplay;
  final String? categoryId;
  final String categoryName;
  final String sellerUsername;
  final String? imageUrl;
  final bool isAvailable;
  final DateTime? createdAt;
  final bool wishlisted;

  factory MarketplaceItem.fromJson(Map<String, dynamic> json, {Uri? baseUri}) {
    final id = _requiredString(json, 'id');
    final title = _requiredString(json, 'title');
    final rawPrice = json['price'];
    if (rawPrice is! String && rawPrice is! num) {
      throw const FormatException('Marketplace item has an invalid price.');
    }

    final condition = _string(json['condition']);
    final rawCreatedAt = json['created_at'];
    final createdAt = rawCreatedAt is String && rawCreatedAt.isNotEmpty
        ? DateTime.tryParse(rawCreatedAt)
        : null;

    return MarketplaceItem(
      id: id,
      title: title,
      description: _string(json['description']),
      price: rawPrice.toString(),
      condition: condition,
      conditionDisplay: _string(json['condition_display']).isEmpty
          ? condition
          : _string(json['condition_display']),
      categoryId: _nestedCategoryId(json['category']),
      categoryName: _string(json['category_name']).isNotEmpty
          ? _string(json['category_name'])
          : _nestedCategoryName(json['category']),
      sellerUsername: _string(json['seller_username']),
      imageUrl: _resolveImageUrl(
        json['image_url'] ?? json['image'],
        baseUri: baseUri,
      ),
      isAvailable: json['is_available'] == true,
      createdAt: createdAt,
      wishlisted: json['wishlisted'] == true,
    );
  }
}

class MarketplaceItemDraft {
  const MarketplaceItemDraft({
    required this.title,
    required this.description,
    required this.price,
    required this.condition,
    required this.categoryId,
    required this.isAvailable,
    this.imageBytes,
    this.imageName,
  });

  final String title;
  final String description;
  final String price;
  final String condition;
  final String categoryId;
  final bool isAvailable;
  final Uint8List? imageBytes;
  final String? imageName;

  Map<String, String> toFields() => {
    'title': title,
    'description': description,
    'price': price,
    'condition': condition,
    'category': categoryId,
    'is_available': '$isAvailable',
  };

  Map<String, Object?> toJson() => {
    'title': title,
    'description': description,
    'price': price,
    'condition': condition,
    'category': int.tryParse(categoryId) ?? categoryId,
    'is_available': isAvailable,
  };
}

class MarketplaceCategory {
  const MarketplaceCategory({required this.id, required this.name});

  final String id;
  final String name;

  factory MarketplaceCategory.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final name = _string(json['name'] ?? json['category_name']);
    if ((rawId is! String && rawId is! num) || name.isEmpty) {
      throw const FormatException('Marketplace category data is invalid.');
    }
    return MarketplaceCategory(id: rawId.toString(), name: name);
  }
}

class MarketplaceItemPage {
  const MarketplaceItemPage({
    required this.items,
    required this.totalCount,
    required this.hasNext,
  });

  final List<MarketplaceItem> items;
  final int totalCount;
  final bool hasNext;

  factory MarketplaceItemPage.fromJson(dynamic json, {Uri? baseUri}) {
    if (json is List) {
      return MarketplaceItemPage(
        items: _parseItems(json, baseUri: baseUri),
        totalCount: json.length,
        hasNext: false,
      );
    }
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Marketplace item list data is invalid.');
    }

    final rawItems = json['results'] ?? json['items'];
    if (rawItems is! List) {
      throw const FormatException('Marketplace item list data is invalid.');
    }

    final items = rawItems;
    final rawCount = json['count'];
    final rawHasNext = json['has_next'];
    return MarketplaceItemPage(
      items: _parseItems(items, baseUri: baseUri),
      totalCount: rawCount is num ? rawCount.toInt() : items.length,
      hasNext: rawHasNext is bool ? rawHasNext : json['next'] != null,
    );
  }
}

List<MarketplaceItem> _parseItems(List<dynamic> items, {Uri? baseUri}) {
  return items
      .map((item) {
        if (item is! Map) {
          throw const FormatException('Marketplace item data is invalid.');
        }
        return MarketplaceItem.fromJson(
          Map<String, dynamic>.from(item),
          baseUri: baseUri,
        );
      })
      .toList(growable: false);
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = _string(json[key]);
  if (value.isEmpty) {
    throw FormatException('Marketplace item is missing $key.');
  }
  return value;
}

String _string(dynamic value) => value?.toString().trim() ?? '';

String? _nullableString(dynamic value) {
  if (value == null) return null;
  final result = _string(value);
  return result.isEmpty ? null : result;
}

String? _nestedCategoryId(dynamic category) {
  if (category is Map) {
    final id = category['id'] ?? category['pk'];
    return id == null ? null : _nullableString(id);
  }
  return _nullableString(category);
}

String _nestedCategoryName(dynamic category) {
  if (category is! Map) return '';
  return _string(category['name'] ?? category['category_name']);
}

String? _resolveImageUrl(dynamic value, {Uri? baseUri}) {
  final rawUrl = _nullableString(value);
  if (rawUrl == null) return null;
  final uri = Uri.tryParse(rawUrl);
  if (uri == null) return null;
  if (uri.hasScheme || baseUri == null) return rawUrl;
  return baseUri.resolveUri(uri).toString();
}
