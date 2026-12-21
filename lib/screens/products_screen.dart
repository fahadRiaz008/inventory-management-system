import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../models/models.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import 'movements_screen.dart';

enum _StatusFilter { all, inStock, low, out }

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key, required this.store});

  final InventoryStore store;

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String _query = '';
  String? _categoryId;
  _StatusFilter _status = _StatusFilter.all;

  List<Product> get _filtered {
    final query = _query.trim().toLowerCase();
    return widget.store.products.where((p) {
      final matchesQuery = query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.sku.toLowerCase().contains(query) ||
          widget.store
              .supplierById(p.supplierId)
              .name
              .toLowerCase()
              .contains(query);
      final matchesCategory =
          _categoryId == null || p.categoryId == _categoryId;
      final matchesStatus = switch (_status) {
        _StatusFilter.all => true,
        _StatusFilter.inStock => !p.isLowStock && !p.isOutOfStock,
        _StatusFilter.low => p.isLowStock,
        _StatusFilter.out => p.isOutOfStock,
      };
      return matchesQuery && matchesCategory && matchesStatus;
    }).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  @override
  Widget build(BuildContext context) {
    final products = _filtered;
    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeader(
          title: 'Products',
          subtitle:
              '${widget.store.products.length} products • ${widget.store.totalUnits} units • ${money(widget.store.stockValue)} at cost',
          action: FilledButton.icon(
            onPressed: () => showProductDialog(context, widget.store),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add product'),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: EdgeInsets.all(isMobile(context) ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    hintText: 'Search name, SKU or supplier…',
                    prefixIcon: Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                ChipScroller(
                  children: [
                    ChoiceChip(
                      label: const Text('All categories'),
                      selected: _categoryId == null,
                      onSelected: (_) => setState(() => _categoryId = null),
                    ),
                    for (final category in widget.store.categories)
                      ChoiceChip(
                        label: Text(category.name),
                        selected: _categoryId == category.id,
                        onSelected: (_) =>
                            setState(() => _categoryId = category.id),
                      ),
                    for (final (filter, label) in [
                      (_StatusFilter.all, 'All stock'),
                      (_StatusFilter.inStock, 'In stock'),
                      (_StatusFilter.low, 'Low'),
                      (_StatusFilter.out, 'Out'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _status == filter,
                        onSelected: (_) => setState(() => _status = filter),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (products.isEmpty)
          EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'No products found',
            message: 'Try a different search or filter, or add a new product.',
            action: FilledButton.icon(
              onPressed: () => showProductDialog(context, widget.store),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add product'),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  for (var i = 0; i < products.length; i++) ...[
                    _ProductRow(store: widget.store, product: products[i]),
                    if (i != products.length - 1)
                      Divider(height: 1, indent: 76, color: AppColors.border),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.store, required this.product});

  final InventoryStore store;
  final Product product;

  @override
  Widget build(BuildContext context) {
    final category = store.categoryById(product.categoryId);
    final supplier = store.supplierById(product.supplierId);
    return InkWell(
      onTap: () => showProductDetail(context, store, product),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile(context) ? 12 : 16,
          vertical: isMobile(context) ? 12 : 14,
        ),
        child: Row(
          children: [
            AvatarBadge(
              name: product.name,
              color: Color(category.colorValue),
              size: isMobile(context) ? 40 : 44,
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: isMobile(context) ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        product.sku,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                      CategoryChip(category: category),
                      if (isMobile(context))
                        Text(
                          money(product.salePrice),
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      if (!isMobile(context))
                        Text(
                          supplier.name,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  AnimatedGradientBar(
                    height: 7,
                    value: product.reorderLevel <= 0
                        ? (product.stock > 0 ? 1 : 0)
                        : (product.stock / (product.reorderLevel * 3))
                            .clamp(0.0, 1.0),
                    color: product.isOutOfStock
                        ? AppColors.danger
                        : product.isLowStock
                            ? AppColors.warning
                            : Color(category.colorValue),
                  ),
                ],
              ),
            ),
            if (!isMobile(context))
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      money(product.salePrice),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'cost ${money(product.costPrice)} • ${product.marginPercent.toStringAsFixed(0)}% margin',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            SizedBox(width: isMobile(context) ? 10 : 18),
            SizedBox(
              width: isMobile(context) ? 86 : 120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${product.stock} ${product.unit}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  StatusPill(product: product),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded, color: AppColors.muted),
              onSelected: (value) async {
                switch (value) {
                  case 'view':
                    showProductDetail(context, store, product);
                  case 'edit':
                    showProductDialog(context, store, product: product);
                  case 'move':
                    showMovementDialog(context, store, product: product);
                  case 'delete':
                    final confirmed = await confirmDelete(
                      context,
                      title: 'Delete product?',
                      message:
                          '"${product.name}" and its stock movement history will be removed.',
                    );
                    if (confirmed && context.mounted) {
                      store.deleteProduct(product.id);
                      showSnack(context, 'Product deleted.');
                    }
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'view', child: Text('View details')),
                PopupMenuItem(value: 'edit', child: Text('Edit product')),
                PopupMenuItem(
                  value: 'move',
                  child: Text('Record stock movement'),
                ),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void showProductDetail(
  BuildContext context,
  InventoryStore store,
  Product product,
) {
  final category = store.categoryById(product.categoryId);
  final supplier = store.supplierById(product.supplierId);
  final history =
      store.recentMovements.where((m) => m.productId == product.id).take(5);
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          AvatarBadge(
            name: product.name,
            color: Color(category.colorValue),
            size: isMobile(context) ? 40 : 44,
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(product.name)),
          StatusPill(product: product),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  CategoryChip(category: category),
                  Chip(label: Text(product.sku)),
                  Chip(label: Text(supplier.name)),
                ],
              ),
              const SizedBox(height: 18),
              Center(child: BarcodeLabel(sku: product.sku)),
              const SizedBox(height: 18),
              _detailRow('Stock on hand', '${product.stock} ${product.unit}'),
              _detailRow(
                'Reorder level',
                '${product.reorderLevel} ${product.unit}',
              ),
              _detailRow('Cost price', money(product.costPrice)),
              _detailRow('Sale price', money(product.salePrice)),
              _detailRow(
                'Margin',
                '${product.marginPercent.toStringAsFixed(1)}%',
              ),
              _detailRow('Stock value (cost)', money(product.stockValue)),
              _detailRow('Retail value', money(product.retailValue)),
              _detailRow('Supplier lead time', '${supplier.leadTimeDays} days'),
              _detailRow('Last updated', dateTimeLabel(product.updatedAt)),
              const SizedBox(height: 16),
              const Text(
                'Recent movements',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              if (history.isEmpty)
                Text(
                  'No movements yet.',
                  style: TextStyle(color: AppColors.muted),
                )
              else
                for (final movement in history)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          movement.quantity >= 0
                              ? Icons.arrow_downward_rounded
                              : Icons.arrow_upward_rounded,
                          size: 16,
                          color: movement.quantity >= 0
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${movement.type.label} — ${movement.reason}',
                          ),
                        ),
                        Text(
                          '${movement.quantity > 0 ? '+' : ''}${movement.quantity}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        OutlinedButton(
          onPressed: () {
            Navigator.pop(context);
            showMovementDialog(context, store, product: product);
          },
          child: const Text('Stock movement'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context);
            showProductDialog(context, store, product: product);
          },
          child: const Text('Edit'),
        ),
      ],
    ),
  );
}

Widget _detailRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: AppColors.muted)),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

Future<void> showProductDialog(
  BuildContext context,
  InventoryStore store, {
  Product? product,
}) async {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController(text: product?.name ?? '');
  final sku = TextEditingController(text: product?.sku ?? '');
  final unit = TextEditingController(text: product?.unit ?? 'pcs');
  final cost = TextEditingController(
    text: product?.costPrice.toStringAsFixed(0) ?? '',
  );
  final sale = TextEditingController(
    text: product?.salePrice.toStringAsFixed(0) ?? '',
  );
  final stock = TextEditingController(text: '${product?.stock ?? 0}');
  final reorder = TextEditingController(text: '${product?.reorderLevel ?? 10}');
  var categoryId = product?.categoryId ?? store.categories.first.id;
  var supplierId = product?.supplierId ?? store.suppliers.first.id;

  String? required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;
  String? positiveNumber(String? value) {
    final parsed = double.tryParse(value ?? '');
    if (parsed == null || parsed < 0) return 'Enter a valid amount';
    return null;
  }

  String? nonNegativeInt(String? value) {
    final parsed = int.tryParse(value ?? '');
    if (parsed == null || parsed < 0) return 'Enter 0 or more';
    return null;
  }

  await showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(product == null ? 'Add product' : 'Edit product'),
        content: SizedBox(
          width: 560,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Product name *',
                    ),
                    validator: required,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: sku,
                          decoration: const InputDecoration(
                            labelText: 'SKU *',
                            hintText: 'ELEC-1005',
                          ),
                          validator: (value) {
                            final base = required(value);
                            if (base != null) return base;
                            if (store.skuExists(
                              value!,
                              exceptProductId: product?.id,
                            )) {
                              return 'SKU already exists';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: unit,
                          decoration: const InputDecoration(
                            labelText: 'Unit',
                            hintText: 'pcs / kg / box',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: categoryId,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: [
                            for (final c in store.categories)
                              DropdownMenuItem(
                                value: c.id,
                                child: Text(c.name),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => categoryId = value ?? categoryId),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: supplierId,
                          decoration: const InputDecoration(
                            labelText: 'Supplier',
                          ),
                          items: [
                            for (final s in store.suppliers)
                              DropdownMenuItem(
                                value: s.id,
                                child: Text(s.name),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => supplierId = value ?? supplierId),
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () async {
                        final controller = TextEditingController();
                        final created = await showDialog<String>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('New category'),
                            content: TextField(
                              controller: controller,
                              autofocus: true,
                              decoration: const InputDecoration(
                                labelText: 'Category name',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(
                                  context,
                                  controller.text.trim(),
                                ),
                                child: const Text('Add'),
                              ),
                            ],
                          ),
                        );
                        if (created != null && created.isNotEmpty) {
                          final category = store.addCategory(created);
                          setState(() => categoryId = category.id);
                        }
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New category'),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: cost,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Cost (Rs) *',
                          ),
                          validator: positiveNumber,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: sale,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Sale (Rs) *',
                          ),
                          validator: positiveNumber,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: stock,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Stock *',
                          ),
                          validator: nonNegativeInt,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: reorder,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Reorder *',
                          ),
                          validator: nonNegativeInt,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              if (product == null) {
                store.addProduct(
                  sku: sku.text,
                  name: name.text,
                  categoryId: categoryId,
                  supplierId: supplierId,
                  unit: unit.text,
                  costPrice: double.parse(cost.text),
                  salePrice: double.parse(sale.text),
                  stock: int.parse(stock.text),
                  reorderLevel: int.parse(reorder.text),
                );
              } else {
                store.updateProduct(
                  product.copyWith(
                    sku: sku.text.trim(),
                    name: name.text.trim(),
                    categoryId: categoryId,
                    supplierId: supplierId,
                    unit: unit.text.trim().isEmpty ? 'pcs' : unit.text.trim(),
                    costPrice: double.parse(cost.text),
                    salePrice: double.parse(sale.text),
                    stock: int.parse(stock.text),
                    reorderLevel: int.parse(reorder.text),
                  ),
                );
              }
              Navigator.pop(context);
              showSnack(
                context,
                product == null ? 'Product added.' : 'Product updated.',
              );
            },
            child: Text(product == null ? 'Add product' : 'Save changes'),
          ),
        ],
      ),
    ),
  );
}
