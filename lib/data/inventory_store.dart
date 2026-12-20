import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' hide Category;

import '../models/models.dart';
import 'remote_sync.dart';
import 'seed.dart';

/// Single source of truth for the demo app.
///
/// In demo mode everything lives in memory with realistic seed data so the
/// live link works immediately. The same shapes map 1:1 to the Supabase
/// tables in `supabase/schema.sql` (inv_categories, inv_suppliers,
/// inv_products, inv_stock_movements, inv_purchase_orders,
/// inv_sales_orders, inv_customers, inv_returns) — see
/// [SupabaseInventoryService].
class InventoryStore extends ChangeNotifier {
  InventoryStore({
    List<Category>? categories,
    List<Supplier>? suppliers,
    List<Product>? products,
    List<StockMovement>? movements,
    List<PurchaseOrder>? purchaseOrders,
    List<SalesOrder>? salesOrders,
    List<Customer>? customers,
    List<SalesReturn>? returns,
  }) : categories = categories ?? List.of(SeedData.categories),
       suppliers = suppliers ?? List.of(SeedData.suppliers),
       products = products ?? SeedData.products(),
       movements = movements ?? SeedData.movements(),
       purchaseOrders = purchaseOrders ?? SeedData.purchaseOrders(),
       salesOrders = salesOrders ?? SeedData.salesOrders(),
       customers = customers ?? List.of(SeedData.customers),
       returns = returns ?? SeedData.returns();

  final List<Category> categories;
  final List<Supplier> suppliers;
  final List<Product> products;
  final List<StockMovement> movements;
  final List<PurchaseOrder> purchaseOrders;
  final List<SalesOrder> salesOrders;
  final List<Customer> customers;
  final List<SalesReturn> returns;

  final _random = Random.secure();

  /// UUIDs so new records can be written straight to Supabase.
  String _nextId(String prefix) {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  final List<String> _deletedProductIds = [];
  final List<String> _deletedSupplierIds = [];
  final List<String> _deletedCustomerIds = [];
  Timer? _syncTimer;

  @override
  void notifyListeners() {
    super.notifyListeners();
    if (!RemoteSync.enabled) return;
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(milliseconds: 800), () {
      RemoteSync.syncAll(
        this,
        deletedProductIds: List.of(_deletedProductIds),
        deletedSupplierIds: List.of(_deletedSupplierIds),
        deletedCustomerIds: List.of(_deletedCustomerIds),
      );
      _deletedProductIds.clear();
      _deletedSupplierIds.clear();
      _deletedCustomerIds.clear();
    });
  }

  // ---- lookups -----------------------------------------------------------
  Category categoryById(String id) => categories.firstWhere(
    (c) => c.id == id,
    orElse: () =>
        const Category(id: '', name: 'Uncategorised', colorValue: 0xFF64748B),
  );

  Supplier supplierById(String id) => suppliers.firstWhere(
    (s) => s.id == id,
    orElse: () => const Supplier(
      id: '',
      name: 'Unknown supplier',
      contactPerson: '',
      email: '',
      phone: '',
      city: '',
      leadTimeDays: 0,
    ),
  );

  Product? productById(String id) {
    for (final product in products) {
      if (product.id == id) return product;
    }
    return null;
  }

  // ---- derived stats -----------------------------------------------------
  int get totalUnits => products.fold(0, (sum, p) => sum + p.stock);
  double get stockValue => products.fold(0, (sum, p) => sum + p.stockValue);
  double get retailValue => products.fold(0, (sum, p) => sum + p.retailValue);
  List<Product> get lowStockProducts =>
      products.where((p) => p.isLowStock || p.isOutOfStock).toList()
        ..sort((a, b) => a.stock.compareTo(b.stock));
  int get outOfStockCount => products.where((p) => p.isOutOfStock).length;

  Map<Category, double> get valueByCategory {
    final result = <Category, double>{for (final c in categories) c: 0};
    for (final product in products) {
      final category = categoryById(product.categoryId);
      result[category] = (result[category] ?? 0) + product.stockValue;
    }
    return result;
  }

  List<StockMovement> get recentMovements =>
      List.of(movements)..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  int productCountForSupplier(String supplierId) =>
      products.where((p) => p.supplierId == supplierId).length;

  double stockValueForSupplier(String supplierId) => products
      .where((p) => p.supplierId == supplierId)
      .fold(0, (sum, p) => sum + p.stockValue);

  bool skuExists(String sku, {String? exceptProductId}) => products.any(
    (p) =>
        p.sku.toLowerCase() == sku.trim().toLowerCase() &&
        p.id != exceptProductId,
  );

  // ---- products ----------------------------------------------------------
  Product addProduct({
    required String sku,
    required String name,
    required String categoryId,
    required String supplierId,
    required String unit,
    required double costPrice,
    required double salePrice,
    required int stock,
    required int reorderLevel,
  }) {
    final product = Product(
      id: _nextId('prd'),
      sku: sku.trim(),
      name: name.trim(),
      categoryId: categoryId,
      supplierId: supplierId,
      unit: unit.trim().isEmpty ? 'pcs' : unit.trim(),
      costPrice: costPrice,
      salePrice: salePrice,
      stock: stock,
      reorderLevel: reorderLevel,
      updatedAt: DateTime.now(),
    );
    products.insert(0, product);
    if (stock > 0) {
      movements.insert(
        0,
        StockMovement(
          id: _nextId('mov'),
          productId: product.id,
          type: MovementType.stockIn,
          quantity: stock,
          reason: 'Opening stock',
          createdAt: DateTime.now(),
        ),
      );
    }
    notifyListeners();
    return product;
  }

  void updateProduct(Product updated) {
    final index = products.indexWhere((p) => p.id == updated.id);
    if (index < 0) return;
    products[index] = updated.copyWith(updatedAt: DateTime.now());
    notifyListeners();
  }

  void deleteProduct(String id) {
    _deletedProductIds.add(id);
    products.removeWhere((p) => p.id == id);
    movements.removeWhere((m) => m.productId == id);
    notifyListeners();
  }

  // ---- suppliers ---------------------------------------------------------
  Supplier addSupplier({
    required String name,
    required String contactPerson,
    required String email,
    required String phone,
    required String city,
    required int leadTimeDays,
  }) {
    final supplier = Supplier(
      id: _nextId('sup'),
      name: name.trim(),
      contactPerson: contactPerson.trim(),
      email: email.trim(),
      phone: phone.trim(),
      city: city.trim(),
      leadTimeDays: leadTimeDays,
    );
    suppliers.insert(0, supplier);
    notifyListeners();
    return supplier;
  }

  void updateSupplier(Supplier updated) {
    final index = suppliers.indexWhere((s) => s.id == updated.id);
    if (index < 0) return;
    suppliers[index] = updated;
    notifyListeners();
  }

  /// Returns false when products still reference this supplier.
  bool deleteSupplier(String id) {
    if (productCountForSupplier(id) > 0) return false;
    _deletedSupplierIds.add(id);
    suppliers.removeWhere((s) => s.id == id);
    notifyListeners();
    return true;
  }

  // ---- categories --------------------------------------------------------
  Category addCategory(String name) {
    const palette = [
      0xFF4F46E5,
      0xFF16A34A,
      0xFFF59E0B,
      0xFF0EA5A4,
      0xFFDB2777,
      0xFF0284C7,
    ];
    final category = Category(
      id: _nextId('cat'),
      name: name.trim(),
      colorValue: palette[categories.length % palette.length],
    );
    categories.add(category);
    notifyListeners();
    return category;
  }

  // ---- stock movements ---------------------------------------------------
  /// Records a movement and applies it to the product stock.
  /// Returns an error message, or null on success.
  String? recordMovement({
    required String productId,
    required MovementType type,
    required int quantity,
    required String reason,
  }) {
    final product = productById(productId);
    if (product == null) return 'Product not found.';
    if (quantity <= 0) return 'Quantity must be greater than zero.';

    final signed = switch (type) {
      MovementType.stockIn => quantity,
      MovementType.stockOut => -quantity,
      MovementType.adjustment => quantity,
    };
    final newStock = product.stock + signed;
    if (newStock < 0) {
      return 'Only ${product.stock} ${product.unit} in stock — cannot remove $quantity.';
    }

    movements.insert(
      0,
      StockMovement(
        id: _nextId('mov'),
        productId: productId,
        type: type,
        quantity: signed,
        reason: reason.trim().isEmpty ? type.label : reason.trim(),
        createdAt: DateTime.now(),
      ),
    );
    final index = products.indexWhere((p) => p.id == productId);
    products[index] = product.copyWith(
      stock: newStock,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    return null;
  }

  // ---- purchase orders ---------------------------------------------------
  List<PurchaseOrder> get openPurchaseOrders =>
      purchaseOrders.where((o) => o.isOpen).toList()
        ..sort((a, b) => a.expectedAt.compareTo(b.expectedAt));
  double get openPurchaseOrderValue =>
      openPurchaseOrders.fold(0, (sum, o) => sum + o.total);
  int get overduePurchaseOrderCount =>
      purchaseOrders.where((o) => o.isOverdue).length;

  PurchaseOrder createPurchaseOrder({
    required String supplierId,
    required List<PurchaseOrderItem> items,
    required DateTime expectedAt,
  }) {
    final nextNumber = 1046 + purchaseOrders.length;
    final order = PurchaseOrder(
      id: _nextId('po-new'),
      number: 'PO-$nextNumber',
      supplierId: supplierId,
      items: List.of(items),
      status: PurchaseOrderStatus.ordered,
      createdAt: DateTime.now(),
      expectedAt: expectedAt,
    );
    purchaseOrders.insert(0, order);
    notifyListeners();
    return order;
  }

  /// Marks an open order received: every line lands in stock and is
  /// recorded as a stock-in movement, exactly once.
  String? receivePurchaseOrder(String id) {
    final index = purchaseOrders.indexWhere((o) => o.id == id);
    if (index < 0) return 'Purchase order not found.';
    final order = purchaseOrders[index];
    if (!order.isOpen) {
      return '${order.number} is already ${order.status.label.toLowerCase()}.';
    }
    for (final item in order.items) {
      final product = productById(item.productId);
      if (product == null) continue;
      final productIndex = products.indexWhere((p) => p.id == product.id);
      products[productIndex] = product.copyWith(
        stock: product.stock + item.quantity,
        updatedAt: DateTime.now(),
      );
      movements.insert(
        0,
        StockMovement(
          id: _nextId('mov'),
          productId: product.id,
          type: MovementType.stockIn,
          quantity: item.quantity,
          reason: 'Purchase order ${order.number} received',
          createdAt: DateTime.now(),
        ),
      );
    }
    purchaseOrders[index] = order.copyWith(
      status: PurchaseOrderStatus.received,
      receivedAt: DateTime.now(),
    );
    notifyListeners();
    return null;
  }

  String? cancelPurchaseOrder(String id) {
    final index = purchaseOrders.indexWhere((o) => o.id == id);
    if (index < 0) return 'Purchase order not found.';
    final order = purchaseOrders[index];
    if (!order.isOpen) {
      return '${order.number} is already ${order.status.label.toLowerCase()}.';
    }
    purchaseOrders[index] = order.copyWith(
      status: PurchaseOrderStatus.cancelled,
    );
    notifyListeners();
    return null;
  }

  // ---- sales orders ------------------------------------------------------
  List<SalesOrder> get openSalesOrders =>
      salesOrders.where((o) => o.isOpen).toList()
        ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
  double get openSalesOrderValue =>
      openSalesOrders.fold(0, (sum, o) => sum + o.total);
  double get deliveredSalesRevenue => salesOrders
      .where((o) => o.status == SalesOrderStatus.delivered)
      .fold(0, (sum, o) => sum + o.total);
  int get overdueSalesOrderCount =>
      salesOrders.where((o) => o.isOverdue).length;

  /// Aggregated quantity per product, so duplicate lines for one product
  /// are validated against stock as a whole, not line by line.
  Map<String, int> _quantitiesByProduct(List<SalesOrderItem> items) {
    final totals = <String, int>{};
    for (final item in items) {
      totals[item.productId] = (totals[item.productId] ?? 0) + item.quantity;
    }
    return totals;
  }

  /// Returns a clear error when [items] cannot be fulfilled from the
  /// stock currently on hand, or null when every line fits.
  String? _salesStockError(List<SalesOrderItem> items) {
    for (final entry in _quantitiesByProduct(items).entries) {
      final product = productById(entry.key);
      if (product == null) return 'One of the products no longer exists.';
      if (entry.value > product.stock) {
        return 'Only ${product.stock} ${product.unit} of ${product.name} '
            'in stock — cannot order ${entry.value}.';
      }
    }
    return null;
  }

  /// Creates a confirmed sales order. Stock is validated up front but not
  /// touched until the order ships. Returns the order, or an error
  /// message explaining why it was rejected (e.g. overselling stock).
  ({SalesOrder? order, String? error}) createSalesOrder({
    required String customerName,
    String? customerId,
    required List<SalesOrderItem> items,
    required DateTime dueAt,
  }) {
    // A linked customer is the source of truth for the name snapshot;
    // walk-in orders keep the typed name and no link.
    final linked = customerId == null ? null : customerById(customerId);
    if (customerId != null && linked == null) {
      return (order: null, error: 'That customer no longer exists.');
    }
    final effectiveName = linked?.name ?? customerName.trim();
    if (effectiveName.isEmpty) {
      return (order: null, error: 'Enter the customer name.');
    }
    if (items.isEmpty) {
      return (order: null, error: 'Add at least one product line.');
    }
    for (final item in items) {
      if (item.quantity <= 0) {
        return (order: null, error: 'Every quantity must be above zero.');
      }
      if (item.unitPrice < 0) {
        return (order: null, error: 'Unit prices cannot be negative.');
      }
    }
    final stockError = _salesStockError(items);
    if (stockError != null) return (order: null, error: stockError);

    var highest = 2000;
    for (final existing in salesOrders) {
      final parsed = int.tryParse(existing.number.replaceAll('SO-', ''));
      if (parsed != null && parsed > highest) highest = parsed;
    }
    final order = SalesOrder(
      id: _nextId('so-new'),
      number: 'SO-${highest + 1}',
      customerName: effectiveName,
      customerId: linked?.id,
      items: List.of(items),
      status: SalesOrderStatus.confirmed,
      createdAt: DateTime.now(),
      dueAt: dueAt,
    );
    salesOrders.insert(0, order);
    notifyListeners();
    return (order: order, error: null);
  }

  /// Advances an order one stage: Confirmed → Packed → Shipped →
  /// Delivered. Shipping is the moment stock leaves the shelf: every
  /// line is deducted and recorded as a stock-out movement, exactly
  /// once (guarded by [SalesOrder.stockDeducted]).
  String? advanceSalesOrder(String id) {
    final index = salesOrders.indexWhere((o) => o.id == id);
    if (index < 0) return 'Sales order not found.';
    final order = salesOrders[index];
    final next = order.status.next;
    if (next == null) {
      return '${order.number} is already ${order.status.label.toLowerCase()}.';
    }

    if (next == SalesOrderStatus.shipped && !order.stockDeducted) {
      // Stock may have moved since the order was confirmed — re-check
      // before anything leaves the shelf.
      final stockError = _salesStockError(order.items);
      if (stockError != null) return stockError;
      for (final entry in _quantitiesByProduct(order.items).entries) {
        final product = productById(entry.key)!;
        final productIndex = products.indexWhere((p) => p.id == product.id);
        products[productIndex] = product.copyWith(
          stock: product.stock - entry.value,
          updatedAt: DateTime.now(),
        );
        movements.insert(
          0,
          StockMovement(
            id: _nextId('mov'),
            productId: product.id,
            type: MovementType.stockOut,
            quantity: -entry.value,
            reason: 'Sales order ${order.number} shipped',
            createdAt: DateTime.now(),
          ),
        );
      }
    }

    salesOrders[index] = order.copyWith(
      status: next,
      shippedAt: next == SalesOrderStatus.shipped ? DateTime.now() : null,
      deliveredAt: next == SalesOrderStatus.delivered ? DateTime.now() : null,
      stockDeducted: order.stockDeducted || next == SalesOrderStatus.shipped,
    );
    notifyListeners();
    return null;
  }

  /// Cancels an order before it ships. No stock has left the shelf yet,
  /// so nothing needs restoring; once shipped, cancellation is closed.
  String? cancelSalesOrder(String id) {
    final index = salesOrders.indexWhere((o) => o.id == id);
    if (index < 0) return 'Sales order not found.';
    final order = salesOrders[index];
    if (order.status == SalesOrderStatus.cancelled) {
      return '${order.number} is already cancelled.';
    }
    if (!order.canCancel) {
      return '${order.number} has already shipped and cannot be cancelled.';
    }
    salesOrders[index] = order.copyWith(status: SalesOrderStatus.cancelled);
    notifyListeners();
    return null;
  }

  // ---- customers ---------------------------------------------------------
  Customer? customerById(String id) {
    for (final customer in customers) {
      if (customer.id == id) return customer;
    }
    return null;
  }

  bool customerEmailExists(String email, {String? exceptCustomerId}) =>
      email.trim().isNotEmpty &&
      customers.any(
        (c) =>
            c.email.toLowerCase() == email.trim().toLowerCase() &&
            c.id != exceptCustomerId,
      );

  /// Orders belonging to a customer: linked by id, with a name match as
  /// fallback so older orders placed before the Customers module (or as
  /// walk-ins under the same name) still count towards their history.
  List<SalesOrder> salesOrdersForCustomer(Customer customer) =>
      salesOrders
          .where(
            (o) =>
                o.customerId == customer.id ||
                (o.customerId == null &&
                    o.customerName.toLowerCase() ==
                        customer.name.toLowerCase()),
          )
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<SalesReturn> returnsForCustomer(Customer customer) =>
      returns
          .where(
            (r) =>
                r.customerId == customer.id ||
                (r.customerId == null &&
                    r.customerName.toLowerCase() ==
                        customer.name.toLowerCase()),
          )
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  int orderCountForCustomer(Customer customer) =>
      salesOrdersForCustomer(customer)
          .where((o) => o.status != SalesOrderStatus.cancelled)
          .length;

  /// Delivered revenue from this customer — what they have actually spent.
  double totalSpentForCustomer(Customer customer) =>
      salesOrdersForCustomer(customer)
          .where((o) => o.status == SalesOrderStatus.delivered)
          .fold(0, (sum, o) => sum + o.total);

  /// Open-order value still travelling to this customer.
  double outstandingForCustomer(Customer customer) =>
      salesOrdersForCustomer(customer)
          .where((o) => o.isOpen)
          .fold(0, (sum, o) => sum + o.total);

  double returnsValueForCustomer(Customer customer) =>
      returnsForCustomer(customer)
          .where((r) => r.status != ReturnStatus.rejected)
          .fold(0, (sum, r) => sum + r.total);

  double get totalOutstanding =>
      openSalesOrders.fold(0, (sum, o) => sum + o.total);

  Customer addCustomer({
    required String name,
    required String contactPerson,
    required String email,
    required String phone,
    required String city,
    required CustomerSegment segment,
    required double creditLimit,
  }) {
    final customer = Customer(
      id: _nextId('cus-new'),
      name: name.trim(),
      contactPerson: contactPerson.trim(),
      email: email.trim(),
      phone: phone.trim(),
      city: city.trim(),
      segment: segment,
      creditLimit: creditLimit,
    );
    customers.insert(0, customer);
    notifyListeners();
    return customer;
  }

  void updateCustomer(Customer updated) {
    final index = customers.indexWhere((c) => c.id == updated.id);
    if (index < 0) return;
    customers[index] = updated;
    notifyListeners();
  }

  /// Returns false when orders or returns still reference this customer —
  /// their history must stay attached to a real record.
  bool deleteCustomer(String id) {
    final customer = customerById(id);
    if (customer == null) return false;
    if (salesOrdersForCustomer(customer).isNotEmpty ||
        returnsForCustomer(customer).isNotEmpty) {
      return false;
    }
    _deletedCustomerIds.add(id);
    customers.removeWhere((c) => c.id == id);
    notifyListeners();
    return true;
  }

  // ---- returns -----------------------------------------------------------
  List<SalesReturn> get openReturns =>
      returns.where((r) => r.isOpen).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Value of every return that was not rejected.
  double get returnsValue => returns
      .where((r) => r.status != ReturnStatus.rejected)
      .fold(0, (sum, r) => sum + r.total);

  double get openReturnsValue => openReturns.fold(0, (sum, r) => sum + r.total);

  double get restockedReturnsValue => returns
      .where((r) => r.status == ReturnStatus.restocked)
      .fold(0, (sum, r) => sum + r.total);

  /// Orders a return can still be raised against.
  List<SalesOrder> get returnableOrders =>
      salesOrders
          .where(
            (o) =>
                o.status == SalesOrderStatus.shipped ||
                o.status == SalesOrderStatus.delivered,
          )
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Units of [productId] on [order] that can still come back: what was
  /// sold minus everything already claimed by earlier returns (rejected
  /// returns release their claim).
  int returnableQuantity(SalesOrder order, String productId) {
    final sold = order.items
        .where((item) => item.productId == productId)
        .fold(0, (sum, item) => sum + item.quantity);
    var claimed = 0;
    for (final existing in returns) {
      if (existing.salesOrderId != order.id ||
          existing.status == ReturnStatus.rejected) {
        continue;
      }
      claimed += existing.items
          .where((item) => item.productId == productId)
          .fold(0, (sum, item) => sum + item.quantity);
    }
    return sold - claimed;
  }

  /// Creates a return against a shipped/delivered sales order. Unit
  /// prices are copied from the original order lines, and quantities are
  /// validated against what can still come back, so a customer can never
  /// return more than they bought. Stock is untouched until the return
  /// is received and restocked.
  ({SalesReturn? salesReturn, String? error}) createReturn({
    required String salesOrderId,
    required List<ReturnItem> items,
    required ReturnReason reason,
    required ReturnCondition condition,
    String note = '',
  }) {
    SalesOrder? order;
    for (final candidate in salesOrders) {
      if (candidate.id == salesOrderId) order = candidate;
    }
    if (order == null) {
      return (salesReturn: null, error: 'Sales order not found.');
    }
    if (order.status != SalesOrderStatus.shipped &&
        order.status != SalesOrderStatus.delivered) {
      return (
        salesReturn: null,
        error:
            '${order.number} has not shipped yet — only shipped or '
            'delivered orders can be returned.',
      );
    }
    final wanted = <String, int>{};
    for (final item in items) {
      if (item.quantity < 0) {
        return (salesReturn: null, error: 'Quantities cannot be negative.');
      }
      if (item.quantity == 0) continue;
      wanted[item.productId] = (wanted[item.productId] ?? 0) + item.quantity;
    }
    if (wanted.isEmpty) {
      return (
        salesReturn: null,
        error: 'Enter a quantity for at least one product.',
      );
    }
    final lines = <ReturnItem>[];
    for (final entry in wanted.entries) {
      final orderLine = order.items
          .where((item) => item.productId == entry.key)
          .firstOrNull;
      if (orderLine == null) {
        return (
          salesReturn: null,
          error: 'One of the products was not on ${order.number}.',
        );
      }
      final returnable = returnableQuantity(order, entry.key);
      if (entry.value > returnable) {
        final productName = productById(entry.key)?.name ?? 'that product';
        return (
          salesReturn: null,
          error:
              'Only $returnable of $productName can still be returned '
              'from ${order.number} — cannot return ${entry.value}.',
        );
      }
      lines.add(
        ReturnItem(
          productId: entry.key,
          quantity: entry.value,
          unitPrice: orderLine.unitPrice,
        ),
      );
    }

    var highest = 3000;
    for (final existing in returns) {
      final parsed = int.tryParse(existing.number.replaceAll('RT-', ''));
      if (parsed != null && parsed > highest) highest = parsed;
    }
    final salesReturn = SalesReturn(
      id: _nextId('rt-new'),
      number: 'RT-${highest + 1}',
      salesOrderId: order.id,
      salesOrderNumber: order.number,
      customerName: order.customerName,
      customerId: order.customerId,
      items: lines,
      reason: reason,
      condition: condition,
      status: ReturnStatus.requested,
      createdAt: DateTime.now(),
      note: note.trim(),
    );
    returns.insert(0, salesReturn);
    notifyListeners();
    return (salesReturn: salesReturn, error: null);
  }

  /// Advances a return one stage along the Aurora Return Loop:
  /// Requested → Approved → Received → Restocked (resellable) or Closed
  /// (damaged). The final step is where stock moves: resellable units
  /// land back on the shelf with a stock-in movement, exactly once
  /// (guarded by [SalesReturn.restocked]); damaged units never restock.
  String? advanceReturn(String id) {
    final index = returns.indexWhere((r) => r.id == id);
    if (index < 0) return 'Return not found.';
    final salesReturn = returns[index];
    final next = salesReturn.status.nextFor(salesReturn.condition);
    if (next == null) {
      return '${salesReturn.number} is already '
          '${salesReturn.status.label.toLowerCase()}.';
    }

    var restocked = salesReturn.restocked;
    if (next == ReturnStatus.restocked && !restocked) {
      final quantities = <String, int>{};
      for (final item in salesReturn.items) {
        quantities[item.productId] =
            (quantities[item.productId] ?? 0) + item.quantity;
      }
      for (final entry in quantities.entries) {
        final product = productById(entry.key);
        if (product == null) continue;
        final productIndex = products.indexWhere((p) => p.id == product.id);
        products[productIndex] = product.copyWith(
          stock: product.stock + entry.value,
          updatedAt: DateTime.now(),
        );
        movements.insert(
          0,
          StockMovement(
            id: _nextId('mov'),
            productId: product.id,
            type: MovementType.stockIn,
            quantity: entry.value,
            reason:
                'Return ${salesReturn.number} restocked '
                '(${salesReturn.salesOrderNumber})',
            createdAt: DateTime.now(),
          ),
        );
      }
      restocked = true;
    }

    returns[index] = salesReturn.copyWith(status: next, restocked: restocked);
    notifyListeners();
    return null;
  }

  /// Rejects a return before the goods arrive. No stock has moved, and
  /// the claimed quantities become returnable again.
  String? rejectReturn(String id) {
    final index = returns.indexWhere((r) => r.id == id);
    if (index < 0) return 'Return not found.';
    final salesReturn = returns[index];
    if (!salesReturn.canReject) {
      return '${salesReturn.number} is already '
          '${salesReturn.status.label.toLowerCase()} and cannot be rejected.';
    }
    returns[index] = salesReturn.copyWith(status: ReturnStatus.rejected);
    notifyListeners();
    return null;
  }

  // ---- reports -----------------------------------------------------------
  String productsCsv() {
    String esc(Object value) => '"${value.toString().replaceAll('"', '""')}"';
    final rows = <String>[
      'SKU,Product,Category,Supplier,Unit,Cost Price,Sale Price,Stock,Reorder Level,Stock Value,Status',
      for (final p in products)
        [
          esc(p.sku),
          esc(p.name),
          esc(categoryById(p.categoryId).name),
          esc(supplierById(p.supplierId).name),
          esc(p.unit),
          p.costPrice.toStringAsFixed(2),
          p.salePrice.toStringAsFixed(2),
          p.stock,
          p.reorderLevel,
          p.stockValue.toStringAsFixed(2),
          esc(p.statusLabel),
        ].join(','),
    ];
    return rows.join('\n');
  }
}
