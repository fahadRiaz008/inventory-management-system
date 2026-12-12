import '../models/models.dart';

class SeedData {
  static final categories = <Category>[
    const Category(
        id: 'cat-electronics', name: 'Electronics', colorValue: 0xFF4F46E5),
    const Category(id: 'cat-grocery', name: 'Grocery', colorValue: 0xFF16A34A),
    const Category(
        id: 'cat-stationery', name: 'Stationery', colorValue: 0xFFF59E0B),
    const Category(
        id: 'cat-home', name: 'Home & Kitchen', colorValue: 0xFF0EA5A4),
    const Category(
        id: 'cat-personal', name: 'Personal Care', colorValue: 0xFFDB2777),
  ];

  static final suppliers = <Supplier>[
    const Supplier(
      id: 'sup-techzone',
      name: 'TechZone Distributors',
      contactPerson: 'Ali Hassan',
      email: 'orders@techzone.example',
      phone: '0300-1234567',
      city: 'Lahore',
      leadTimeDays: 3,
    ),
    const Supplier(
      id: 'sup-freshmart',
      name: 'FreshMart Wholesale',
      contactPerson: 'Sara Khan',
      email: 'sales@freshmart.example',
      phone: '0321-7654321',
      city: 'Karachi',
      leadTimeDays: 2,
    ),
    const Supplier(
      id: 'sup-office',
      name: 'OfficePro Supplies',
      contactPerson: 'Usman Tariq',
      email: 'hello@officepro.example',
      phone: '0333-4567890',
      city: 'Islamabad',
      leadTimeDays: 4,
    ),
    const Supplier(
      id: 'sup-homestyle',
      name: 'HomeStyle Traders',
      contactPerson: 'Fatima Noor',
      email: 'info@homestyle.example',
      phone: '0345-9876543',
      city: 'Faisalabad',
      leadTimeDays: 5,
    ),
    const Supplier(
      id: 'sup-glow',
      name: 'GlowCare Distribution',
      contactPerson: 'Hira Shahid',
      email: 'orders@glowcare.example',
      phone: '0312-3456789',
      city: 'Rawalpindi',
      leadTimeDays: 3,
    ),
  ];

  static List<Product> products() {
    final now = DateTime.now();
    Product p(
      String id,
      String sku,
      String name,
      String category,
      String supplier,
      String unit,
      double cost,
      double sale,
      int stock,
      int reorder,
      int daysAgo,
    ) {
      return Product(
        id: id,
        sku: sku,
        name: name,
        categoryId: category,
        supplierId: supplier,
        unit: unit,
        costPrice: cost,
        salePrice: sale,
        stock: stock,
        reorderLevel: reorder,
        updatedAt: now.subtract(Duration(days: daysAgo)),
      );
    }

    return [
      p('prd-001', 'ELEC-1001', 'Wireless Mouse', 'cat-electronics',
          'sup-techzone', 'pcs', 1450, 2199, 84, 20, 1),
      p('prd-002', 'ELEC-1002', 'USB-C Fast Charger 25W', 'cat-electronics',
          'sup-techzone', 'pcs', 980, 1499, 12, 25, 0),
      p('prd-003', 'ELEC-1003', 'Bluetooth Speaker', 'cat-electronics',
          'sup-techzone', 'pcs', 3200, 4799, 36, 10, 2),
      p('prd-004', 'ELEC-1004', 'Mechanical Keyboard', 'cat-electronics',
          'sup-techzone', 'pcs', 5400, 7999, 0, 8, 3),
      p('prd-005', 'GROC-2001', 'Basmati Rice 5kg', 'cat-grocery',
          'sup-freshmart', 'bag', 2100, 2650, 120, 30, 1),
      p('prd-006', 'GROC-2002', 'Cooking Oil 3L', 'cat-grocery',
          'sup-freshmart', 'bottle', 1650, 1999, 58, 24, 0),
      p('prd-007', 'GROC-2003', 'Organic Honey 500g', 'cat-grocery',
          'sup-freshmart', 'jar', 720, 1100, 9, 15, 4),
      p('prd-008', 'STAT-3001', 'A4 Paper Ream (500 sheets)', 'cat-stationery',
          'sup-office', 'ream', 1150, 1450, 210, 50, 2),
      p('prd-009', 'STAT-3002', 'Gel Pen Pack of 12', 'cat-stationery',
          'sup-office', 'pack', 420, 650, 340, 60, 1),
      p('prd-010', 'STAT-3003', 'Hardcover Notebook', 'cat-stationery',
          'sup-office', 'pcs', 380, 599, 18, 40, 5),
      p('prd-011', 'HOME-4001', 'Non-Stick Frying Pan 28cm', 'cat-home',
          'sup-homestyle', 'pcs', 2300, 3499, 44, 12, 2),
      p('prd-012', 'HOME-4002', 'LED Desk Lamp', 'cat-home', 'sup-homestyle',
          'pcs', 1750, 2699, 27, 10, 3),
      p('prd-013', 'CARE-5001', 'Herbal Shampoo 400ml', 'cat-personal',
          'sup-glow', 'bottle', 540, 850, 96, 30, 1),
      p('prd-014', 'CARE-5002', 'Vitamin C Face Serum', 'cat-personal',
          'sup-glow', 'pcs', 890, 1450, 7, 20, 0),
      p('prd-015', 'CARE-5003', 'Electric Toothbrush', 'cat-personal',
          'sup-glow', 'pcs', 2600, 3999, 31, 10, 6),
    ];
  }

  static List<StockMovement> movements() {
    final now = DateTime.now();
    StockMovement m(
      String id,
      String product,
      MovementType type,
      int qty,
      String reason,
      int hoursAgo,
    ) {
      return StockMovement(
        id: id,
        productId: product,
        type: type,
        quantity: qty,
        reason: reason,
        createdAt: now.subtract(Duration(hours: hoursAgo)),
      );
    }

    return [
      m('mov-001', 'prd-002', MovementType.stockOut, -18, 'Online store orders',
          3),
      m('mov-002', 'prd-006', MovementType.stockIn, 60,
          'Purchase order PO-1042', 7),
      m('mov-003', 'prd-001', MovementType.stockOut, -12,
          'Retail counter sales', 11),
      m('mov-004', 'prd-014', MovementType.stockOut, -9, 'Online store orders',
          26),
      m('mov-005', 'prd-005', MovementType.stockIn, 80,
          'Purchase order PO-1040', 31),
      m('mov-006', 'prd-008', MovementType.stockOut, -45,
          'Bulk corporate order', 49),
      m('mov-007', 'prd-010', MovementType.adjustment, -3,
          'Damaged stock written off', 55),
      m('mov-008', 'prd-013', MovementType.stockIn, 72,
          'Purchase order PO-1038', 74),
      m('mov-009', 'prd-003', MovementType.stockOut, -6, 'Retail counter sales',
          96),
      m('mov-010', 'prd-007', MovementType.stockOut, -14, 'Online store orders',
          120),
    ];
  }
}
