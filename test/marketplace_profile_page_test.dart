import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/auth/services/auth_service.dart';
import 'package:thriftio_mobile/features/marketplace/pages/marketplace_profile_page.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';

void main() {
  const item = {
    'id': 'item-1',
    'title': 'Trucker Jacket Denim',
    'description': 'Good condition',
    'price': '185000.00',
    'condition': 'preloved',
    'condition_display': 'Preloved',
    'category': '1',
    'category_name': 'Outerwear',
    'seller_username': 'nabil.thrift',
    'image_url': null,
    'is_available': true,
    'created_at': '2026-12-07T13:00:00+07:00',
    'wishlisted': true,
  };

  testWidgets('marketplace profile uses AuthScope for buyer and seller data', (
    tester,
  ) async {
    var activeToken = 'session-token';
    var activeUsername = 'nabil.thrift';
    var wishlistSaved = true;
    var wishlistRemovalRequests = 0;
    var sellerItemAvailable = true;
    final marketplaceClient = MockClient((request) async {
      if (request.url.path == '/api/v1/marketplace/categories/') {
        return http.Response(
          jsonEncode([
            {'id': 1, 'name': 'Outerwear'},
          ]),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/seller/items/') {
        expect(request.headers['Authorization'], 'Token $activeToken');
        return http.Response(
          jsonEncode({
            'count': 1,
            'has_next': false,
            'results': [
              {...item, 'is_available': sellerItemAvailable},
            ],
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/seller/items/item-1/' &&
          request.method == 'PATCH') {
        expect(request.headers['Authorization'], 'Token $activeToken');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['is_available'], isFalse);
        sellerItemAvailable = false;
        return http.Response(
          jsonEncode({...item, 'is_available': sellerItemAvailable}),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/wishlist/' &&
          request.method == 'GET') {
        expect(request.headers['Authorization'], 'Token $activeToken');
        return http.Response(
          jsonEncode({
            'results': wishlistSaved
                ? [
                    <String, Object?>{'item': item},
                  ]
                : [],
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/marketplace/wishlist/item-1/' &&
          request.method == 'DELETE') {
        expect(request.headers['Authorization'], 'Token $activeToken');
        wishlistRemovalRequests++;
        wishlistSaved = false;
        return http.Response('', 204);
      }
      return http.Response('Unexpected request', 404);
    });

    final authController = AuthController(
      service: AuthService(
        client: MockClient((request) async {
          expect(request.url.path, '/api/v1/auth/login/');
          return http.Response(
            jsonEncode({
              'token': activeToken,
              'user': {
                'id': 42,
                'username': activeUsername,
                'email': 'nabil@example.test',
              },
            }),
            200,
          );
        }),
        baseUrl: 'https://example.test',
      ),
    );
    await authController.login(username: activeUsername, password: 'secret');
    addTearDown(authController.dispose);

    await tester.pumpWidget(
      AuthScope(
        controller: authController,
        child: MaterialApp(
          theme: AppTheme.light,
          home: MarketplaceProfilePage(
            service: MarketplaceService(
              client: marketplaceClient,
              baseUrl: 'https://example.test',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pembeli & Penjual'), findsOneWidget);
    expect(find.text('Barang jualanku'), findsOneWidget);
    expect(find.text('Trucker Jacket Denim'), findsOneWidget);
    expect(find.text('Tandai Terjual'), findsOneWidget);
    await tester.tap(find.text('Tandai Terjual'));
    await tester.pumpAndSettle();
    expect(find.text('Aktifkan Lagi'), findsOneWidget);

    activeToken = 'replacement-token';
    activeUsername = 'second.thrift';
    await authController.login(username: activeUsername, password: 'secret');
    await tester.pumpAndSettle();
    expect(find.text('second.thrift'), findsOneWidget);

    await tester.tap(find.text('Pembeli'));
    await tester.pumpAndSettle();

    expect(find.text('Wishlist Saya'), findsOneWidget);
    expect(find.text('Trucker Jacket Denim'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus dari wishlist'));
    await tester.pumpAndSettle();

    expect(wishlistRemovalRequests, 1);
    expect(
      find.text('Belum ada barang tersimpan di wishlist.'),
      findsOneWidget,
    );
  });
}
