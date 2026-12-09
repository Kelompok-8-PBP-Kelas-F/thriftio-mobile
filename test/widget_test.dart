import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thriftio_mobile/app/app.dart';
import 'package:thriftio_mobile/app/routes.dart';

import 'helpers/fake_geolocator_platform.dart';

void main() {
  testWidgets('landing page Beranda tampil dengan semua bagian utama', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ThriftioApp(initialRoute: AppRoutes.home),
    );
    await tester.pumpAndSettle();

    expect(find.text('Thrift.io'), findsWidgets);
    expect(find.text('Pilihan & New Arrivals'), findsOneWidget);
    expect(find.text('Bazar Thrift Terdekat'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Outfit Builder Studio'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Outfit Builder Studio'), findsOneWidget);
  });

  testWidgets('toggle dark mode berpindah antara Mode Gelap dan Mode Terang', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ThriftioApp(initialRoute: AppRoutes.home),
    );

    final darkToggle = find.byTooltip('Mode Gelap').first;
    await tester.tap(darkToggle);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Mode Terang'), findsWidgets);

    await tester.tap(find.byTooltip('Mode Terang').first);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Mode Gelap'), findsWidgets);
  });

  testWidgets('semua tab modul bisa dibuka', (tester) async {
    useFakeGeolocator();
    await tester.pumpWidget(
      const ThriftioApp(initialRoute: AppRoutes.home),
    );

    for (final label in [
      'Pasar',
      'Event',
      'Komunitas',
      'Outfit',
      'Beranda',
    ]) {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('tab Komunitas bisa berpindah antara Forum dan Berita', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ThriftioApp(initialRoute: AppRoutes.home),
    );

    await tester.tap(find.widgetWithText(NavigationDestination, 'Komunitas'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Komunitas'), findsOneWidget);
    expect(find.text('Forum'), findsOneWidget);
    expect(find.text('Berita'), findsOneWidget);

    await tester.tap(find.text('Berita'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Forum'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ikon orang membuka halaman Profil', (tester) async {
    await tester.pumpWidget(
      const ThriftioApp(initialRoute: AppRoutes.home),
    );

    await tester.tap(find.byTooltip('Profil').first);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Profil'), findsOneWidget);
  });
}
