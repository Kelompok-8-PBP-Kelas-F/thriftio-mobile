import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/features/marketplace/models/marketplace_item.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';

void main() {
  const itemJson = {
    'id': '5d914a34-6c8c-4c52-86b4-64a8a32e8974',
    'title': 'Vintage Jacket',
    'description': 'Good condition',
    'price': '150000.00',
    'condition': 'preloved',
    'condition_display': 'Preloved',
    'category': '1',
    'category_name': 'Jacket',
    'seller_username': 'seller',
    'image': '/media/marketplace/items/jacket.jpg',
    'image_url': null,
    'is_available': true,
    'created_at': '2026-12-07T13:00:00+07:00',
    'detail_url': 'https://example.test/marketplace/5d914a34/',
    'wishlisted': false,
  };

  test(
    'fetchItems sends public filters and parses deployed pagination envelope',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/marketplace/items/');
        expect(request.url.queryParameters, {
          'q': 'jacket',
          'category': '1',
          'condition': 'preloved',
          'sort': 'price_asc',
          'page': '2',
          'page_size': '10',
        });
        return http.Response(
          jsonEncode({
            'count': 21,
            'num_pages': 3,
            'page': 2,
            'page_size': 10,
            'has_next': true,
            'has_prev': true,
            'items': [itemJson],
          }),
          200,
        );
      });
      final service = MarketplaceService(
        client: client,
        baseUrl: 'https://example.test/',
      );

      final page = await service.fetchItems(
        query: ' jacket ',
        categoryId: '1',
        condition: 'preloved',
        sort: 'price_asc',
        page: 2,
        pageSize: 10,
      );

      expect(page.totalCount, 21);
      expect(page.hasNext, isTrue);
      expect(page.items.single.title, 'Vintage Jacket');
      expect(
        page.items.single.imageUrl,
        'https://example.test/media/marketplace/items/jacket.jpg',
      );
      service.dispose();
    },
  );

  test('fetchCategories parses the deployed category envelope', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/marketplace/categories/');
      return http.Response(
        jsonEncode({
          'count': 1,
          'categories': [
            {'id': 1, 'name': 'Jacket'},
          ],
        }),
        200,
      );
    });
    final service = MarketplaceService(client: client);

    final categories = await service.fetchCategories();

    expect(categories.single.id, '1');
    expect(categories.single.name, 'Jacket');
    service.dispose();
  });

  test('fetchItem retrieves a specific public item', () async {
    final client = MockClient((request) async {
      expect(
        request.url.path,
        '/api/v1/marketplace/items/5d914a34-6c8c-4c52-86b4-64a8a32e8974/',
      );
      return http.Response(jsonEncode(itemJson), 200);
    });
    final service = MarketplaceService(
      client: client,
      baseUrl: 'https://example.test',
    );

    final item = await service.fetchItem(itemJson['id']! as String);

    expect(item.title, 'Vintage Jacket');
    expect(item.categoryName, 'Jacket');
    service.dispose();
  });

  test('fetchItem parses nested category objects', () async {
    final nestedItem = Map<String, dynamic>.from(itemJson)
      ..['category'] = {'id': 2, 'name': 'Outerwear'}
      ..remove('category_name');
    final client = MockClient(
      (_) async => http.Response(jsonEncode(nestedItem), 200),
    );
    final service = MarketplaceService(
      client: client,
      baseUrl: 'https://example.test',
    );

    final item = await service.fetchItem(itemJson['id']! as String);

    expect(item.categoryId, '2');
    expect(item.categoryName, 'Outerwear');
    service.dispose();
  });

  test(
    'wishlist methods use token authentication and item identifiers',
    () async {
      final itemId = itemJson['id']! as String;
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Token session-token');
        if (request.method == 'GET') {
          expect(request.url.path, '/api/v1/marketplace/wishlist/');
          return http.Response(
            jsonEncode({
              'count': 1,
              'items': [
                {
                  'id': 'wishlist-entry-1',
                  'item': itemJson['id'],
                  'item_detail': itemJson,
                  'created_at': '2026-12-07T13:00:00+07:00',
                },
              ],
            }),
            200,
          );
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/marketplace/wishlist/') {
          expect(request.headers['Content-Type'], 'application/json');
          expect(jsonDecode(request.body), {'item': itemId});
          return http.Response('{}', 201);
        }
        if (request.method == 'DELETE') {
          expect(request.url.path, '/api/v1/marketplace/wishlist/$itemId/');
          return http.Response('', 204);
        }
        if (request.method == 'POST') {
          expect(
            request.url.path,
            '/api/v1/marketplace/wishlist/toggle/$itemId/',
          );
          return http.Response('{}', 200);
        }
        return http.Response('Unexpected request', 400);
      });
      final service = MarketplaceService(
        client: client,
        baseUrl: 'https://example.test',
      );

      final wishlist = await service.fetchWishlist(token: 'session-token');
      await service.addToWishlist(itemId, token: 'session-token');
      await service.removeFromWishlist(itemId, token: 'session-token');
      await service.toggleWishlist(itemId, token: 'session-token');

      expect(wishlist.single.id, itemId);
      service.dispose();
    },
  );

  test('seller CRUD sends authenticated item data', () async {
    final itemId = itemJson['id']! as String;
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Token seller-token');
      if (request.method == 'GET') {
        expect(request.url.path, '/api/v1/marketplace/seller/items/');
        return http.Response(
          jsonEncode({
            'count': 1,
            'next': null,
            'results': [itemJson],
          }),
          200,
        );
      }
      if (request.method == 'POST') {
        expect(request.headers['Content-Type'], 'application/json');
        expect(jsonDecode(request.body), {
          'title': 'New Shirt',
          'description': 'Brand new',
          'price': '50000',
          'condition': 'new',
          'category': 1,
          'is_available': true,
        });
        return http.Response(jsonEncode(itemJson), 201);
      }
      if (request.method == 'PATCH') {
        expect(request.url.path, '/api/v1/marketplace/seller/items/$itemId/');
        return http.Response(jsonEncode(itemJson), 200);
      }
      if (request.method == 'DELETE') {
        expect(request.url.path, '/api/v1/marketplace/seller/items/$itemId/');
        return http.Response('', 204);
      }
      return http.Response('Unexpected request', 400);
    });
    final service = MarketplaceService(
      client: client,
      baseUrl: 'https://example.test',
    );
    const draft = MarketplaceItemDraft(
      title: 'New Shirt',
      description: 'Brand new',
      price: '50000',
      condition: 'new',
      categoryId: '1',
      isAvailable: true,
    );

    final items = await service.fetchSellerItems(token: 'seller-token');
    final created = await service.createSellerItem(
      draft,
      token: 'seller-token',
    );
    await service.updateSellerItem(itemId, draft, token: 'seller-token');
    await service.deleteSellerItem(itemId, token: 'seller-token');

    expect(items.items.single.id, itemId);
    expect(created.id, itemId);
    service.dispose();
  });

  test('seller image update uses multipart request', () async {
    final itemId = itemJson['id']! as String;
    final client = MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/v1/marketplace/seller/items/$itemId/');
      expect(request.headers['Authorization'], 'Token seller-token');
      expect(
        request.headers['Content-Type'],
        startsWith('multipart/form-data; boundary='),
      );
      expect(request.body, contains('name="image"; filename="jacket.jpg"'));
      return http.Response(jsonEncode(itemJson), 200);
    });
    final service = MarketplaceService(
      client: client,
      baseUrl: 'https://example.test',
    );
    final draft = MarketplaceItemDraft(
      title: 'Vintage Jacket',
      description: 'Good condition',
      price: '150000',
      condition: 'preloved',
      categoryId: '1',
      isAvailable: true,
      imageBytes: Uint8List.fromList([1, 2, 3]),
      imageName: 'jacket.jpg',
    );

    final item = await service.updateSellerItem(
      itemId,
      draft,
      token: 'seller-token',
    );

    expect(item.id, itemId);
    service.dispose();
  });

  test('fetchItems surfaces API errors', () async {
    final client = MockClient(
      (_) async =>
          http.Response(jsonEncode({'error': 'Marketplace offline'}), 503),
    );
    final service = MarketplaceService(client: client);

    await expectLater(
      service.fetchItems(),
      throwsA(
        isA<MarketplaceApiException>().having(
          (error) => error.message,
          'message',
          'Marketplace offline',
        ),
      ),
    );
    service.dispose();
  });
}
