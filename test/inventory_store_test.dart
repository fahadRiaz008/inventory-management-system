import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management_system/data/inventory_store.dart';
import 'package:inventory_management_system/models/models.dart';

void main() {
  group('InventoryStore', () {
    test('seed data has products, suppliers and a positive stock value', () {
      final store = InventoryStore();
      expect(store.products, isNotEmpty);
      expect(store.suppliers, isNotEmpty);
      expect(store.stockValue, greaterThan(0));
      expect(store.totalUnits, greaterThan(0));
    });

    test('stock out reduces stock and is recorded as a movement', () {
      final store = InventoryStore();
      final product = store.products.first;
      final before = product.stock;
      final movementsBefore = store.movements.length;

      final error = store.recordMovement(
        productId: product.id,
        type: MovementType.stockOut,
        quantity: 2,
        reason: 'Test sale',
      );

      expect(error, isNull);
      expect(store.productById(product.id)!.stock, before - 2);
      expect(store.movements.length, movementsBefore + 1);
      expect(store.movements.first.quantity, -2);
    });

    test('stock out beyond available stock is rejected', () {
      final store = InventoryStore();
      final product = store.products.first;
      final error = store.recordMovement(
        productId: product.id,
        type: MovementType.stockOut,
        quantity: product.stock + 1,
        reason: 'Too many',
      );
      expect(error, isNotNull);
      expect(store.productById(product.id)!.stock, product.stock);
    });

    test('adding a product with opening stock creates a stock-in movement', () {
      final store = InventoryStore();
      final product = store.addProduct(
        sku: 'TEST-001',
        name: 'Test Widget',
        categoryId: store.categories.first.id,
        supplierId: store.suppliers.first.id,
        unit: 'pcs',
        costPrice: 100,
        salePrice: 150,
        stock: 10,
        reorderLevel: 3,
      );
      expect(store.skuExists('test-001'), isTrue);
      expect(store.movements.where((m) => m.productId == product.id).length, 1);
    });

    test('supplier with products cannot be deleted', () {
      final store = InventoryStore();
      final supplier = store.suppliers.first;
      expect(store.deleteSupplier(supplier.id), isFalse);
    });

    test('receiving a purchase order adds stock exactly once', () {
      final store = InventoryStore();
      final order = store.openPurchaseOrders.first;
      final item = order.items.first;
      final before = store.productById(item.productId)!.stock;
      final movementsBefore = store.movements.length;

      expect(store.receivePurchaseOrder(order.id), isNull);
      expect(store.productById(item.productId)!.stock, before + item.quantity);
      expect(store.movements.length, movementsBefore + order.items.length);
      expect(
        store.purchaseOrders.firstWhere((o) => o.id == order.id).status,
        PurchaseOrderStatus.received,
      );

      // Second receive is refused — stock must not double.
      expect(store.receivePurchaseOrder(order.id), isNotNull);
      expect(store.productById(item.productId)!.stock, before + item.quantity);
    });

    test('creating and cancelling a purchase order keeps stock untouched', () {
      final store = InventoryStore();
      final product = store.products.first;
      final order = store.createPurchaseOrder(
        supplierId: product.supplierId,
        items: [
          PurchaseOrderItem(
            productId: product.id,
            quantity: 25,
            unitCost: product.costPrice,
          ),
        ],
        expectedAt: DateTime.now().add(const Duration(days: 3)),
      );
      expect(order.number, startsWith('PO-'));
      expect(order.total, 25 * product.costPrice);
      expect(store.cancelPurchaseOrder(order.id), isNull);
      expect(store.productById(product.id)!.stock, product.stock);
      expect(store.receivePurchaseOrder(order.id), isNotNull);
    });

    test('CSV export has a header and one row per product', () {
      final store = InventoryStore();
      final lines = store.productsCsv().split('\n');
      expect(lines.first, startsWith('SKU,Product,Category'));
      expect(lines.length, store.products.length + 1);
    });
  });

  group('Sales orders', () {
    SalesOrder createOrder(
      InventoryStore store,
      List<SalesOrderItem> items, {
      String customer = 'Test Customer',
    }) {
      final result = store.createSalesOrder(
        customerName: customer,
        items: items,
        dueAt: DateTime.now().add(const Duration(days: 3)),
      );
      expect(result.error, isNull);
      return result.order!;
    }

    test('seed sales orders cover every dispatch stage', () {
      final store = InventoryStore();
      final statuses = store.salesOrders.map((o) => o.status).toSet();
      expect(
        statuses,
        containsAll([
          SalesOrderStatus.confirmed,
          SalesOrderStatus.packed,
          SalesOrderStatus.shipped,
          SalesOrderStatus.delivered,
        ]),
      );
      // Seeded shipped/delivered stock is already reflected in seed levels.
      for (final order in store.salesOrders) {
        if (order.status == SalesOrderStatus.shipped ||
            order.status == SalesOrderStatus.delivered) {
          expect(order.stockDeducted, isTrue, reason: order.number);
        }
      }
      expect(store.deliveredSalesRevenue, greaterThan(0));
      expect(store.openSalesOrderValue, greaterThan(0));
    });

    test('creating a sales order validates stock and totals lines', () {
      final store = InventoryStore();
      final mouse = store.productById('prd-001')!;
      final speaker = store.productById('prd-003')!;
      final order = createOrder(store, [
        SalesOrderItem(
          productId: mouse.id,
          quantity: 4,
          unitPrice: mouse.salePrice,
        ),
        SalesOrderItem(
          productId: speaker.id,
          quantity: 2,
          unitPrice: speaker.salePrice,
        ),
      ]);
      expect(order.number, startsWith('SO-'));
      expect(order.status, SalesOrderStatus.confirmed);
      expect(order.total, 4 * mouse.salePrice + 2 * speaker.salePrice);
      expect(order.totalUnits, 6);
      // Nothing leaves the shelf until the order ships.
      expect(store.productById(mouse.id)!.stock, mouse.stock);
      expect(store.productById(speaker.id)!.stock, speaker.stock);
    });

    test('overselling is rejected, duplicate lines included', () {
      final store = InventoryStore();
      final product = store.productById('prd-002')!; // 12 in stock
      final ordersBefore = store.salesOrders.length;

      final single = store.createSalesOrder(
        customerName: 'Too Greedy',
        items: [
          SalesOrderItem(
            productId: product.id,
            quantity: product.stock + 1,
            unitPrice: product.salePrice,
          ),
        ],
        dueAt: DateTime.now().add(const Duration(days: 2)),
      );
      expect(single.order, isNull);
      expect(single.error, contains('in stock'));

      // Two lines that each fit alone but oversell together.
      final split = store.createSalesOrder(
        customerName: 'Split Lines',
        items: [
          SalesOrderItem(
            productId: product.id,
            quantity: product.stock - 2,
            unitPrice: product.salePrice,
          ),
          SalesOrderItem(
            productId: product.id,
            quantity: 3,
            unitPrice: product.salePrice,
          ),
        ],
        dueAt: DateTime.now().add(const Duration(days: 2)),
      );
      expect(split.order, isNull);
      expect(split.error, isNotNull);
      expect(store.salesOrders.length, ordersBefore);
      expect(store.productById(product.id)!.stock, product.stock);
    });

    test('shipping deducts stock exactly once and records movements', () {
      final store = InventoryStore();
      final product = store.productById('prd-001')!;
      final order = createOrder(store, [
        SalesOrderItem(
          productId: product.id,
          quantity: 5,
          unitPrice: product.salePrice,
        ),
      ]);
      final movementsBefore = store.movements.length;

      // Packing touches no stock.
      expect(store.advanceSalesOrder(order.id), isNull);
      expect(store.productById(product.id)!.stock, product.stock);

      // Shipping deducts and logs a stock-out movement for the order.
      expect(store.advanceSalesOrder(order.id), isNull);
      expect(store.productById(product.id)!.stock, product.stock - 5);
      expect(store.movements.length, movementsBefore + 1);
      final movement = store.movements.first;
      expect(movement.type, MovementType.stockOut);
      expect(movement.quantity, -5);
      expect(movement.reason, contains(order.number));
      final shipped = store.salesOrders.firstWhere((o) => o.id == order.id);
      expect(shipped.status, SalesOrderStatus.shipped);
      expect(shipped.stockDeducted, isTrue);
      expect(shipped.shippedAt, isNotNull);

      // Delivering and re-advancing never deduct a second time.
      final revenueBefore = store.deliveredSalesRevenue;
      expect(store.advanceSalesOrder(order.id), isNull);
      expect(store.productById(product.id)!.stock, product.stock - 5);
      expect(store.deliveredSalesRevenue, revenueBefore + order.total);
      expect(store.advanceSalesOrder(order.id), isNotNull);
      expect(store.productById(product.id)!.stock, product.stock - 5);
      expect(store.movements.length, movementsBefore + 1);
    });

    test('advancing a seeded shipped order never re-deducts stock', () {
      final store = InventoryStore();
      final seeded = store.salesOrders.firstWhere(
        (o) => o.status == SalesOrderStatus.shipped,
      );
      final stockBefore = {
        for (final item in seeded.items)
          item.productId: store.productById(item.productId)!.stock,
      };
      final movementsBefore = store.movements.length;

      expect(store.advanceSalesOrder(seeded.id), isNull);
      expect(
        store.salesOrders.firstWhere((o) => o.id == seeded.id).status,
        SalesOrderStatus.delivered,
      );
      for (final item in seeded.items) {
        expect(
          store.productById(item.productId)!.stock,
          stockBefore[item.productId],
        );
      }
      expect(store.movements.length, movementsBefore);
    });

    test('shipping re-checks stock that moved after confirmation', () {
      final store = InventoryStore();
      final product = store.productById('prd-014')!; // 7 in stock
      final order = createOrder(store, [
        SalesOrderItem(
          productId: product.id,
          quantity: product.stock,
          unitPrice: product.salePrice,
        ),
      ]);
      // Another sale takes one unit before this order ships.
      expect(
        store.recordMovement(
          productId: product.id,
          type: MovementType.stockOut,
          quantity: 1,
          reason: 'Retail counter sales',
        ),
        isNull,
      );
      expect(store.advanceSalesOrder(order.id), isNull); // packed
      final error = store.advanceSalesOrder(order.id); // ship attempt
      expect(error, contains('in stock'));
      expect(
        store.salesOrders.firstWhere((o) => o.id == order.id).status,
        SalesOrderStatus.packed,
      );
      expect(store.productById(product.id)!.stock, product.stock - 1);
    });

    test('cancelling before shipping touches no stock', () {
      final store = InventoryStore();
      final product = store.productById('prd-001')!;
      final order = createOrder(store, [
        SalesOrderItem(
          productId: product.id,
          quantity: 3,
          unitPrice: product.salePrice,
        ),
      ]);
      expect(store.advanceSalesOrder(order.id), isNull); // packed
      expect(store.cancelSalesOrder(order.id), isNull);
      expect(
        store.salesOrders.firstWhere((o) => o.id == order.id).status,
        SalesOrderStatus.cancelled,
      );
      expect(store.productById(product.id)!.stock, product.stock);
      // A cancelled order cannot advance or cancel again.
      expect(store.advanceSalesOrder(order.id), isNotNull);
      expect(store.cancelSalesOrder(order.id), isNotNull);
      expect(store.productById(product.id)!.stock, product.stock);
    });

    test('cancelling after shipping is blocked', () {
      final store = InventoryStore();
      final product = store.productById('prd-001')!;
      final order = createOrder(store, [
        SalesOrderItem(
          productId: product.id,
          quantity: 3,
          unitPrice: product.salePrice,
        ),
      ]);
      expect(store.advanceSalesOrder(order.id), isNull); // packed
      expect(store.advanceSalesOrder(order.id), isNull); // shipped
      expect(store.productById(product.id)!.stock, product.stock - 3);

      final error = store.cancelSalesOrder(order.id);
      expect(error, contains('already shipped'));
      expect(
        store.salesOrders.firstWhere((o) => o.id == order.id).status,
        SalesOrderStatus.shipped,
      );
      expect(store.productById(product.id)!.stock, product.stock - 3);

      // Delivery still completes normally afterwards.
      expect(store.advanceSalesOrder(order.id), isNull);
      expect(store.cancelSalesOrder(order.id), isNotNull);
      expect(store.productById(product.id)!.stock, product.stock - 3);
    });
  });
}
