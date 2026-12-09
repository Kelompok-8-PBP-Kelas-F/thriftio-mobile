import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/app/theme_controller.dart';
import 'package:thriftio_mobile/features/event/services/event_service.dart';
import 'package:thriftio_mobile/features/forum/services/forum_service.dart';
import 'package:thriftio_mobile/features/home/pages/home_page.dart';
import 'package:thriftio_mobile/features/home/services/home_feed_service.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';

void main() {
  Widget buildHome(HomeFeedService feedService) {
    final themeController = ThemeController();
    return ThemeScope(
      controller: themeController,
      child: MaterialApp(
        theme: AppTheme.light,
        home: HomePage(feedService: feedService),
      ),
    );
  }

  testWidgets(
    'HomePage memuat data live Marketplace, Event, dan Top Diskusi Forum serta mendukung filter',
    (tester) async {
      final mockClient = MockClient((request) async {
        final path = request.url.path;

        if (path == '/api/v1/marketplace/items/') {
          return http.Response(
            jsonEncode({
              'count': 2,
              'next': null,
              'previous': null,
              'results': [
                {
                  'id': 'item-1',
                  'title': 'Jaket Denim Levi Vintage',
                  'description': 'Kondisi mulus',
                  'price': '185000.00',
                  'condition': 'GOOD',
                  'condition_display': 'Preloved',
                  'category': {'id': 'cat-1', 'name': 'Outerwear'},
                  'category_name': 'Outerwear',
                  'seller_username': 'nabil_thrift',
                  'image_url': null,
                  'is_available': true,
                  'created_at': '2026-12-08T10:00:00Z',
                  'wishlisted': false,
                },
                {
                  'id': 'item-2',
                  'title': 'Kemeja Flanel Kotak',
                  'description': 'Nyaman dipakai',
                  'price': '95000.00',
                  'condition': 'NEW',
                  'condition_display': 'Baru',
                  'category': {'id': 'cat-2', 'name': 'Atasan'},
                  'category_name': 'Atasan',
                  'seller_username': 'marclay_vntg',
                  'image_url': null,
                  'is_available': true,
                  'created_at': '2026-12-08T09:00:00Z',
                  'wishlisted': false,
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (path == '/api/v1/marketplace/categories/') {
          return http.Response(
            jsonEncode([
              {'id': 'cat-1', 'name': 'Outerwear'},
              {'id': 'cat-2', 'name': 'Atasan'},
            ]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (path == '/api/v1/events/') {
          return http.Response(
            jsonEncode({
              'events': [
                {
                  'id': 'ev-1',
                  'name': 'Bazar Preloved UI Depok',
                  'category': 'Thrift/Bazaar',
                  'organizer_name': 'Thrift Depok',
                  'description': 'Bazar thrift mahasiswa',
                  'date': '2026-12-20',
                  'time': '10:00',
                  'end_time': '18:00',
                  'location': 'Balairung UI, Depok',
                  'registration_fee': 0,
                  'max_attendees': 100,
                  'attendee_count': 25,
                  'is_attending': false,
                  'latitude': -6.3606,
                  'longitude': 106.8272,
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (path == '/api/v1/forum/posts/') {
          return http.Response(
            jsonEncode([
              {
                'id': 'post-1',
                'detail_url': '/forum/post-1/',
                'author_username': 'razan_style',
                'title': 'Tips cuci jaket denim vintage biar awet?',
                'content': 'Bagusnya pakai air dingin.',
                'category': 'Question',
                'category_code': 'QUESTION',
                'image_url': null,
                'image_caption': null,
                'image_count': 0,
                'created_at': DateTime.now()
                    .subtract(const Duration(hours: 2))
                    .toUtc()
                    .toIso8601String(),
                'updated_at': DateTime.now().toUtc().toIso8601String(),
                'total_likes': 42,
                'total_comments': 12,
                'is_liked': false,
              },
            ]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        return http.Response('Not Found', 404);
      });

      final feedService = HomeFeedService(
        marketplaceService: MarketplaceService(
          client: mockClient,
          baseUrl: 'http://test.local',
        ),
        eventService: EventService(
          client: mockClient,
          baseUrl: 'http://test.local',
        ),
        forumService: ForumService(
          client: mockClient,
          baseUrl: 'http://test.local',
        ),
      );

      await tester.pumpWidget(buildHome(feedService));
      await tester.pumpAndSettle();

      // Live Marketplace products
      expect(find.text('Jaket Denim Levi Vintage'), findsOneWidget);
      expect(find.text('Rp 185.000'), findsOneWidget);
      expect(find.text('Kemeja Flanel Kotak'), findsOneWidget);

      // Filter by category chip
      await tester.tap(find.text('Outerwear').first);
      await tester.pumpAndSettle();
      expect(find.text('Jaket Denim Levi Vintage'), findsOneWidget);
      expect(find.text('Kemeja Flanel Kotak'), findsNothing);

      // Scroll down to verify live Event and live Top Forum highlight
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Bazar Preloved UI Depok'),
        250,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(find.text('Bazar Preloved UI Depok'), findsOneWidget);
      expect(find.text('Gratis'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Tips cuci jaket denim vintage biar awet?'),
        250,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Tips cuci jaket denim vintage biar awet?'),
        findsOneWidget,
      );
      expect(find.text('42 suka'), findsOneWidget);
    },
  );
}
