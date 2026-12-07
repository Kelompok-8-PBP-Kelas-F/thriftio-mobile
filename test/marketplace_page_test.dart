import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/app/app.dart';
import 'package:thriftio_mobile/app/routes.dart';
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
}
