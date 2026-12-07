import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/outfit_builder/pages/outfit_builder_page.dart';

void main() {
  testWidgets('slots start empty and can add, change, and delete items', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const OutfitBuilderPage()),
    );

    expect(find.text('Tambah item'), findsNWidgets(4));

    await tester.tap(find.byKey(const ValueKey('outfit-slot-headwear')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah item').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baseball cap'));
    await tester.pumpAndSettle();
    expect(find.text('Baseball cap'), findsOneWidget);

    await tester.tap(find.byTooltip('Berikutnya: Topi'));
    await tester.pumpAndSettle();
    expect(find.text('Bucket hat'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('outfit-slot-headwear')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus item'));
    await tester.pumpAndSettle();

    expect(find.text('Baseball cap'), findsNothing);
    expect(find.text('Bucket hat'), findsNothing);
    expect(find.text('Tambah item'), findsNWidgets(4));
  });
}
