import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thriftio_mobile/app/app.dart';

void main() {
  testWidgets('semua tab modul bisa dibuka', (tester) async {
    await tester.pumpWidget(const ThriftioApp());

    for (final label in ['Event', 'Berita', 'Forum', 'Outfit', 'Marketplace']) {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('ikon orang membuka halaman Profil', (tester) async {
    await tester.pumpWidget(const ThriftioApp());

    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Profil'), findsOneWidget);
  });
}
