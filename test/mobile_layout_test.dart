import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management_system/app.dart';
import 'package:inventory_management_system/data/inventory_store.dart';

void main() {
  for (final width in [360.0, 390.0]) {
    testWidgets('all screens fit at ${width.toInt()}px mobile width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(InventoryApp(store: InventoryStore()));
      await tester.pump(const Duration(milliseconds: 1200));
      expect(tester.takeException(), isNull, reason: 'dashboard overflow');

      // Visit every floating-nav destination.
      const labels = [
        'Products',
        'Suppliers',
        'Stock',
        'Purchase',
        'Sales',
        'Clients',
        'Reports',
      ];
      for (var i = 0; i < labels.length; i++) {
        await tester.tap(find.bySemanticsLabel('nav-${labels[i]}'));
        await tester.pump(const Duration(milliseconds: 900));
        expect(
          tester.takeException(),
          isNull,
          reason: 'destination $i overflow at ${width.toInt()}px',
        );
        // Scroll the page to exercise below-fold rows too.
        final scrollable = find.byType(ListView).first;
        await tester.drag(scrollable, const Offset(0, -600));
        await tester.pump(const Duration(milliseconds: 600));
        expect(
          tester.takeException(),
          isNull,
          reason: 'destination $i scrolled overflow',
        );
      }
    });
  }

  testWidgets('dark mode cards render at 360px mobile width', (tester) async {
    tester.view.physicalSize = const Size(360, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(InventoryApp(store: InventoryStore()));
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.takeException(), isNull, reason: 'dark dashboard overflow');

    for (final label in ['Products', 'Purchase', 'Sales', 'Reports']) {
      await tester.tap(find.bySemanticsLabel('nav-$label'));
      await tester.pump(const Duration(milliseconds: 900));
      expect(
        tester.takeException(),
        isNull,
        reason: 'dark $label overflow at 360px',
      );
    }
  });
}
