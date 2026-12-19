import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management_system/app.dart';
import 'package:inventory_management_system/data/inventory_store.dart';

void main() {
  for (final width in [360.0, 390.0]) {
    testWidgets('all screens fit at ${width.toInt()}px mobile width',
        (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(InventoryApp(store: InventoryStore()));
      await tester.pump(const Duration(milliseconds: 1200));
      expect(tester.takeException(), isNull, reason: 'dashboard overflow');

      // Visit every bottom-nav destination.
      final nav = find.byType(NavigationBar);
      expect(nav, findsOneWidget);
      final destinations = find.descendant(
        of: nav,
        matching: find.byType(NavigationDestination),
      );
      final count = destinations.evaluate().length;
      for (var i = 1; i < count; i++) {
        await tester.tap(destinations.at(i));
        await tester.pump(const Duration(milliseconds: 900));
        expect(tester.takeException(), isNull,
            reason: 'destination $i overflow at ${width.toInt()}px');
        // Scroll the page to exercise below-fold rows too.
        final scrollable = find.byType(ListView).first;
        await tester.drag(scrollable, const Offset(0, -600));
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull,
            reason: 'destination $i scrolled overflow');
      }
    });
  }
}
