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
  const Category(
      {required this.id, required this.name, required this.colorValue});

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
