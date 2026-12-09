import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/app/app.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/app/theme_controller.dart';
import 'package:thriftio_mobile/features/auth/models/auth_user.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/auth/services/auth_service.dart';
import 'package:thriftio_mobile/features/profile/pages/profile_page.dart';
import 'package:thriftio_mobile/features/profile/services/profile_service.dart';

void main() {
  testWidgets('guest user sees Mode Tamu on ProfilePage', (tester) async {
    await tester.pumpWidget(const ThriftioApp(initialRoute: AppRoutes.profile));
    await tester.pumpAndSettle();

    expect(find.text('Mode Tamu'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar Sekarang'), findsOneWidget);
  });

  testWidgets('authenticated owner sees profile details, listings, and can edit profile', (
    tester,
  ) async {
    final authClient = MockClient((request) async {
      if (request.url.path == '/api/v1/auth/login/') {
        return http.Response(
          jsonEncode({
            'token': 'tok-123',
            'user': {
              'id': 1,
              'username': 'nadia',
              'email': 'nadia@example.com',
            },
          }),
          200,
        );
      }
      return http.Response('', 204);
    });

    final authController = AuthController(
      service: AuthService(client: authClient, baseUrl: 'https://thriftio.test'),
    );
    await authController.login(username: 'nadia', password: 'pw');

    final profileClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/api/v1/profile/') {
        return http.Response(
          jsonEncode({
            'id': 1,
            'username': 'nadia',
            'email': 'nadia@example.com',
            'first_name': 'Nadia',
            'last_name': 'Putri',
            'full_name': 'Nadia Putri',
            'date_joined': '2026-04-01T00:00:00Z',
            'bio': 'Kolektor jaket vintage',
            'location': 'Depok',
            'phone': '0812345',
            'line_id': 'nadia_id',
            'avatar_url': null,
            'is_owner': true,
            'listings_count': 1,
            'listings': [
              {
                'id': 10,
                'title': 'Varsity Jacket 90s',
                'description': 'Mulus terawat',
                'price': '250000',
                'condition': 'good',
                'condition_display': 'Baik',
                'category': 1,
                'category_name': 'Outerwear',
                'seller_username': 'nadia',
                'image_url': null,
                'is_available': true,
                'created_at': '2026-10-01T00:00:00Z',
                'wishlisted': false,
              },
            ],
          }),
          200,
        );
      }
      if (request.method == 'PATCH' && request.url.path == '/api/v1/profile/') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'id': 1,
            'username': 'nadia',
            'email': 'nadia@example.com',
            'first_name': body['first_name'],
            'last_name': body['last_name'],
            'full_name': '${body['first_name']} ${body['last_name']}'.trim(),
            'date_joined': '2026-04-01T00:00:00Z',
            'bio': body['bio'],
            'location': body['location'],
            'phone': body['phone'],
            'line_id': body['line_id'],
            'avatar_url': null,
            'is_owner': true,
            'listings_count': 1,
            'listings': [
              {
                'id': 10,
                'title': 'Varsity Jacket 90s',
                'description': 'Mulus terawat',
                'price': '250000',
                'condition': 'good',
                'condition_display': 'Baik',
                'category': 1,
                'category_name': 'Outerwear',
                'seller_username': 'nadia',
                'image_url': null,
                'is_available': true,
                'created_at': '2026-10-01T00:00:00Z',
                'wishlisted': false,
              },
            ],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final profileService = ProfileService(
      client: profileClient,
      baseUrl: 'https://thriftio.test',
    );

    await tester.pumpWidget(
      ThriftioApp(
        authController: authController,
        profileService: profileService,
        initialRoute: AppRoutes.profile,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nadia Putri'), findsOneWidget);
    expect(find.text('@nadia'), findsOneWidget);
    expect(find.text('Kolektor jaket vintage'), findsOneWidget);
    expect(find.text('Depok'), findsOneWidget);
    expect(find.text('1 listing aktif'), findsOneWidget);
    expect(find.text('Wishlist saya'), findsOneWidget);
    expect(find.text('Edit profil'), findsOneWidget);
    expect(find.text('Listing kamu'), findsOneWidget);
    expect(find.text('Varsity Jacket 90s'), findsOneWidget);
    expect(find.text('Rp250.000'), findsOneWidget);

    await tester.tap(find.text('Edit profil'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Edit Profil'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Depok'),
      'Jakarta Selatan',
    );
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Jakarta Selatan'), findsOneWidget);
  });

  testWidgets('public profile hides owner actions and shows seller listings', (
    tester,
  ) async {
    final profileClient = MockClient((request) async {
      expect(request.url.path, '/api/v1/profile/budi/');
      return http.Response(
        jsonEncode({
          'id': 2,
          'username': 'budi',
          'email': '',
          'first_name': 'Budi',
          'last_name': 'Santoso',
          'full_name': 'Budi Santoso',
          'date_joined': '2026-05-01T00:00:00Z',
          'bio': 'Penjual flannel',
          'location': 'Bandung',
          'phone': '',
          'line_id': '',
          'avatar_url': null,
          'is_owner': false,
          'listings_count': 0,
          'listings': [],
        }),
        200,
      );
    });

    final profileService = ProfileService(
      client: profileClient,
      baseUrl: 'https://thriftio.test',
    );

    await tester.pumpWidget(
      AuthScope(
        controller: AuthController(),
        child: ThemeScope(
          controller: ThemeController(),
          child: MaterialApp(
            theme: AppTheme.light,
            home: ProfilePage(
              username: 'budi',
              profileService: profileService,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('@budi'), findsWidgets);
    expect(find.text('Listing dari @budi'), findsOneWidget);
    expect(find.text('Belum ada listing.'), findsOneWidget);
    expect(find.text('Edit profil'), findsNothing);
    expect(find.text('Wishlist saya'), findsNothing);
    expect(find.text('Buat listing pertama'), findsNothing);
    expect(find.text('Keluar'), findsNothing);
  });
}
