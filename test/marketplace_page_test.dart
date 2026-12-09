import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/app/app.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/auth/services/auth_service.dart';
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
    'image': null,
    'image_url': null,
    'is_available': true,
    'created_at': '2026-12-07T13:00:00+07:00',
    'detail_url': 'https://example.test/marketplace/5d914a34/',
    'wishlisted': false,
  };

  testWidgets('marketplace searches API items and can clear empty results', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/marketplace/categories/') {
        return http.Response(
          jsonEncode([
            {'id': 1, 'name': 'Jacket'},
          ]),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/items/') {
        if (request.url.queryParameters['q'] == 'item-tidak-ada') {
          return http.Response(
            jsonEncode({'count': 0, 'next': null, 'results': []}),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'count': 1,
            'next': null,
            'results': [itemJson],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    await tester.pumpWidget(
      ThriftioApp(
        initialRoute: AppRoutes.home,
        marketplaceService: MarketplaceService(
          client: client,
          baseUrl: 'https://example.test',
        ),
      ),
    );

    await tester.tap(find.widgetWithText(NavigationDestination, 'Pasar'));
    await tester.pumpAndSettle();

    expect(find.text('Temukan item favorit'), findsOneWidget);
    expect(find.text('Vintage Jacket'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('marketplace-search')),
      'item-tidak-ada',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Barangnya belum ketemu'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();

    expect(find.text('Barangnya belum ketemu'), findsNothing);
    expect(find.text('Vintage Jacket'), findsOneWidget);
  });

  testWidgets('marketplace can filter items by category', (tester) async {
    var categoryFilter = '';
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/marketplace/categories/') {
        return http.Response(
          jsonEncode([
            {'id': 1, 'name': 'Jacket'},
            {'id': 2, 'name': 'Outerwear'},
          ]),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/items/') {
        categoryFilter =
            request.url.queryParameters['category'] ?? categoryFilter;
        return http.Response(
          jsonEncode({
            'count': 1,
            'next': null,
            'results': [itemJson],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    await tester.pumpWidget(
      ThriftioApp(
        initialRoute: AppRoutes.home,
        marketplaceService: MarketplaceService(
          client: client,
          baseUrl: 'https://example.test',
        ),
      ),
    );

    await tester.tap(find.widgetWithText(NavigationDestination, 'Pasar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('marketplace-category-1')));
    await tester.pumpAndSettle();

    expect(categoryFilter, '1');
  });

  testWidgets('wishlist requires login before sending wishlist requests', (
    tester,
  ) async {
    var wishlistRequests = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/marketplace/categories/') {
        return http.Response(
          jsonEncode([
            {'id': 1, 'name': 'Jacket'},
          ]),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/items/') {
        return http.Response(
          jsonEncode({
            'count': 1,
            'next': null,
            'results': [itemJson],
          }),
          200,
        );
      }
      if (request.url.path.contains('/wishlist')) wishlistRequests++;
      return http.Response('{}', 200);
    });

    await tester.pumpWidget(
      ThriftioApp(
        initialRoute: AppRoutes.home,
        marketplaceService: MarketplaceService(
          client: client,
          baseUrl: 'https://example.test',
        ),
      ),
    );
    await tester.tap(find.widgetWithText(NavigationDestination, 'Pasar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Wishlist'));
    await tester.pumpAndSettle();

    expect(
      find.text('Login untuk menyimpan item ke wishlist.'),
      findsOneWidget,
    );
    expect(wishlistRequests, 0);
  });

  testWidgets('authenticated user can toggle and remove wishlist items', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authClient = MockClient((request) async {
      expect(request.url.path, '/api/v1/auth/login/');
      return http.Response(
        jsonEncode({
          'token': 'session-token',
          'user': {'id': 4, 'username': 'seller', 'email': 'seller@test.test'},
        }),
        200,
      );
    });
    final authController = AuthController(
      service: AuthService(client: authClient, baseUrl: 'https://example.test'),
    );
    await authController.login(username: 'seller', password: 'password');

    var isWishlisted = false;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/marketplace/categories/') {
        return http.Response(
          jsonEncode([
            {'id': 1, 'name': 'Jacket'},
          ]),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/items/') {
        expect(request.headers['Authorization'], 'Token session-token');
        final item = Map<String, dynamic>.from(itemJson)
          ..['wishlisted'] = isWishlisted;
        return http.Response(
          jsonEncode({
            'count': 1,
            'next': null,
            'results': [item],
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/wishlist/' &&
          request.method == 'GET') {
        expect(request.headers['Authorization'], 'Token session-token');
        final items = isWishlisted
            ? [
                {
                  'item': {...itemJson, 'wishlisted': true},
                },
              ]
            : <Map<String, dynamic>>[];
        return http.Response(jsonEncode({'results': items}), 200);
      }
      if (request.url.path ==
              '/api/v1/marketplace/wishlist/toggle/${itemJson['id']}/' &&
          request.method == 'POST') {
        expect(request.headers['Authorization'], 'Token session-token');
        isWishlisted = !isWishlisted;
        return http.Response('{}', 200);
      }
      if (request.url.path ==
              '/api/v1/marketplace/wishlist/${itemJson['id']}/' &&
          request.method == 'DELETE') {
        expect(request.headers['Authorization'], 'Token session-token');
        isWishlisted = false;
        return http.Response('', 204);
      }
      return http.Response('Unexpected request', 404);
    });

    await tester.pumpWidget(
      ThriftioApp(
        initialRoute: AppRoutes.home,
        authController: authController,
        marketplaceService: MarketplaceService(
          client: client,
          baseUrl: 'https://example.test',
        ),
      ),
    );
    await tester.tap(find.widgetWithText(NavigationDestination, 'Pasar'));
    await tester.pumpAndSettle();

    final saveButton = find.byTooltip('Simpan ke wishlist');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Hapus dari wishlist'), findsOneWidget);
    final wishlistButton = find.byTooltip('Wishlist');
    await tester.ensureVisible(wishlistButton);
    await tester.tap(wishlistButton);
    await tester.pumpAndSettle();

    expect(find.text('Vintage Jacket'), findsWidgets);
    final removeButton = find.byTooltip('Hapus dari wishlist').last;
    await tester.ensureVisible(removeButton);
    await tester.tap(removeButton);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada item tersimpan.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    authController.dispose();
  });

  testWidgets('seller can create a listing from marketplace UI', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authController = AuthController(
      service: AuthService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'token': 'seller-token',
              'user': {
                'id': 5,
                'username': 'seller',
                'email': 'seller@test.test',
              },
            }),
            200,
          ),
        ),
        baseUrl: 'https://example.test',
      ),
    );
    await authController.login(username: 'seller', password: 'password');

    final sellerItems = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/marketplace/categories/') {
        return http.Response(
          jsonEncode([
            {'id': 1, 'name': 'Jacket'},
          ]),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/items/') {
        return http.Response(
          jsonEncode({'count': 0, 'next': null, 'results': []}),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/seller/items/' &&
          request.method == 'GET') {
        expect(request.headers['Authorization'], 'Token seller-token');
        return http.Response(
          jsonEncode({
            'count': sellerItems.length,
            'next': null,
            'results': sellerItems,
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/seller/items/' &&
          request.method == 'POST') {
        expect(request.headers['Authorization'], 'Token seller-token');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final created = Map<String, dynamic>.from(itemJson)
          ..addAll({
            'title': body['title'],
            'description': body['description'],
            'price': body['price'],
            'condition': body['condition'],
            'category': body['category'],
            'category_name': 'Jacket',
            'seller_username': 'seller',
            'is_available': body['is_available'],
          });
        sellerItems.add(created);
        return http.Response(jsonEncode(created), 201);
      }
      return http.Response('Unexpected request', 404);
    });

    await tester.pumpWidget(
      ThriftioApp(
        initialRoute: AppRoutes.home,
        authController: authController,
        marketplaceService: MarketplaceService(
          client: client,
          baseUrl: 'https://example.test',
        ),
      ),
    );
    await tester.tap(find.widgetWithText(NavigationDestination, 'Pasar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jual barang'));
    await tester.pumpAndSettle();

    expect(find.text('Barang jualanku'), findsOneWidget);
    await tester.tap(find.text('Tambah barang'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('seller-item-title')),
      'New Shirt',
    );
    await tester.enterText(
      find.byKey(const ValueKey('seller-item-description')),
      'Brand new',
    );
    await tester.enterText(
      find.byKey(const ValueKey('seller-item-price')),
      '50000',
    );
    final publishButton = find.text('Publikasikan barang');
    await tester.ensureVisible(publishButton);
    await tester.tap(publishButton);
    await tester.pumpAndSettle();

    expect(find.text('New Shirt'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    authController.dispose();
  });
}
