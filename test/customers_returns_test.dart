import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management_system/data/inventory_store.dart';
import 'package:inventory_management_system/models/models.dart';
import 'package:inventory_management_system/screens/customers_screen.dart';
import 'package:inventory_management_system/screens/returns_screen.dart';

void main() {
  group('Customers', () {
    test('seed customers are linked to seed sales orders with stats', () {
      final store = InventoryStore();
      expect(store.customers.length, greaterThanOrEqualTo(6));

      final cityMart = store.customerById('cus-city-mart')!;
      expect(store.orderCountForCustomer(cityMart), 1);
      expect(store.outstandingForCustomer(cityMart), greaterThan(0));
      expect(store.totalSpentForCustomer(cityMart), 0);

      final alNoor = store.customerById('cus-al-noor')!;
      final delivered = store.salesOrders.firstWhere(
        (o) => o.number == 'SO-2078',
      );
      expect(store.totalSpentForCustomer(alNoor), delivered.total);
      expect(store.returnsForCustomer(alNoor).length, 1);
      expect(store.returnsValueForCustomer(alNoor), 2 * 1999);
    });

    test('customer CRUD with duplicate-email guard and delete protection', () {
      final store = InventoryStore();
      final customer = store.addCustomer(
        name: 'Test Traders',
        contactPerson: 'Test Person',
        email: 'hello@testtraders.example',
        phone: '0300-0000000',
        city: 'Multan',
        segment: CustomerSegment.wholesale,
        creditLimit: 100000,
      );
      expect(store.customerById(customer.id)!.name, 'Test Traders');
      expect(
        store.customerEmailExists('HELLO@testtraders.example'),
        isTrue,
      );
      expect(
        store.customerEmailExists(
          'hello@testtraders.example',
          exceptCustomerId: customer.id,
        ),
        isFalse,
      );

      store.updateCustomer(
        customer.copyWith(city: 'Bahawalpur', creditLimit: 200000),
      );
      expect(store.customerById(customer.id)!.city, 'Bahawalpur');
      expect(store.customerById(customer.id)!.creditLimit, 200000);

      // A customer with orders/returns on record cannot be deleted.
      expect(store.deleteCustomer('cus-city-mart'), isFalse);
      expect(store.customerById('cus-city-mart'), isNotNull);

      // A fresh customer with no history deletes cleanly.
      expect(store.deleteCustomer(customer.id), isTrue);
      expect(store.customerById(customer.id), isNull);
    });

    test('sales order links to a customer, walk-ins stay unlinked', () {
      final store = InventoryStore();
      final product = store.productById('prd-001')!;

      final linked = store.createSalesOrder(
        customerName: 'Ignored Typed Name',
        customerId: 'cus-stylehub',
        items: [
          SalesOrderItem(
            productId: product.id,
            quantity: 2,
            unitPrice: product.salePrice,
          ),
        ],
        dueAt: DateTime.now().add(const Duration(days: 2)),
      );
      expect(linked.error, isNull);
      expect(linked.order!.customerId, 'cus-stylehub');
      expect(linked.order!.customerName, 'StyleHub Online');

      final walkIn = store.createSalesOrder(
        customerName: 'Walk-in Buyer',
        items: [
          SalesOrderItem(
            productId: product.id,
            quantity: 1,
            unitPrice: product.salePrice,
          ),
        ],
        dueAt: DateTime.now().add(const Duration(days: 2)),
      );
      expect(walkIn.error, isNull);
      expect(walkIn.order!.customerId, isNull);
      expect(walkIn.order!.customerName, 'Walk-in Buyer');

      final unknown = store.createSalesOrder(
        customerName: 'Ghost',
        customerId: 'cus-does-not-exist',
        items: [
          SalesOrderItem(
            productId: product.id,
            quantity: 1,
            unitPrice: product.salePrice,
          ),
        ],
        dueAt: DateTime.now().add(const Duration(days: 2)),
      );
      expect(unknown.order, isNull);
      expect(unknown.error, contains('no longer exists'));
    });
  });

  group('Returns', () {
    test('creating a return copies order prices and customer link', () {
      final store = InventoryStore();
      final result = store.createReturn(
        salesOrderId: 'so-2078', // delivered, Al-Noor
        items: const [
          ReturnItem(productId: 'prd-005', quantity: 3, unitPrice: 1),
        ],
        reason: ReturnReason.changedMind,
        condition: ReturnCondition.resellable,
      );
      expect(result.error, isNull);
      final salesReturn = result.salesReturn!;
      expect(salesReturn.number, startsWith('RT-'));
      expect(salesReturn.status, ReturnStatus.requested);
      expect(salesReturn.customerId, 'cus-al-noor');
      expect(salesReturn.customerName, 'Al-Noor General Store');
      // Price comes from the order line (2650), not the supplied value.
      expect(salesReturn.total, 3 * 2650);
      // Nothing restocks until the loop completes.
      expect(salesReturn.restocked, isFalse);
    });

    test('returning more than sold is rejected, claims included', () {
      final store = InventoryStore();
      final order = store.salesOrders.firstWhere((o) => o.id == 'so-2078');
      // 20 cooking oil sold, 2 already claimed by seed return RT-3012.
      expect(store.returnableQuantity(order, 'prd-006'), 18);

      final tooMany = store.createReturn(
        salesOrderId: order.id,
        items: const [
          ReturnItem(productId: 'prd-006', quantity: 19, unitPrice: 1999),
        ],
        reason: ReturnReason.other,
        condition: ReturnCondition.resellable,
      );
      expect(tooMany.salesReturn, isNull);
      expect(tooMany.error, contains('can still be returned'));

      // Duplicate lines are aggregated before validating.
      final split = store.createReturn(
        salesOrderId: order.id,
        items: const [
          ReturnItem(productId: 'prd-006', quantity: 10, unitPrice: 1999),
          ReturnItem(productId: 'prd-006', quantity: 9, unitPrice: 1999),
        ],
        reason: ReturnReason.other,
        condition: ReturnCondition.resellable,
      );
      expect(split.salesReturn, isNull);
      expect(split.error, isNotNull);

      // Exactly the returnable amount works, then nothing is left.
      final exact = store.createReturn(
        salesOrderId: order.id,
        items: const [
          ReturnItem(productId: 'prd-006', quantity: 18, unitPrice: 1999),
        ],
        reason: ReturnReason.other,
        condition: ReturnCondition.resellable,
      );
      expect(exact.error, isNull);
      expect(store.returnableQuantity(order, 'prd-006'), 0);

      final oneMore = store.createReturn(
        salesOrderId: order.id,
        items: const [
          ReturnItem(productId: 'prd-006', quantity: 1, unitPrice: 1999),
        ],
        reason: ReturnReason.other,
        condition: ReturnCondition.resellable,
      );
      expect(oneMore.salesReturn, isNull);
    });

    test('returns need a shipped or delivered order', () {
      final store = InventoryStore();
      final result = store.createReturn(
        salesOrderId: 'so-2086', // still confirmed
        items: const [
          ReturnItem(productId: 'prd-001', quantity: 1, unitPrice: 2199),
        ],
        reason: ReturnReason.wrongItem,
        condition: ReturnCondition.resellable,
      );
      expect(result.salesReturn, isNull);
      expect(result.error, contains('has not shipped'));
    });

    test('resellable return restocks exactly once with a movement', () {
      final store = InventoryStore();
      final oil = store.productById('prd-006')!;
      final movementsBefore = store.movements.length;
      // Seed RT-3012 is already Received: one advance restocks it.
      expect(store.advanceReturn('rt-3012'), isNull);
      expect(store.productById('prd-006')!.stock, oil.stock + 2);
      expect(store.movements.length, movementsBefore + 1);
      expect(store.movements.first.type, MovementType.stockIn);
      expect(store.movements.first.quantity, 2);
      expect(store.movements.first.reason, contains('RT-3012'));
      final done = store.returns.firstWhere((r) => r.id == 'rt-3012');
      expect(done.status, ReturnStatus.restocked);
      expect(done.restocked, isTrue);

      // Advancing again never restocks a second time.
      expect(store.advanceReturn('rt-3012'), isNotNull);
      expect(store.productById('prd-006')!.stock, oil.stock + 2);
      expect(store.movements.length, movementsBefore + 1);
    });

    test('damaged return closes without restocking', () {
      final store = InventoryStore();
      final pan = store.productById('prd-011')!;
      final movementsBefore = store.movements.length;
      // Seed RT-3011 is Approved and damaged.
      expect(store.advanceReturn('rt-3011'), isNull); // received
      expect(store.advanceReturn('rt-3011'), isNull); // closed
      final done = store.returns.firstWhere((r) => r.id == 'rt-3011');
      expect(done.status, ReturnStatus.closed);
      expect(done.restocked, isFalse);
      expect(store.productById('prd-011')!.stock, pan.stock);
      expect(store.movements.length, movementsBefore);
      expect(store.advanceReturn('rt-3011'), isNotNull);
      expect(store.productById('prd-011')!.stock, pan.stock);
    });

    test('rejecting releases the claim, rejection closes after receipt', () {
      final store = InventoryStore();
      final order = store.salesOrders.firstWhere((o) => o.id == 'so-2081');
      // 10 pans sold, 1 claimed by seed RT-3011.
      expect(store.returnableQuantity(order, 'prd-011'), 9);

      final created = store.createReturn(
        salesOrderId: order.id,
        items: const [
          ReturnItem(productId: 'prd-011', quantity: 4, unitPrice: 3499),
        ],
        reason: ReturnReason.qualityIssue,
        condition: ReturnCondition.resellable,
      );
      expect(created.error, isNull);
      expect(store.returnableQuantity(order, 'prd-011'), 5);

      expect(store.rejectReturn(created.salesReturn!.id), isNull);
      expect(store.returnableQuantity(order, 'prd-011'), 9);
      expect(store.rejectReturn(created.salesReturn!.id), isNotNull);

      // Once goods are received, rejection is closed.
      expect(store.advanceReturn('rt-3012'), isNull); // restocked (seed)
      expect(store.rejectReturn('rt-3012'), isNotNull);
    });
  });

  group('Customers & Returns screens', () {
    Future<void> pumpScreen(
      WidgetTester tester,
      Widget screen,
      Size size,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: screen)),
      );
      // Let staggered entrances finish; repeating animations never settle.
      await tester.pump(const Duration(seconds: 2));
    }

    for (final width in [360.0, 390.0]) {
      testWidgets('customers screen fits at ${width.toInt()}px',
          (tester) async {
        await pumpScreen(
          tester,
          CustomersScreen(store: InventoryStore(), onOpenReturns: () {}),
          Size(width, 844),
        );
        expect(find.text('Customers'), findsOneWidget);
        expect(find.text('Add customer'), findsOneWidget);
        expect(find.text('Returns'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(ListView).first, const Offset(0, -700));
        await tester.pump(const Duration(milliseconds: 600));
        // Let entrance-delay timers of newly built cards fire.
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: 'scrolled overflow');
      });

      testWidgets('returns screen fits at ${width.toInt()}px', (tester) async {
        await pumpScreen(
          tester,
          ReturnsScreen(store: InventoryStore()),
          Size(width, 844),
        );
        expect(find.text('Returns'), findsOneWidget);
        expect(find.text('New return'), findsOneWidget);
        expect(find.textContaining('RT-3012'), findsOneWidget);
        expect(find.text('Restock & close'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(ListView).first, const Offset(0, -700));
        await tester.pump(const Duration(milliseconds: 600));
        // Let entrance-delay timers of newly built cards fire.
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: 'scrolled overflow');
      });
    }

    testWidgets('customer detail dialog shows rolled-up stats', (tester) async {
      await pumpScreen(
        tester,
        CustomersScreen(store: InventoryStore()),
        const Size(1280, 900),
      );
      await tester.tap(find.text('Al-Noor General Store').first);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Total orders'), findsOneWidget);
      expect(find.text('Total spent'), findsOneWidget);
      expect(find.text('Outstanding'), findsOneWidget);
      expect(find.text('Credit limit used'), findsOneWidget);
      expect(find.textContaining('SO-2078'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('new return dialog blocks over-return quantities',
        (tester) async {
      final store = InventoryStore();
      await pumpScreen(
        tester,
        ReturnsScreen(store: store),
        const Size(1280, 900),
      );
      await tester.tap(find.text('New return'));
      await tester.pump(const Duration(milliseconds: 600));

      // Default order is the shipped SO-2081; 9 of 10 pans can come back.
      await tester.enterText(
        find.byKey(const ValueKey('return-qty-prd-011')),
        '99',
      );
      await tester.pump();
      final returnsBefore = store.returns.length;
      await tester.tap(find.text('Create return'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Max 9'), findsOneWidget);
      expect(store.returns.length, returnsBefore);

      await tester.enterText(
        find.byKey(const ValueKey('return-qty-prd-011')),
        '1',
      );
      await tester.pump();
      await tester.tap(find.text('Create return'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(store.returns.length, returnsBefore + 1);
      expect(store.returns.first.status, ReturnStatus.requested);
      expect(store.returns.first.salesOrderNumber, 'SO-2081');
      expect(tester.takeException(), isNull);
    });
  });
}
