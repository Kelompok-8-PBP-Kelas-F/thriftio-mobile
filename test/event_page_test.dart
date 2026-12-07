import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:thriftio_mobile/app/app.dart';
import 'package:thriftio_mobile/app/routes.dart';

import 'helpers/fake_geolocator_platform.dart';

void main() {
  testWidgets('peta event dipusatkan ke lokasi perangkat', (tester) async {
    useFakeGeolocator();
    await tester.pumpWidget(const ThriftioApp(initialRoute: AppRoutes.home));

    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();

    expect(find.text('Event Terdekat'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byTooltip('Lokasi Anda saat ini'), findsOneWidget);
    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.mapController!.camera.center, const LatLng(-6.2088, 106.8456));
  });

  testWidgets('peta tetap di posisi cadangan saat izin lokasi ditolak', (
    tester,
  ) async {
    useFakeGeolocator(permission: LocationPermission.denied);
    await tester.pumpWidget(const ThriftioApp(initialRoute: AppRoutes.home));

    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();

    expect(
      find.text('Izin lokasi ditolak. Peta tetap di area default.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Lokasi Anda saat ini'), findsNothing);
    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.mapController!.camera.center, const LatLng(-6.31, 106.82));
  });

  testWidgets('OpenStreetMap tiles dan atribusi tetap tampil', (tester) async {
    useFakeGeolocator();
    await tester.pumpWidget(const ThriftioApp(initialRoute: AppRoutes.home));

    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();

    expect(find.byType(FlutterMap), findsOneWidget);
    final tiles = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(tiles.urlTemplate, 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
  });
}
