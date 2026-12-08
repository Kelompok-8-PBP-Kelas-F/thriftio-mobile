import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:thriftio_mobile/app/app.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/features/event/services/event_service.dart';

import 'helpers/fake_geolocator_platform.dart';

void main() {
  final eventItems = [
    {
      'id': 'event-one',
      'name': 'Bazar Preloved Depok',
      'category': 'Thrift/Bazaar',
      'organizer_name': 'Depok Thrift',
      'description': 'Bazar 40+ tenant thrift pilihan se-Jabodetabek.',
      'rules': 'Datang lebih awal untuk kurasi vintage 90s.',
      'preparation_notes': 'Bawa totebag sendiri.',
      'date': '2026-10-03',
      'time': '09:00:00',
      'end_time': null,
      'location': 'Margo City',
      'registration_fee': 0.0,
      'max_attendees': 50,
      'attendee_count': 38,
      'latitude': -6.372,
      'longitude': 106.834,
    },
    {
      'id': 'event-no-location',
      'name': 'Workshop Belum Berlokasi',
      'category': 'Workshop',
      'organizer_name': 'Komunitas',
      'description': 'Workshop menjahit.',
      'rules': '',
      'preparation_notes': '',
      'date': '2026-10-10',
      'time': '10:00:00',
      'end_time': null,
      'location': 'Lokasi belum ditentukan',
      'registration_fee': 25000.0,
      'max_attendees': null,
      'attendee_count': 4,
      'latitude': null,
      'longitude': null,
    },
    {
      'id': 'event-three',
      'name': 'Swap Meet',
      'category': 'Swap',
      'organizer_name': 'UI Thrift Club',
      'description': 'Bertukar pakaian layak pakai.',
      'rules': '',
      'preparation_notes': '',
      'date': '2026-10-17',
      'time': '11:00:00',
      'end_time': '15:00:00',
      'location': 'UI Depok',
      'registration_fee': 0.0,
      'max_attendees': 20,
      'attendee_count': 15,
      'latitude': -6.363,
      'longitude': 106.826,
    },
  ];

  EventService serviceWithEvents() {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({'count': eventItems.length, 'events': eventItems}),
        200,
      ),
    );
    return EventService(client: client, baseUrl: 'https://example.test');
  }

  testWidgets('peta event dipusatkan ke lokasi perangkat', (tester) async {
    useFakeGeolocator();
    final eventService = serviceWithEvents();
    await tester.pumpWidget(
      ThriftioApp(initialRoute: AppRoutes.home, eventService: eventService),
    );

    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();

    expect(find.text('Event Terdekat'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byTooltip('Lokasi Anda saat ini'), findsOneWidget);
    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.mapController!.camera.center, const LatLng(-6.2088, 106.8456));
    eventService.dispose();
  });

  testWidgets('peta tetap di posisi cadangan saat izin lokasi ditolak', (
    tester,
  ) async {
    useFakeGeolocator(permission: LocationPermission.denied);
    final eventService = serviceWithEvents();
    await tester.pumpWidget(
      ThriftioApp(initialRoute: AppRoutes.home, eventService: eventService),
    );

    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();

    expect(
      find.text('Izin lokasi ditolak. Peta tetap di area default.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Lokasi Anda saat ini'), findsNothing);
    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.mapController!.camera.center, const LatLng(-6.31, 106.82));
    eventService.dispose();
  });

  testWidgets('OpenStreetMap tiles dan atribusi tetap tampil', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    useFakeGeolocator(latitude: -6.36, longitude: 106.83);
    final eventService = serviceWithEvents();
    await tester.pumpWidget(
      ThriftioApp(initialRoute: AppRoutes.home, eventService: eventService),
    );

    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();

    expect(find.byType(FlutterMap), findsOneWidget);
    final tiles = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(tiles.urlTemplate, 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(find.text('Bazar Preloved Depok'), findsOneWidget);
    expect(find.text('Workshop Belum Berlokasi'), findsOneWidget);
    expect(find.text('Swap Meet'), findsOneWidget);
    expect(find.byTooltip('Event 1'), findsOneWidget);
    expect(find.byTooltip('Event 2'), findsOneWidget);
    expect(find.byTooltip('Nomor event 1 pada peta'), findsOneWidget);
    expect(find.byTooltip('Nomor event 2 pada peta'), findsOneWidget);
    eventService.dispose();
  });

  testWidgets('tap pin peta membuka halaman detail event', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    useFakeGeolocator(latitude: -6.372, longitude: 106.834);
    final eventService = serviceWithEvents();
    await tester.pumpWidget(
      ThriftioApp(initialRoute: AppRoutes.home, eventService: eventService),
    );

    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Event 1'));
    await tester.pumpAndSettle();

    expect(find.text('Diselenggarakan oleh Depok Thrift'), findsOneWidget);
    expect(find.text('Deskripsi & Aturan Acara'), findsOneWidget);
    expect(find.text('Daftar Event Sekarang'), findsOneWidget);
    expect(find.textContaining('Bawa totebag sendiri.'), findsOneWidget);
    eventService.dispose();
  });

  testWidgets('tap kartu event membuka halaman detail event', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    useFakeGeolocator();
    final eventService = serviceWithEvents();
    await tester.pumpWidget(
      ThriftioApp(initialRoute: AppRoutes.home, eventService: eventService),
    );

    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bazar Preloved Depok'));
    await tester.pumpAndSettle();

    expect(find.text('Diselenggarakan oleh Depok Thrift'), findsOneWidget);
    expect(
      find.text('Bazar 40+ tenant thrift pilihan se-Jabodetabek.'),
      findsOneWidget,
    );
    eventService.dispose();
  });
}
