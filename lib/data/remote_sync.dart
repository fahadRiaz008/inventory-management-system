import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'inventory_store.dart';

/// Write-through sync to Supabase.
///
/// Enabled only when the store was loaded from Supabase (see
/// remote_loader.dart). Every local change schedules a debounced full
/// upsert — the dataset is small, so this is simple and reliable.
/// Movements sync before products: the DB trigger adjusts stock on
/// movement insert, then the product upsert writes the exact local
/// stock, so nothing is double-counted.
class RemoteSync {
  static bool enabled = false;

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  static bool _isUuid(String id) => _uuid.hasMatch(id);

  static Future<void> syncAll(
    InventoryStore store, {
    required List<String> deletedProductIds,
    required List<String> deletedSupplierIds,
    required List<String> deletedCustomerIds,
  }) async {
    if (!enabled) return;
    try {
      final db = Supabase.instance.client;

      for (final id in deletedProductIds.where(_isUuid)) {
        await db.from('inv_products').delete().eq('id', id);
      }
      for (final id in deletedSupplierIds.where(_isUuid)) {
        await db.from('inv_suppliers').delete().eq('id', id);
      }
      for (final id in deletedCustomerIds.where(_isUuid)) {
        await db.from('inv_customers').delete().eq('id', id);
      }

      await db.from('inv_categories').upsert([
        for (final c in store.categories.where((c) => _isUuid(c.id)))
          {
            'id': c.id,
            'name': c.name,
            'color':
                '#${(c.colorValue & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
          },
      ]);
      await db.from('inv_suppliers').upsert([
        for (final s in store.suppliers.where((s) => _isUuid(s.id))) s.toMap(),
      ]);
      await db.from('inv_customers').upsert([
        for (final c in store.customers.where((c) => _isUuid(c.id))) c.toMap(),
      ]);

      // Movements first (trigger adjusts DB stock), products after
      // (exact local stock wins).
      final movements = store.movements
          .where((m) => _isUuid(m.id) && _isUuid(m.productId))
          .toList();
      if (movements.isNotEmpty) {
        await db.from('inv_stock_movements').upsert([
          for (final m in movements) m.toMap(),
        ]);
      }
      await db.from('inv_products').upsert([
        for (final p in store.products.where((p) => _isUuid(p.id)))
          {
            ...p.toMap(),
            'category_id': _isUuid(p.categoryId) ? p.categoryId : null,
            'supplier_id': _isUuid(p.supplierId) ? p.supplierId : null,
          },
      ]);

      for (final o in store.purchaseOrders.where((o) => _isUuid(o.id))) {
        await db.from('inv_purchase_orders').upsert({
          'id': o.id,
          'number': o.number,
          'supplier_id': o.supplierId,
          'status': o.status.dbValue,
          'expected_at': o.expectedAt.toIso8601String(),
          'received_at': o.receivedAt?.toIso8601String(),
          'created_at': o.createdAt.toIso8601String(),
        });
        await db
            .from('inv_purchase_order_items')
            .delete()
            .eq('purchase_order_id', o.id);
        if (o.items.isNotEmpty) {
          await db.from('inv_purchase_order_items').insert([
            for (final i in o.items) {...i.toMap(), 'purchase_order_id': o.id},
          ]);
        }
      }

      for (final o in store.salesOrders.where((o) => _isUuid(o.id))) {
        await db.from('inv_sales_orders').upsert({
          'id': o.id,
          'number': o.number,
          'customer_name': o.customerName,
          'customer_id': o.customerId != null && _isUuid(o.customerId!)
              ? o.customerId
              : null,
          'status': o.status.dbValue,
          'due_at': o.dueAt.toIso8601String(),
          'shipped_at': o.shippedAt?.toIso8601String(),
          'delivered_at': o.deliveredAt?.toIso8601String(),
          'stock_deducted': o.stockDeducted,
          'created_at': o.createdAt.toIso8601String(),
        });
        await db
            .from('inv_sales_order_items')
            .delete()
            .eq('sales_order_id', o.id);
        if (o.items.isNotEmpty) {
          await db.from('inv_sales_order_items').insert([
            for (final i in o.items) {...i.toMap(), 'sales_order_id': o.id},
          ]);
        }
      }

      for (final r in store.returns.where((r) => _isUuid(r.id))) {
        await db.from('inv_returns').upsert({
          ...r.toMap(),
          'customer_id': r.customerId != null && _isUuid(r.customerId!)
              ? r.customerId
              : null,
          'created_at': r.createdAt.toIso8601String(),
        });
        await db.from('inv_return_items').delete().eq('return_id', r.id);
        if (r.items.isNotEmpty) {
          await db.from('inv_return_items').insert([
            for (final i in r.items) {...i.toMap(), 'return_id': r.id},
          ]);
        }
      }
    } catch (_) {
      // Best effort: local state stays correct; next change retries.
    }
  }
}
