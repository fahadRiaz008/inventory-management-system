import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../models/models.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// Purchase Orders — the replenishment side of the system.
///
/// Signature touch for this module: the **Aurora Pipeline**, a living
/// timeline on every order card. A gradient stream flows from Ordered to
/// Received, the current stage breathes with a pulsing dot, and receiving
/// an order sends its units straight into stock with a movement record.
class PurchaseOrdersScreen extends StatefulWidget {
  const PurchaseOrdersScreen({super.key, required this.store});

  final InventoryStore store;

  @override
  State<PurchaseOrdersScreen> createState() => _PurchaseOrdersScreenState();
}

class _PurchaseOrdersScreenState extends State<PurchaseOrdersScreen> {
  PurchaseOrderStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final orders = store.purchaseOrders
        .where((o) => _filter == null || o.status == _filter)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeader(
          title: 'Purchase Orders',
          subtitle: 'Order from suppliers, receive into stock in one tap',
          action: FilledButton.icon(
            onPressed: () => _showCreateDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('New purchase order'),
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900
                ? 3
                : constraints.maxWidth >= 320
                    ? 2
                    : 1;
            final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
            final cards = [
              StatCard(
                label: 'Open orders',
                value: '${store.openPurchaseOrders.length}',
                numericValue: store.openPurchaseOrders.length.toDouble(),
                valueFormat: (v) => '${v.round()}',
                icon: Icons.receipt_long_rounded,
                color: AppColors.primary,
                caption: 'on the way',
              ),
              StatCard(
                label: 'Value on order',
                value: compactMoney(store.openPurchaseOrderValue),
                numericValue: store.openPurchaseOrderValue,
                valueFormat: compactMoney,
                icon: Icons.payments_rounded,
                color: AppColors.accent,
                caption: 'committed spend',
              ),
              StatCard(
                label: 'Overdue deliveries',
                value: '${store.overduePurchaseOrderCount}',
                numericValue: store.overduePurchaseOrderCount.toDouble(),
                valueFormat: (v) => '${v.round()}',
                icon: Icons.schedule_rounded,
                color: AppColors.danger,
                caption: 'past expected date',
              ),
            ];
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (var i = 0; i < cards.length; i++)
                  FadeSlideIn(
                    delay: Duration(milliseconds: 70 * i),
                    child: SizedBox(width: width, child: cards[i]),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        ChipScroller(
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _filter == null,
              onSelected: (_) => setState(() => _filter = null),
            ),
            for (final status in PurchaseOrderStatus.values)
              ChoiceChip(
                label: Text(status.label),
                selected: _filter == status,
                onSelected: (_) => setState(() => _filter = status),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (orders.isEmpty)
          const EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No purchase orders here',
            message: 'Create one and it will flow through the Aurora Pipeline.',
          )
        else
          for (var i = 0; i < orders.length; i++) ...[
            FadeSlideIn(
              delay: Duration(milliseconds: 60 * i),
              child: _OrderCard(store: store, order: orders[i]),
            ),
            const SizedBox(height: 14),
          ],
      ],
    );
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    final store = widget.store;
    if (store.suppliers.isEmpty || store.products.isEmpty) return;
    var supplierId = store.suppliers.first.id;
    List<Product> supplierProducts() {
      final list =
          store.products.where((p) => p.supplierId == supplierId).toList();
      return list.isEmpty ? store.products : list;
    }

    // Each line: one product + its quantity. Add as many as needed.
    final lines = <({String productId, TextEditingController qty})>[
      (
        productId: supplierProducts().first.id,
        qty: TextEditingController(text: '50'),
      ),
    ];
    final formKey = GlobalKey<FormState>();

    final created = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) {
          final products = supplierProducts();
          var grandTotal = 0.0;
          for (final line in lines) {
            final product = store.productById(line.productId);
            final qty = int.tryParse(line.qty.text.trim()) ?? 0;
            if (product != null) grandTotal += product.costPrice * qty;
          }
          return AlertDialog(
            title: const Text('New purchase order'),
            content: SizedBox(
              width: 460,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: supplierId,
                        decoration:
                            const InputDecoration(labelText: 'Supplier'),
                        items: [
                          for (final s in store.suppliers)
                            DropdownMenuItem(value: s.id, child: Text(s.name)),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setLocal(() {
                            supplierId = value;
                            final first = supplierProducts().first.id;
                            for (var i = 0; i < lines.length; i++) {
                              if (!supplierProducts()
                                  .any((p) => p.id == lines[i].productId)) {
                                lines[i] =
                                    (productId: first, qty: lines[i].qty);
                              }
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      for (var i = 0; i < lines.length; i++) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: lines[i].productId,
                                decoration: InputDecoration(
                                  labelText: 'Product ${i + 1}',
                                ),
                                items: [
                                  for (final p in products)
                                    DropdownMenuItem(
                                      value: p.id,
                                      child: Text(
                                        '${p.name} · stock ${p.stock} ${p.unit}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (value) => setLocal(() {
                                  lines[i] = (
                                    productId: value ?? lines[i].productId,
                                    qty: lines[i].qty,
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: lines[i].qty,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: InputDecoration(
                                  labelText: 'Quantity',
                                  helperText: () {
                                    final product =
                                        store.productById(lines[i].productId);
                                    final qty =
                                        int.tryParse(lines[i].qty.text.trim()) ??
                                            0;
                                    if (product == null) return null;
                                    return '${money(product.costPrice)} × $qty = '
                                        '${money(product.costPrice * qty)}';
                                  }(),
                                ),
                                onChanged: (_) => setLocal(() {}),
                                validator: (value) {
                                  final parsed =
                                      int.tryParse(value?.trim() ?? '');
                                  return parsed == null || parsed <= 0
                                      ? 'Above zero'
                                      : null;
                                },
                              ),
                            ),
                            if (lines.length > 1)
                              IconButton(
                                tooltip: 'Remove product',
                                onPressed: () => setLocal(() {
                                  lines.removeAt(i).qty.dispose();
                                }),
                                icon: const Icon(
                                  Icons.remove_circle_outline_rounded,
                                  color: AppColors.danger,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      OutlinedButton.icon(
                        onPressed: () => setLocal(() {
                          lines.add((
                            productId: products.first.id,
                            qty: TextEditingController(text: '10'),
                          ));
                        }),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add another product'),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.receipt_long_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${lines.length} product${lines.length == 1 ? '' : 's'} · '
                                'expected in ${store.supplierById(supplierId).leadTimeDays} days',
                                style: TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              money(grandTotal),
                              style: TextStyle(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  final supplier = store.supplierById(supplierId);
                  // Merge duplicate products into one line.
                  final merged = <String, int>{};
                  for (final line in lines) {
                    merged[line.productId] = (merged[line.productId] ?? 0) +
                        int.parse(line.qty.text.trim());
                  }
                  store.createPurchaseOrder(
                    supplierId: supplierId,
                    items: [
                      for (final entry in merged.entries)
                        PurchaseOrderItem(
                          productId: entry.key,
                          quantity: entry.value,
                          unitCost:
                              store.productById(entry.key)?.costPrice ?? 0,
                        ),
                    ],
                    expectedAt: DateTime.now().add(
                      Duration(days: supplier.leadTimeDays),
                    ),
                  );
                  Navigator.pop(context, true);
                },
                child: const Text('Place order'),
              ),
            ],
          );
        },
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      for (final line in lines) {
        line.qty.dispose();
      }
    });
    if (created == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Purchase order placed — pipeline flowing.'),
        ),
      );
    }
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.store, required this.order});

  final InventoryStore store;
  final PurchaseOrder order;

  Color get _statusColor => switch (order.status) {
        PurchaseOrderStatus.ordered =>
          order.isOverdue ? AppColors.danger : AppColors.primary,
        PurchaseOrderStatus.received => AppColors.success,
        PurchaseOrderStatus.cancelled => AppColors.muted,
      };

  @override
  Widget build(BuildContext context) {
    final supplier = store.supplierById(order.supplierId);
    return HoverLift(
      glowColor: _statusColor,
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(isMobile(context) ? 16 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _statusColor,
                          _statusColor.withValues(alpha: 0.65),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: [
                        BoxShadow(
                          color: _statusColor.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${order.number} · ${supplier.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Placed ${dateLabel(order.createdAt)} · '
                          '${order.status == PurchaseOrderStatus.received && order.receivedAt != null ? 'received ${dateLabel(order.receivedAt!)}' : 'expected ${dateLabel(order.expectedAt)}'}'
                          '${order.isOverdue ? ' · overdue' : ''}',
                          style: TextStyle(
                            color: order.isOverdue
                                ? AppColors.danger
                                : AppColors.muted,
                            fontSize: 13,
                            fontWeight: order.isOverdue
                                ? FontWeight.w700
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        money(order.total),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _StatusChip(
                        label: order.status.label,
                        color: _statusColor,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (final item in order.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 17,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          store.productById(item.productId)?.name ??
                              'Removed product',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppColors.ink),
                        ),
                      ),
                      if (!isMobile(context))
                        Text(
                          '${item.quantity} × ${money(item.unitCost)}',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      const SizedBox(width: 10),
                      Text(
                        money(item.lineTotal),
                        maxLines: 1,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              _AuroraPipeline(order: order, color: _statusColor),
              if (order.isOpen) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        final error = store.receivePurchaseOrder(order.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              error ??
                                  '${order.number} received — ${order.totalUnits} units added to stock.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.move_to_inbox_rounded),
                      label: const Text('Receive into stock'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        final error = store.cancelPurchaseOrder(order.id);
                        if (error != null) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(error)));
                        }
                      },
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Cancel order'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulsingDot(color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: isMobile(context) ? 11 : 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// The Aurora Pipeline: Ordered → On the way → Received, with a gradient
/// stream that animates to the order's current stage.
class _AuroraPipeline extends StatelessWidget {
  const _AuroraPipeline({required this.order, required this.color});

  final PurchaseOrder order;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (order.status == PurchaseOrderStatus.cancelled) {
      return Row(
        children: [
          Icon(Icons.block_rounded, size: 16, color: AppColors.muted),
          SizedBox(width: 7),
          Text(
            'This order was cancelled — no stock was received.',
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      );
    }
    final progress = order.status.pipelineProgress;
    const stages = ['Ordered', 'On the way', 'Received'];
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.border.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 1100),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Container(
                    width: constraints.maxWidth * value,
                    height: 8,
                    decoration: BoxDecoration(
                      gradient: AppColors.heroGradient,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.45),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < stages.length; i++)
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (progress * 2 == i && order.isOpen)
                        PulsingDot(color: color)
                      else
                        Icon(
                          progress * 2 >= i
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 15,
                          color: progress * 2 >= i ? color : AppColors.muted,
                        ),
                      const SizedBox(width: 5),
                      Text(
                        stages[i],
                        style: TextStyle(
                          fontSize: isMobile(context) ? 11 : 12.5,
                          fontWeight: progress * 2 >= i
                              ? FontWeight.w700
                              : FontWeight.normal,
                          color: progress * 2 >= i
                              ? AppColors.ink
                              : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
