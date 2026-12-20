import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'inventory_store.dart';
import 'remote_sync.dart';

double _num(Object? v) => v == null ? 0 : double.parse(v.toString());
int _int(Object? v) => v == null ? 0 : int.parse(v.toString().split('.').first);
DateTime _date(Object? v) =>
    v == null ? DateTime.now() : DateTime.parse(v.toString());
DateTime? _dateOrNull(Object? v) =>
    v == null ? null : DateTime.parse(v.toString());

int _color(Object? hex) {
  final s = (hex ?? '#059669').toString().replaceAll('#', '');
  return int.parse('FF$s', radix: 16);
}

/// Loads the whole system from Supabase. Returns null on any failure so
/// the app can fall back to seed data instead of breaking.
Future<InventoryStore?> loadStoreFromSupabase() async {
  try {
    final db = Supabase.instance.client;
    final results = await Future.wait<dynamic>([
      db.from('inv_categories').select().order('name'),
      db.from('inv_suppliers').select().order('name'),
      db.from('inv_products').select().order('name'),
      db
          .from('inv_stock_movements')
          .select()
          .order('created_at', ascending: false)
          .limit(200),
      db.from('inv_purchase_orders').select('*, inv_purchase_order_items(*)'),
      db.from('inv_sales_orders').select('*, inv_sales_order_items(*)'),
      db.from('inv_customers').select().order('name'),
      db.from('inv_returns').select('*, inv_return_items(*)'),
    ]).timeout(const Duration(seconds: 12));

    List<Map<String, dynamic>> rows(int i) =>
        List<Map<String, dynamic>>.from(results[i] as List);

    final categories = [
      for (final r in rows(0))
        Category(
          id: r['id'].toString(),
          name: r['name'].toString(),
          colorValue: _color(r['color']),
        ),
    ];
    final suppliers = [
      for (final r in rows(1))
        Supplier(
          id: r['id'].toString(),
          name: r['name'].toString(),
          contactPerson: (r['contact_person'] ?? '').toString(),
          email: (r['email'] ?? '').toString(),
          phone: (r['phone'] ?? '').toString(),
          city: (r['city'] ?? '').toString(),
          leadTimeDays: _int(r['lead_time_days']),
        ),
    ];
    final products = [
      for (final r in rows(2))
        Product(
          id: r['id'].toString(),
          sku: r['sku'].toString(),
          name: r['name'].toString(),
          categoryId: (r['category_id'] ?? '').toString(),
          supplierId: (r['supplier_id'] ?? '').toString(),
          unit: (r['unit'] ?? 'pcs').toString(),
          costPrice: _num(r['cost_price']),
          salePrice: _num(r['sale_price']),
          stock: _int(r['stock']),
          reorderLevel: _int(r['reorder_level']),
          updatedAt: _date(r['updated_at']),
        ),
    ];
    if (products.isEmpty || categories.isEmpty) return null;

    final movements = [
      for (final r in rows(3))
        StockMovement(
          id: r['id'].toString(),
          productId: r['product_id'].toString(),
          type: switch (r['type']) {
            'out' => MovementType.stockOut,
            'adjustment' => MovementType.adjustment,
            _ => MovementType.stockIn,
          },
          quantity: _int(r['quantity']),
          reason: (r['reason'] ?? '').toString(),
          createdAt: _date(r['created_at']),
        ),
    ];
    final purchaseOrders = [
      for (final r in rows(4))
        PurchaseOrder(
          id: r['id'].toString(),
          number: r['number'].toString(),
          supplierId: r['supplier_id'].toString(),
          items: [
            for (final i in (r['inv_purchase_order_items'] as List? ?? []))
              PurchaseOrderItem(
                productId: (i as Map)['product_id'].toString(),
                quantity: _int(i['quantity']),
                unitCost: _num(i['unit_cost']),
              ),
          ],
          status: PurchaseOrderStatus.values.firstWhere(
            (s) => s.name == r['status'],
            orElse: () => PurchaseOrderStatus.ordered,
          ),
          createdAt: _date(r['created_at']),
          expectedAt: _date(r['expected_at']),
          receivedAt: _dateOrNull(r['received_at']),
        ),
    ];
    final salesOrders = [
      for (final r in rows(5))
        SalesOrder(
          id: r['id'].toString(),
          number: r['number'].toString(),
          customerName: r['customer_name'].toString(),
          customerId: r['customer_id']?.toString(),
          items: [
            for (final i in (r['inv_sales_order_items'] as List? ?? []))
              SalesOrderItem(
                productId: (i as Map)['product_id'].toString(),
                quantity: _int(i['quantity']),
                unitPrice: _num(i['unit_price']),
              ),
          ],
          status: SalesOrderStatus.values.firstWhere(
            (s) => s.name == r['status'],
            orElse: () => SalesOrderStatus.confirmed,
          ),
          createdAt: _date(r['created_at']),
          dueAt: _date(r['due_at']),
          shippedAt: _dateOrNull(r['shipped_at']),
          deliveredAt: _dateOrNull(r['delivered_at']),
          stockDeducted: r['stock_deducted'] == true,
        ),
    ];
    final customers = [
      for (final r in rows(6))
        Customer(
          id: r['id'].toString(),
          name: r['name'].toString(),
          contactPerson: (r['contact_person'] ?? '').toString(),
          email: (r['email'] ?? '').toString(),
          phone: (r['phone'] ?? '').toString(),
          city: (r['city'] ?? '').toString(),
          segment: CustomerSegment.values.firstWhere(
            (s) => s.name == r['segment'],
            orElse: () => CustomerSegment.retail,
          ),
          creditLimit: _num(r['credit_limit']),
        ),
    ];
    final orderNumbers = {for (final o in salesOrders) o.id: o.number};
    final returns = [
      for (final r in rows(7))
        SalesReturn(
          id: r['id'].toString(),
          number: r['number'].toString(),
          salesOrderId: r['sales_order_id'].toString(),
          salesOrderNumber: orderNumbers[r['sales_order_id']] ?? '',
          customerName: (r['customer_name'] ?? '').toString(),
          customerId: r['customer_id']?.toString(),
          items: [
            for (final i in (r['inv_return_items'] as List? ?? []))
              ReturnItem(
                productId: (i as Map)['product_id'].toString(),
                quantity: _int(i['quantity']),
                unitPrice: _num(i['unit_price']),
              ),
          ],
          reason: ReturnReason.values.firstWhere(
            (x) => x.dbValue == r['reason'],
            orElse: () => ReturnReason.other,
          ),
          condition: r['condition'] == 'damaged'
              ? ReturnCondition.damaged
              : ReturnCondition.resellable,
          status: ReturnStatus.values.firstWhere(
            (x) => x.dbValue == r['status'],
            orElse: () => ReturnStatus.requested,
          ),
          createdAt: _date(r['created_at']),
          note: (r['note'] ?? '').toString(),
          restocked: r['restocked'] == true,
        ),
    ];

    RemoteSync.enabled = true;
    return InventoryStore(
      categories: categories,
      suppliers: suppliers,
      products: products,
      movements: movements,
      purchaseOrders: purchaseOrders,
      salesOrders: salesOrders,
      customers: customers,
      returns: returns,
    );
  } catch (_) {
    return null;
  }
}
