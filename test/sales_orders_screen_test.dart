import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management_system/app.dart';
import 'package:inventory_management_system/data/inventory_store.dart';
import 'package:inventory_management_system/models/models.dart';
import 'package:inventory_management_system/screens/sales_orders_screen.dart';

void main() {
  Future<void> pumpScreen(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SalesOrdersScreen(store: InventoryStore())),
      ),
    );
    // Let staggered entrances finish; repeating animations never settle.
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('sales orders screen renders on desktop without overflow', (
    tester,
  ) async {
    await pumpScreen(tester, const Size(1280, 900));
    expect(find.text('Sales Orders'), findsOneWidget);
    expect(find.text('Open orders'), findsOneWidget);
    expect(find.text('Delivered revenue'), findsOneWidget);
    expect(find.textContaining('SO-2086'), findsOneWidget);
    expect(find.text('Mark packed'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sales orders screen renders on mobile without overflow', (
    tester,
  ) async {
    await pumpScreen(tester, const Size(390, 844));
    expect(find.text('Sales Orders'), findsOneWidget);
    expect(find.text('New sales order'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('app shell navigates to Sales Orders from the sidebar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(InventoryApp(store: InventoryStore()));
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Sales Orders'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 1));

    expect(
      find.text('Sell to customers, dispatch stage by stage'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('create dialog rejects overselling with a clear message', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = InventoryStore();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SalesOrdersScreen(store: store)),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('New sales order'));
    await tester.pump(const Duration(milliseconds: 600));

    // Customer picker defaults to the first linked customer.
    expect(find.byKey(const ValueKey('so-customer-picker')), findsOneWidget);
    expect(find.textContaining('City Mart Retail'), findsWidgets);
    // Default line is the Wireless Mouse with 84 in stock.
    await tester.enterText(find.byKey(const ValueKey('so-qty-0')), '500');
    await tester.pump();
    expect(find.textContaining('this order asks for 500'), findsOneWidget);

    final ordersBefore = store.salesOrders.length;
    await tester.tap(find.text('Create order'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('cannot order 500'), findsOneWidget);
    expect(store.salesOrders.length, ordersBefore);

    // Fix the quantity and the order goes through.
    await tester.enterText(find.byKey(const ValueKey('so-qty-0')), '5');
    await tester.pump();
    await tester.tap(find.text('Create order'));
    // Step the clock so the dialog exit animation renders frames before
    // the delayed controller disposal fires.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(store.salesOrders.length, ordersBefore + 1);
    expect(store.salesOrders.first.customerName, 'City Mart Retail');
    expect(store.salesOrders.first.customerId, 'cus-city-mart');
    expect(store.salesOrders.first.status, SalesOrderStatus.confirmed);
    expect(tester.takeException(), isNull);
  });
}
