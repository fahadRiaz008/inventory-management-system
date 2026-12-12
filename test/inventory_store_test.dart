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
      expect(
        store.movements.where((m) => m.productId == product.id).length,
        1,
      );
    });

    test('supplier with products cannot be deleted', () {
      final store = InventoryStore();
      final supplier = store.suppliers.first;
      expect(store.deleteSupplier(supplier.id), isFalse);
    });

    test('CSV export has a header and one row per product', () {
      final store = InventoryStore();
      final lines = store.productsCsv().split('\n');
      expect(lines.first, startsWith('SKU,Product,Category'));
      expect(lines.length, store.products.length + 1);
    });
  });
}
