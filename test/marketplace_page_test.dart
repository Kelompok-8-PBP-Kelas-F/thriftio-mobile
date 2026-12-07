import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thriftio_mobile/app/app.dart';
import 'package:thriftio_mobile/app/routes.dart';

void main() {
  testWidgets('marketplace searches local items and can clear empty results', (
    tester,
  ) async {
    await tester.pumpWidget(const ThriftioApp(initialRoute: AppRoutes.home));

    await tester.tap(find.widgetWithText(NavigationDestination, 'Pasar'));
    await tester.pumpAndSettle();

    expect(find.text('Temukan item favorit'), findsOneWidget);
    expect(find.text('Trucker Jacket Denim'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('marketplace-search')),
      'item-tidak-ada',
    );
    await tester.pumpAndSettle();

    expect(find.text('Barangnya belum ketemu'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();

    expect(find.text('Barangnya belum ketemu'), findsNothing);
    expect(find.text('Trucker Jacket Denim'), findsOneWidget);
  });
}
