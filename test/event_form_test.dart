import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:thriftio_mobile/app/app.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/auth/services/auth_service.dart';
import 'package:thriftio_mobile/features/event/pages/event_form_page.dart';
import 'package:thriftio_mobile/features/event/services/event_service.dart';

import 'helpers/fake_geolocator_platform.dart';

void main() {
  testWidgets('event form matches website fields and validates required data', (
    tester,
  ) async {
    final service = EventService(
      client: MockClient((_) async => http.Response('{}', 400)),
      authTokenProvider: () => 'session-token',
    );
    await tester.pumpWidget(MaterialApp(home: EventFormPage(service: service)));

    expect(find.text('Nama Event'), findsOneWidget);
    expect(find.text('Kategori'), findsOneWidget);
    expect(find.text('Deskripsi Event'), findsOneWidget);
    expect(find.text('Aturan Acara (Opsional)'), findsOneWidget);
    expect(find.text('Catatan Persiapan (Opsional)'), findsOneWidget);
    expect(find.text('Tanggal Event'), findsOneWidget);
    expect(find.text('Lokasi'), findsOneWidget);
    expect(find.text('Biaya Pendaftaran (Rp)'), findsOneWidget);
    expect(find.text('Kuota Peserta (Opsional)'), findsOneWidget);
    expect(find.text('Gambar Cover (Opsional)'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publikasikan Event'));
    await tester.pumpAndSettle();

    expect(find.text('Nama event wajib diisi.'), findsOneWidget);
    expect(find.text('Deskripsi event wajib diisi.'), findsOneWidget);
    expect(find.text('Tanggal event wajib dipilih.'), findsOneWidget);
    expect(find.text('Lokasi wajib diisi.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    service.dispose();
  });

  testWidgets('authenticated user can open add-event form from event page', (
    tester,
  ) async {
    useFakeGeolocator();
    final authController = AuthController(
      service: AuthService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'token': 'session-token',
              'user': {
                'id': 1,
                'username': 'event-organizer',
                'email': 'organizer@example.test',
              },
            }),
            200,
          ),
        ),
      ),
    );
    await authController.login(username: 'event-organizer', password: 'pass');
    final eventService = EventService(
      client: MockClient(
        (_) async => http.Response(jsonEncode({'count': 0, 'events': []}), 200),
      ),
      authTokenProvider: () => authController.token,
    );
    await tester.pumpWidget(
      ThriftioApp(
        initialRoute: AppRoutes.home,
        authController: authController,
        eventService: eventService,
      ),
    );
    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Event'), findsOneWidget);
    await tester.tap(find.text('Tambah Event'));
    await tester.pumpAndSettle();

    expect(find.text('Publikasikan Event'), findsOneWidget);
    expect(tester.takeException(), isNull);
    eventService.dispose();
    authController.dispose();
  });
}
