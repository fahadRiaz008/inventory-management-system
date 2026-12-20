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
    var productId = store.products
        .firstWhere(
          (p) => p.supplierId == supplierId,
          orElse: () => store.products.first,
        )
        .id;
    final quantity = TextEditingController(text: '50');
    final formKey = GlobalKey<FormState>();

    final created = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) {
          final supplierProducts =
              store.products.where((p) => p.supplierId == supplierId).toList();
          final product = store.productById(productId) ?? store.products.first;
          final qty = int.tryParse(quantity.text.trim()) ?? 0;
          return AlertDialog(
            title: const Text('New purchase order'),
            content: SizedBox(
              width: 420,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: supplierId,
                      decoration: const InputDecoration(labelText: 'Supplier'),
                      items: [
                        for (final s in store.suppliers)
                          DropdownMenuItem(value: s.id, child: Text(s.name)),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setLocal(() {
                          supplierId = value;
                          final first = store.products.where(
                            (p) => p.supplierId == supplierId,
                          );
                          if (first.isNotEmpty) productId = first.first.id;
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: productId,
                      decoration: const InputDecoration(labelText: 'Product'),
                      items: [
                        for (final p in supplierProducts.isEmpty
                            ? store.products
                            : supplierProducts)
                          DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              '${p.name} · stock ${p.stock} ${p.unit}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) =>
                          setLocal(() => productId = value ?? productId),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: quantity,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Quantity (${product.unit})',
                        helperText: 'Unit cost ${money(product.costPrice)} · '
                            'total ${money(product.costPrice * qty)} · '
                            'expected in ${store.supplierById(supplierId).leadTimeDays} days',
                      ),
                      onChanged: (_) => setLocal(() {}),
                      validator: (value) {
                        final parsed = int.tryParse(value?.trim() ?? '');
                        return parsed == null || parsed <= 0
                            ? 'Enter a quantity above zero'
                            : null;
                      },
                    ),
                  ],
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
                  store.createPurchaseOrder(
                    supplierId: supplierId,
                    items: [
                      PurchaseOrderItem(
                        productId: product.id,
                        quantity: int.parse(quantity.text.trim()),
                        unitCost: product.costPrice,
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
    // Dispose after the dialog's exit animation finishes rebuilding the
    // field, otherwise it touches a disposed controller.
    Future<void>.delayed(const Duration(milliseconds: 500), quantity.dispose);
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
