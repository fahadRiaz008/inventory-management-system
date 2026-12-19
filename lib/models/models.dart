enum MovementType { stockIn, stockOut, adjustment }

extension MovementTypeLabel on MovementType {
  String get label => switch (this) {
        MovementType.stockIn => 'Stock In',
        MovementType.stockOut => 'Stock Out',
        MovementType.adjustment => 'Adjustment',
      };

  String get dbValue => switch (this) {
        MovementType.stockIn => 'in',
        MovementType.stockOut => 'out',
        MovementType.adjustment => 'adjustment',
      };
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.colorValue,
  });

  final String id;
  final String name;
  final int colorValue;

  Map<String, dynamic> toMap() => {'id': id, 'name': name};
}

class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    required this.contactPerson,
    required this.email,
    required this.phone,
    required this.city,
    required this.leadTimeDays,
  });

  final String id;
  final String name;
  final String contactPerson;
  final String email;
  final String phone;
  final String city;
  final int leadTimeDays;

  Supplier copyWith({
    String? name,
    String? contactPerson,
    String? email,
    String? phone,
    String? city,
    int? leadTimeDays,
  }) {
    return Supplier(
      id: id,
      name: name ?? this.name,
      contactPerson: contactPerson ?? this.contactPerson,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      leadTimeDays: leadTimeDays ?? this.leadTimeDays,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'contact_person': contactPerson,
        'email': email,
        'phone': phone,
        'city': city,
        'lead_time_days': leadTimeDays,
      };
}

class Product {
  const Product({
    required this.id,
    required this.sku,
    required this.name,
    required this.categoryId,
    required this.supplierId,
    required this.unit,
    required this.costPrice,
    required this.salePrice,
    required this.stock,
    required this.reorderLevel,
    required this.updatedAt,
  });

  final String id;
  final String sku;
  final String name;
  final String categoryId;
  final String supplierId;
  final String unit;
  final double costPrice;
  final double salePrice;
  final int stock;
  final int reorderLevel;
  final DateTime updatedAt;

  double get stockValue => stock * costPrice;
  double get retailValue => stock * salePrice;
  double get marginPercent =>
      costPrice <= 0 ? 0 : ((salePrice - costPrice) / costPrice) * 100;
  bool get isOutOfStock => stock <= 0;
  bool get isLowStock => stock > 0 && stock <= reorderLevel;

  String get statusLabel =>
      isOutOfStock ? 'Out of stock' : (isLowStock ? 'Low stock' : 'In stock');

  Product copyWith({
    String? sku,
    String? name,
    String? categoryId,
    String? supplierId,
    String? unit,
    double? costPrice,
    double? salePrice,
    int? stock,
    int? reorderLevel,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      supplierId: supplierId ?? this.supplierId,
      unit: unit ?? this.unit,
      costPrice: costPrice ?? this.costPrice,
      salePrice: salePrice ?? this.salePrice,
      stock: stock ?? this.stock,
      reorderLevel: reorderLevel ?? this.reorderLevel,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'sku': sku,
        'name': name,
        'category_id': categoryId,
        'supplier_id': supplierId,
        'unit': unit,
        'cost_price': costPrice,
        'sale_price': salePrice,
        'stock': stock,
        'reorder_level': reorderLevel,
      };
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.type,
    required this.quantity,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String productId;
  final MovementType type;

  /// Signed quantity: positive adds stock, negative removes it.
  final int quantity;
  final String reason;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'id': id,
        'product_id': productId,
        'type': type.dbValue,
        'quantity': quantity,
        'reason': reason,
        'created_at': createdAt.toIso8601String(),
      };
}

enum PurchaseOrderStatus { ordered, received, cancelled }

extension PurchaseOrderStatusLabel on PurchaseOrderStatus {
  String get label => switch (this) {
        PurchaseOrderStatus.ordered => 'Ordered',
        PurchaseOrderStatus.received => 'Received',
        PurchaseOrderStatus.cancelled => 'Cancelled',
      };

  String get dbValue => name;

  /// 0..1 progress for the Aurora Pipeline timeline.
  double get pipelineProgress => switch (this) {
        PurchaseOrderStatus.ordered => 0.5,
        PurchaseOrderStatus.received => 1,
        PurchaseOrderStatus.cancelled => 0,
      };
}

class PurchaseOrderItem {
  const PurchaseOrderItem({
    required this.productId,
    required this.quantity,
    required this.unitCost,
  });

  final String productId;
  final int quantity;
  final double unitCost;

  double get lineTotal => quantity * unitCost;

  Map<String, dynamic> toMap() => {
        'product_id': productId,
        'quantity': quantity,
        'unit_cost': unitCost,
      };
}

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.number,
    required this.supplierId,
    required this.items,
    required this.status,
    required this.createdAt,
    required this.expectedAt,
    this.receivedAt,
  });

  final String id;
  final String number;
  final String supplierId;
  final List<PurchaseOrderItem> items;
  final PurchaseOrderStatus status;
  final DateTime createdAt;
  final DateTime expectedAt;
  final DateTime? receivedAt;

  double get total => items.fold(0, (sum, item) => sum + item.lineTotal);
  int get totalUnits => items.fold(0, (sum, item) => sum + item.quantity);
  bool get isOpen => status == PurchaseOrderStatus.ordered;
  bool get isOverdue => isOpen && expectedAt.isBefore(DateTime.now());

  PurchaseOrder copyWith({PurchaseOrderStatus? status, DateTime? receivedAt}) {
    return PurchaseOrder(
      id: id,
      number: number,
      supplierId: supplierId,
      items: items,
      status: status ?? this.status,
      createdAt: createdAt,
      expectedAt: expectedAt,
      receivedAt: receivedAt ?? this.receivedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'number': number,
        'supplier_id': supplierId,
        'status': status.dbValue,
        'expected_at': expectedAt.toIso8601String(),
        'received_at': receivedAt?.toIso8601String(),
      };
}

enum SalesOrderStatus { confirmed, packed, shipped, delivered, cancelled }

extension SalesOrderStatusLabel on SalesOrderStatus {
  String get label => switch (this) {
        SalesOrderStatus.confirmed => 'Confirmed',
        SalesOrderStatus.packed => 'Packed',
        SalesOrderStatus.shipped => 'Shipped',
        SalesOrderStatus.delivered => 'Delivered',
        SalesOrderStatus.cancelled => 'Cancelled',
      };

  String get dbValue => name;

  /// Position on the Aurora Dispatch track (0..3), or -1 when cancelled.
  int get stageIndex => switch (this) {
        SalesOrderStatus.confirmed => 0,
        SalesOrderStatus.packed => 1,
        SalesOrderStatus.shipped => 2,
        SalesOrderStatus.delivered => 3,
        SalesOrderStatus.cancelled => -1,
      };

  /// 0..1 progress for the Aurora Dispatch track.
  double get dispatchProgress => stageIndex < 0 ? 0 : stageIndex / 3;

  /// The next stage when advancing, or null at a terminal status.
  SalesOrderStatus? get next => switch (this) {
        SalesOrderStatus.confirmed => SalesOrderStatus.packed,
        SalesOrderStatus.packed => SalesOrderStatus.shipped,
        SalesOrderStatus.shipped => SalesOrderStatus.delivered,
        SalesOrderStatus.delivered => null,
        SalesOrderStatus.cancelled => null,
      };
}

class SalesOrderItem {
  const SalesOrderItem({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });

  final String productId;
  final int quantity;
  final double unitPrice;

  double get lineTotal => quantity * unitPrice;

  Map<String, dynamic> toMap() => {
        'product_id': productId,
        'quantity': quantity,
        'unit_price': unitPrice,
      };
}

class SalesOrder {
  const SalesOrder({
    required this.id,
    required this.number,
    required this.customerName,
    this.customerId,
    required this.items,
    required this.status,
    required this.createdAt,
    required this.dueAt,
    this.shippedAt,
    this.deliveredAt,
    this.stockDeducted = false,
  });

  final String id;
  final String number;

  /// Snapshot of the buyer's name at order time. Kept alongside
  /// [customerId] so walk-in orders and older seed orders (which predate
  /// the Customers module) still display correctly.
  final String customerName;

  /// Linked customer record, when the order was placed for a known
  /// customer. Null for walk-in / typed-name orders.
  final String? customerId;
  final List<SalesOrderItem> items;
  final SalesOrderStatus status;
  final DateTime createdAt;
  final DateTime dueAt;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;

  /// True once the shipped units have left stock. Guards the deduction so
  /// it happens exactly once — seeded shipped/delivered orders carry this
  /// as true because the seed stock already reflects them.
  final bool stockDeducted;

  double get total => items.fold(0, (sum, item) => sum + item.lineTotal);
  int get totalUnits => items.fold(0, (sum, item) => sum + item.quantity);

  /// Still travelling through the dispatch stages.
  bool get isOpen =>
      status == SalesOrderStatus.confirmed ||
      status == SalesOrderStatus.packed ||
      status == SalesOrderStatus.shipped;

  /// Cancellation is only possible before the order ships.
  bool get canCancel =>
      status == SalesOrderStatus.confirmed || status == SalesOrderStatus.packed;

  bool get isOverdue => isOpen && dueAt.isBefore(DateTime.now());

  SalesOrder copyWith({
    SalesOrderStatus? status,
    DateTime? shippedAt,
    DateTime? deliveredAt,
    bool? stockDeducted,
  }) {
    return SalesOrder(
      id: id,
      number: number,
      customerName: customerName,
      customerId: customerId,
      items: items,
      status: status ?? this.status,
      createdAt: createdAt,
      dueAt: dueAt,
      shippedAt: shippedAt ?? this.shippedAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      stockDeducted: stockDeducted ?? this.stockDeducted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'number': number,
        'customer_name': customerName,
        'customer_id': customerId,
        'status': status.dbValue,
        'due_at': dueAt.toIso8601String(),
        'shipped_at': shippedAt?.toIso8601String(),
        'delivered_at': deliveredAt?.toIso8601String(),
        'stock_deducted': stockDeducted,
      };
}

enum CustomerSegment { retail, wholesale, corporate, online }

extension CustomerSegmentLabel on CustomerSegment {
  String get label => switch (this) {
        CustomerSegment.retail => 'Retail',
        CustomerSegment.wholesale => 'Wholesale',
        CustomerSegment.corporate => 'Corporate',
        CustomerSegment.online => 'Online',
      };

  String get dbValue => name;
}

class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.contactPerson,
    required this.email,
    required this.phone,
    required this.city,
    required this.segment,
    required this.creditLimit,
  });

  final String id;
  final String name;
  final String contactPerson;
  final String email;
  final String phone;
  final String city;
  final CustomerSegment segment;

  /// Maximum outstanding (open-order) value agreed with this customer.
  /// Zero means no credit line has been set.
  final double creditLimit;

  Customer copyWith({
    String? name,
    String? contactPerson,
    String? email,
    String? phone,
    String? city,
    CustomerSegment? segment,
    double? creditLimit,
  }) {
    return Customer(
      id: id,
      name: name ?? this.name,
      contactPerson: contactPerson ?? this.contactPerson,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      segment: segment ?? this.segment,
      creditLimit: creditLimit ?? this.creditLimit,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'contact_person': contactPerson,
        'email': email,
        'phone': phone,
        'city': city,
        'segment': segment.dbValue,
        'credit_limit': creditLimit,
      };
}

enum ReturnReason {
  damagedItem,
  wrongItem,
  qualityIssue,
  changedMind,
  expired,
  other,
}

extension ReturnReasonLabel on ReturnReason {
  String get label => switch (this) {
        ReturnReason.damagedItem => 'Damaged item',
        ReturnReason.wrongItem => 'Wrong item sent',
        ReturnReason.qualityIssue => 'Quality issue',
        ReturnReason.changedMind => 'Customer changed mind',
        ReturnReason.expired => 'Expired / near expiry',
        ReturnReason.other => 'Other',
      };

  String get dbValue => switch (this) {
        ReturnReason.damagedItem => 'damaged_item',
        ReturnReason.wrongItem => 'wrong_item',
        ReturnReason.qualityIssue => 'quality_issue',
        ReturnReason.changedMind => 'changed_mind',
        ReturnReason.expired => 'expired',
        ReturnReason.other => 'other',
      };
}

/// Whether returned units can go back on the shelf.
enum ReturnCondition { resellable, damaged }

extension ReturnConditionLabel on ReturnCondition {
  String get label => switch (this) {
        ReturnCondition.resellable => 'Resellable',
        ReturnCondition.damaged => 'Damaged',
      };

  String get dbValue => name;
}

enum ReturnStatus { requested, approved, received, restocked, closed, rejected }

extension ReturnStatusLabel on ReturnStatus {
  String get label => switch (this) {
        ReturnStatus.requested => 'Requested',
        ReturnStatus.approved => 'Approved',
        ReturnStatus.received => 'Received',
        ReturnStatus.restocked => 'Restocked',
        ReturnStatus.closed => 'Closed',
        ReturnStatus.rejected => 'Rejected',
      };

  String get dbValue => name;

  /// Position on the Aurora Return Loop track (0..3), or -1 when rejected.
  /// Restocked and Closed share the final node: resellable units land back
  /// in stock, damaged units close without restocking.
  int get stageIndex => switch (this) {
        ReturnStatus.requested => 0,
        ReturnStatus.approved => 1,
        ReturnStatus.received => 2,
        ReturnStatus.restocked => 3,
        ReturnStatus.closed => 3,
        ReturnStatus.rejected => -1,
      };

  double get loopProgress => stageIndex < 0 ? 0 : stageIndex / 3;

  bool get isOpen =>
      this == ReturnStatus.requested ||
      this == ReturnStatus.approved ||
      this == ReturnStatus.received;

  /// The next stage when advancing. The final step depends on the
  /// condition of the returned units.
  ReturnStatus? nextFor(ReturnCondition condition) => switch (this) {
        ReturnStatus.requested => ReturnStatus.approved,
        ReturnStatus.approved => ReturnStatus.received,
        ReturnStatus.received => condition == ReturnCondition.resellable
            ? ReturnStatus.restocked
            : ReturnStatus.closed,
        ReturnStatus.restocked => null,
        ReturnStatus.closed => null,
        ReturnStatus.rejected => null,
      };
}

class ReturnItem {
  const ReturnItem({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });

  final String productId;
  final int quantity;

  /// Price the customer originally paid, copied from the sales order line.
  final double unitPrice;

  double get lineTotal => quantity * unitPrice;

  Map<String, dynamic> toMap() => {
        'product_id': productId,
        'quantity': quantity,
        'unit_price': unitPrice,
      };
}

/// A customer return raised against a shipped/delivered sales order.
class SalesReturn {
  const SalesReturn({
    required this.id,
    required this.number,
    required this.salesOrderId,
    required this.salesOrderNumber,
    required this.customerName,
    this.customerId,
    required this.items,
    required this.reason,
    required this.condition,
    required this.status,
    required this.createdAt,
    this.note = '',
    this.restocked = false,
  });

  final String id;
  final String number;
  final String salesOrderId;
  final String salesOrderNumber;
  final String customerName;
  final String? customerId;
  final List<ReturnItem> items;
  final ReturnReason reason;
  final ReturnCondition condition;
  final ReturnStatus status;
  final DateTime createdAt;
  final String note;

  /// True once resellable units have landed back in stock. Guards the
  /// restock so it happens exactly once; damaged returns never set it.
  final bool restocked;

  double get total => items.fold(0, (sum, item) => sum + item.lineTotal);
  int get totalUnits => items.fold(0, (sum, item) => sum + item.quantity);
  bool get isOpen => status.isOpen;

  /// Rejection is only possible before the goods are received.
  bool get canReject =>
      status == ReturnStatus.requested || status == ReturnStatus.approved;

  SalesReturn copyWith({ReturnStatus? status, bool? restocked}) {
    return SalesReturn(
      id: id,
      number: number,
      salesOrderId: salesOrderId,
      salesOrderNumber: salesOrderNumber,
      customerName: customerName,
      customerId: customerId,
      items: items,
      reason: reason,
      condition: condition,
      status: status ?? this.status,
      createdAt: createdAt,
      note: note,
      restocked: restocked ?? this.restocked,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'number': number,
        'sales_order_id': salesOrderId,
        'customer_id': customerId,
        'customer_name': customerName,
        'reason': reason.dbValue,
        'condition': condition.dbValue,
        'status': status.dbValue,
        'note': note,
        'restocked': restocked,
      };
}
