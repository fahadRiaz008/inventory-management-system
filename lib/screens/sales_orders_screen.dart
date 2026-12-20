import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../models/models.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// Sales Orders — the selling counterpart to Purchase Orders.
///
/// Signature touch for this module: the **Aurora Dispatch**, a four-stage
/// courier track on every order card (Confirmed → Packed → Shipped →
/// Delivered). A gradient beam fills to the current stage, a glowing
/// courier dot endlessly rides the beam to show the order is on its way,
/// and the current stage node breathes with a pulsing ring. Stock leaves
/// the shelf exactly once, the moment an order ships.
class SalesOrdersScreen extends StatefulWidget {
  const SalesOrdersScreen({super.key, required this.store, this.onOpenReturns});

  final InventoryStore store;

  /// Opens the Returns module (mobile pill has no room for it; the web
  /// sidebar lists Returns directly).
  final VoidCallback? onOpenReturns;

  @override
  State<SalesOrdersScreen> createState() => _SalesOrdersScreenState();
}

class _SalesOrdersScreenState extends State<SalesOrdersScreen> {
  SalesOrderStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final orders = store.salesOrders
        .where((o) => _filter == null || o.status == _filter)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeader(
          title: 'Sales Orders',
          subtitle: 'Sell to customers, dispatch stage by stage',
          action: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (widget.onOpenReturns != null)
                OutlinedButton.icon(
                  onPressed: widget.onOpenReturns,
                  icon: const Icon(Icons.assignment_return_outlined),
                  label: const Text('Returns'),
                ),
              FilledButton.icon(
                onPressed: () => _showCreateDialog(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('New sales order'),
              ),
            ],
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
                value: '${store.openSalesOrders.length}',
                numericValue: store.openSalesOrders.length.toDouble(),
                valueFormat: (v) => '${v.round()}',
                icon: Icons.point_of_sale_rounded,
                color: AppColors.primary,
                caption: 'in dispatch',
              ),
              StatCard(
                label: 'Open order value',
                value: compactMoney(store.openSalesOrderValue),
                numericValue: store.openSalesOrderValue,
                valueFormat: compactMoney,
                icon: Icons.payments_rounded,
                color: AppColors.accent,
                caption: 'still to deliver',
              ),
              StatCard(
                label: 'Delivered revenue',
                value: compactMoney(store.deliveredSalesRevenue),
                numericValue: store.deliveredSalesRevenue,
                valueFormat: compactMoney,
                icon: Icons.trending_up_rounded,
                color: AppColors.success,
                caption: 'completed sales',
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
            for (final status in SalesOrderStatus.values)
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
            icon: Icons.point_of_sale_outlined,
            title: 'No sales orders here',
            message: 'Create one and watch it ride the Aurora Dispatch track '
                'from Confirmed to Delivered.',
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
    if (store.products.isEmpty) return;
    final customer = TextEditingController();
    // Linked customer by default; '__walk-in__' switches to a typed name
    // so one-off buyers still work without a customer record.
    String selectedCustomerId =
        store.customers.isEmpty ? '__walk-in__' : store.customers.first.id;
    final formKey = GlobalKey<FormState>();
    final firstProduct = store.products.firstWhere(
      (p) => p.stock > 0,
      orElse: () => store.products.first,
    );
    final lines = <_LineDraft>[_LineDraft.forProduct(firstProduct)];
    var dueAt = DateTime.now().add(const Duration(days: 3));
    String? errorText;

    final createdNumber = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) {
          // Aggregate quantities per product so the stock warning matches
          // the store's oversell check, duplicate lines included.
          final wanted = <String, int>{};
          for (final line in lines) {
            wanted[line.productId] =
                (wanted[line.productId] ?? 0) + line.quantity;
          }
          final total = lines.fold(0.0, (sum, line) => sum + line.lineTotal);

          return AlertDialog(
            title: const Text('New sales order'),
            content: SizedBox(
              width: 540,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        key: const ValueKey('so-customer-picker'),
                        initialValue: selectedCustomerId,
                        decoration: const InputDecoration(
                          labelText: 'Customer',
                        ),
                        items: [
                          for (final c in store.customers)
                            DropdownMenuItem(
                              value: c.id,
                              child: Text(
                                '${c.name} · ${c.city}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          const DropdownMenuItem(
                            value: '__walk-in__',
                            child: Text('Walk-in customer (type a name)'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setLocal(() {
                            selectedCustomerId = value;
                            errorText = null;
                          });
                        },
                      ),
                      if (selectedCustomerId == '__walk-in__') ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('so-customer'),
                          controller: customer,
                          decoration: const InputDecoration(
                            labelText: 'Customer name',
                            hintText: 'e.g. City Mart Retail',
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                                  ? 'Enter the customer name'
                                  : null,
                        ),
                      ],
                      const SizedBox(height: 16),
                      for (var i = 0; i < lines.length; i++) ...[
                        _lineEditor(
                          context,
                          store: store,
                          line: lines[i],
                          index: i,
                          wantedForProduct: wanted[lines[i].productId] ?? 0,
                          canRemove: lines.length > 1,
                          onChanged: () => setLocal(() => errorText = null),
                          onRemove: () => setLocal(() {
                            final removed = lines.removeAt(i);
                            Future<void>.delayed(
                              const Duration(milliseconds: 500),
                              removed.dispose,
                            );
                            errorText = null;
                          }),
                        ),
                        const SizedBox(height: 12),
                      ],
                      OutlinedButton.icon(
                        onPressed: () => setLocal(() {
                          lines.add(_LineDraft.forProduct(firstProduct));
                          errorText = null;
                        }),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add product line'),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: dueAt,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                              );
                              if (picked != null) {
                                setLocal(() => dueAt = picked);
                              }
                            },
                            icon: const Icon(Icons.event_rounded),
                            label: Text('Due ${dateLabel(dueAt)}'),
                          ),
                          Text(
                            'Order total ${money(total)}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                      if (errorText != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AppColors.danger,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  errorText!,
                                  style: const TextStyle(
                                    color: AppColors.danger,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  final result = store.createSalesOrder(
                    customerName: customer.text,
                    customerId: selectedCustomerId == '__walk-in__'
                        ? null
                        : selectedCustomerId,
                    items: [
                      for (final line in lines)
                        SalesOrderItem(
                          productId: line.productId,
                          quantity: line.quantity,
                          unitPrice: line.unitPrice,
                        ),
                    ],
                    dueAt: dueAt,
                  );
                  if (result.error != null) {
                    setLocal(() => errorText = result.error);
                    return;
                  }
                  Navigator.pop(context, result.order!.number);
                },
                child: const Text('Create order'),
              ),
            ],
          );
        },
      ),
    );
    // Dispose after the dialog's exit animation finishes rebuilding the
    // fields, otherwise they touch disposed controllers.
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      customer.dispose();
      for (final line in lines) {
        line.dispose();
      }
    });
    if (createdNumber != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$createdNumber confirmed — ready to pack and dispatch.',
          ),
        ),
      );
    }
  }

  Widget _lineEditor(
    BuildContext context, {
    required InventoryStore store,
    required _LineDraft line,
    required int index,
    required int wantedForProduct,
    required bool canRemove,
    required VoidCallback onChanged,
    required VoidCallback onRemove,
  }) {
    final product = store.productById(line.productId) ?? store.products.first;
    final overStock = wantedForProduct > product.stock;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: line.productId,
                decoration: const InputDecoration(labelText: 'Product'),
                items: [
                  for (final p in store.products)
                    DropdownMenuItem(
                      value: p.id,
                      child: Text(
                        '${p.name} · stock ${p.stock} ${p.unit}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  final picked = store.productById(value);
                  if (picked == null) return;
                  line.productId = value;
                  line.price.text = _priceText(picked.salePrice);
                  onChanged();
                },
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 76,
              child: TextFormField(
                key: ValueKey('so-qty-$index'),
                controller: line.qty,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: 'Qty (${product.unit})'),
                onChanged: (_) => onChanged(),
                validator: (value) {
                  final parsed = int.tryParse(value?.trim() ?? '');
                  return parsed == null || parsed <= 0 ? 'Above zero' : null;
                },
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 96,
              child: TextFormField(
                key: ValueKey('so-price-$index'),
                controller: line.price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: const InputDecoration(labelText: 'Price (Rs)'),
                onChanged: (_) => onChanged(),
                validator: (value) {
                  final parsed = double.tryParse(value?.trim() ?? '');
                  return parsed == null || parsed < 0 ? 'Invalid' : null;
                },
              ),
            ),
            IconButton(
              tooltip: 'Remove line',
              onPressed: canRemove ? onRemove : null,
              icon: const Icon(Icons.remove_circle_outline_rounded),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          overStock
              ? 'Only ${product.stock} ${product.unit} in stock — '
                  'this order asks for $wantedForProduct.'
              : '${product.stock} ${product.unit} in stock · '
                  'line total ${money(line.lineTotal)}',
          style: TextStyle(
            fontSize: 12.5,
            color: overStock ? AppColors.danger : AppColors.muted,
            fontWeight: overStock ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}

String _priceText(double price) =>
    price == price.roundToDouble() ? '${price.round()}' : '$price';

class _LineDraft {
  _LineDraft.forProduct(Product product)
      : productId = product.id,
        qty = TextEditingController(
          text: '${math.min(10, math.max(1, product.stock))}',
        ),
        price = TextEditingController(text: _priceText(product.salePrice));

  String productId;
  final TextEditingController qty;
  final TextEditingController price;

  int get quantity => int.tryParse(qty.text.trim()) ?? 0;
  double get unitPrice => double.tryParse(price.text.trim()) ?? 0;
  double get lineTotal => quantity * unitPrice;

  void dispose() {
    qty.dispose();
    price.dispose();
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.store, required this.order});

  final InventoryStore store;
  final SalesOrder order;

  Color get _statusColor => switch (order.status) {
        SalesOrderStatus.confirmed => AppColors.primary,
        SalesOrderStatus.packed => AppColors.warning,
        SalesOrderStatus.shipped => AppColors.accent,
        SalesOrderStatus.delivered => AppColors.success,
        SalesOrderStatus.cancelled => AppColors.muted,
      };

  String get _subtitle {
    final city = order.customerId == null
        ? null
        : store.customerById(order.customerId!)?.city;
    final placed =
        'Placed ${dateLabel(order.createdAt)}${city == null ? '' : ' · $city'}';
    return switch (order.status) {
      SalesOrderStatus.delivered when order.deliveredAt != null =>
        '$placed · delivered ${dateLabel(order.deliveredAt!)}',
      SalesOrderStatus.shipped when order.shippedAt != null =>
        '$placed · shipped ${dateLabel(order.shippedAt!)} · '
            'due ${dateLabel(order.dueAt)}',
      _ => '$placed · due ${dateLabel(order.dueAt)}'
          '${order.isOverdue ? ' · overdue' : ''}',
    };
  }

  void _advance(BuildContext context) {
    final error = store.advanceSalesOrder(order.id);
    final message = error ??
        switch (order.status) {
          SalesOrderStatus.confirmed =>
            '${order.number} packed — ready to ship.',
          SalesOrderStatus.packed =>
            '${order.number} shipped — ${order.totalUnits} units '
                'deducted from stock.',
          SalesOrderStatus.shipped =>
            '${order.number} delivered. Sale complete.',
          _ => '${order.number} updated.',
        };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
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
                      Icons.point_of_sale_rounded,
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
                          '${order.number} · ${order.customerName}',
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
                          _subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
                          '${item.quantity} × ${money(item.unitPrice)}',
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
              _AuroraDispatch(order: order, color: _statusColor),
              if (order.isOpen) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _advance(context),
                      icon: Icon(switch (order.status) {
                        SalesOrderStatus.confirmed => Icons.inventory_2_rounded,
                        SalesOrderStatus.packed => Icons.local_shipping_rounded,
                        _ => Icons.where_to_vote_rounded,
                      }),
                      label: Text(switch (order.status) {
                        SalesOrderStatus.confirmed => 'Mark packed',
                        SalesOrderStatus.packed => 'Ship order',
                        _ => 'Mark delivered',
                      }),
                    ),
                    if (order.canCancel)
                      OutlinedButton.icon(
                        onPressed: () {
                          final error = store.cancelSalesOrder(order.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                error ??
                                    '${order.number} cancelled — no stock '
                                        'was deducted.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text('Cancel order'),
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: AppColors.muted,
                          ),
                          SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'Stock deducted — cancellation closed',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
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
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// The Aurora Dispatch: Confirmed → Packed → Shipped → Delivered as a
/// courier track. The gradient beam fills to the current stage, a glowing
/// courier dot rides the beam on a loop while the order is open, and the
/// current stage node pulses to draw the eye.
class _AuroraDispatch extends StatefulWidget {
  const _AuroraDispatch({required this.order, required this.color});

  final SalesOrder order;
  final Color color;

  @override
  State<_AuroraDispatch> createState() => _AuroraDispatchState();
}

class _AuroraDispatchState extends State<_AuroraDispatch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  static const _stages = [
    ('Confirmed', Icons.fact_check_rounded),
    ('Packed', Icons.inventory_2_rounded),
    ('Shipped', Icons.local_shipping_rounded),
    ('Delivered', Icons.where_to_vote_rounded),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    if (order.status == SalesOrderStatus.cancelled) {
      return Row(
        children: [
          Icon(Icons.block_rounded, size: 16, color: AppColors.muted),
          SizedBox(width: 7),
          Expanded(
            child: Text(
              'This order was cancelled before shipping — no stock was '
              'deducted.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
        ],
      );
    }

    final stage = order.status.stageIndex;
    final progress = order.status.dispatchProgress;
    const nodeSize = 30.0;
    const trackY = 17.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const inset = 36.0;
        double centerX(int i) => inset + (width - inset * 2) * (i / 3);

        return SizedBox(
          height: 66,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final pulse = (t * 2) % 1;
              final ringSize = nodeSize + 18 * pulse;
              final courierT = Curves.easeInOut.transform(t);
              final courierX =
                  centerX(0) + (centerX(stage) - centerX(0)) * courierT;
              final courierOpacity = t < 0.08
                  ? t / 0.08
                  : t > 0.88
                      ? (1 - t) / 0.12
                      : 1.0;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Track bed.
                  Positioned(
                    left: centerX(0),
                    right: width - centerX(3),
                    top: trackY - 3,
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.border.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  // Gradient beam filling to the current stage.
                  Positioned(
                    left: centerX(0),
                    top: trackY - 3,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: progress),
                      duration: const Duration(milliseconds: 1100),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => Container(
                        width: (centerX(3) - centerX(0)) * value,
                        height: 6,
                        decoration: BoxDecoration(
                          gradient: AppColors.heroGradient,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: widget.color.withValues(alpha: 0.45),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Pulsing ring around the current stage.
                  if (order.isOpen)
                    Positioned(
                      left: centerX(stage) - ringSize / 2,
                      top: trackY - ringSize / 2,
                      child: Container(
                        width: ringSize,
                        height: ringSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: widget.color.withValues(
                              alpha: 0.5 * (1 - pulse),
                            ),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  // Stage nodes and labels.
                  for (var i = 0; i < _stages.length; i++) ...[
                    Positioned(
                      left: centerX(i) - nodeSize / 2,
                      top: trackY - nodeSize / 2,
                      child: Container(
                        width: nodeSize,
                        height: nodeSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: i < stage
                              ? AppColors.heroGradient
                              : i == stage
                                  ? LinearGradient(
                                      colors: [
                                        widget.color,
                                        widget.color.withValues(alpha: 0.65),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    )
                                  : null,
                          color: i > stage ? Colors.white : null,
                          border: i > stage
                              ? Border.all(color: AppColors.border, width: 1.6)
                              : null,
                          boxShadow: i <= stage
                              ? [
                                  BoxShadow(
                                    color: widget.color.withValues(alpha: 0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : const [],
                        ),
                        child: Icon(
                          i < stage ? Icons.check_rounded : _stages[i].$2,
                          size: 16,
                          color: i <= stage ? Colors.white : AppColors.muted,
                        ),
                      ),
                    ),
                    Positioned(
                      left: math.min(
                        math.max(centerX(i) - 38, 0),
                        math.max(width - 76, 0),
                      ),
                      top: trackY + nodeSize / 2 + 7,
                      width: 76,
                      child: Text(
                        _stages[i].$1,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              i <= stage ? FontWeight.w700 : FontWeight.normal,
                          color: i == stage
                              ? widget.color
                              : i < stage
                                  ? AppColors.ink
                                  : AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                  // Glowing courier dot riding the beam.
                  if (order.isOpen && progress > 0)
                    Positioned(
                      left: courierX - 8,
                      top: trackY - 8,
                      child: Opacity(
                        opacity: courierOpacity.clamp(0.0, 1.0),
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0EA5A4), Color(0xFF4F46E5)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: 0.65),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
