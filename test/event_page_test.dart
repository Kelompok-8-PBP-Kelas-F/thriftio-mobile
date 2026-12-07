import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thriftio_mobile/app/app.dart';
import 'package:thriftio_mobile/app/routes.dart';

void main() {
  testWidgets('halaman event menampilkan peta dan label area', (tester) async {
    await tester.pumpWidget(const ThriftioApp(initialRoute: AppRoutes.home));

    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();

    expect(find.text('Event Terdekat'), findsOneWidget);
    expect(find.text('Depok & Jabodetabek'), findsOneWidget);
    expect(find.byTooltip('Pilih event 1'), findsOneWidget);
    expect(find.byTooltip('Pilih event 2'), findsOneWidget);
    expect(find.byTooltip('Pilih event 3'), findsOneWidget);
  });

  testWidgets('pin peta dapat dipilih', (tester) async {
    await tester.pumpWidget(const ThriftioApp(initialRoute: AppRoutes.home));

    await tester.tap(find.widgetWithText(NavigationDestination, 'Event'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Pilih event 1'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
