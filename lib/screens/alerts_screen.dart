import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// One place for everything that needs attention: out-of-stock and
/// low-stock products, overdue purchase deliveries and overdue sales
/// orders. Opened from the header bell.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({
    super.key,
    required this.store,
    required this.onNavigate,
  });

  final InventoryStore store;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final out = store.products.where((p) => p.isOutOfStock).toList();
    final low =
        store.products.where((p) => p.isLowStock && !p.isOutOfStock).toList();
    final overduePo = store.purchaseOrders.where((o) => o.isOverdue).toList();
    final overdueSo = store.salesOrders.where((o) => o.isOverdue).toList();
    final total = out.length + low.length + overduePo.length + overdueSo.length;

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeader(
          title: 'Alerts',
          subtitle: total == 0
              ? 'Everything looks healthy'
              : '$total thing${total == 1 ? '' : 's'} need your attention',
        ),
        const SizedBox(height: 20),
        if (total == 0)
          const EmptyState(
            icon: Icons.verified_outlined,
            title: 'All clear',
            message: 'No low stock, no overdue orders. Nice work.',
          ),
        if (out.isNotEmpty) ...[
          SectionCard(
            title: 'Out of stock (${out.length})',
            subtitle: 'These cannot be sold until restocked',
            child: Column(
              children: [
                for (final p in out)
                  _AlertRow(
                    icon: Icons.remove_shopping_cart_outlined,
                    color: AppColors.danger,
                    title: p.name,
                    detail: '${p.sku} · reorder at ${p.reorderLevel} ${p.unit}',
                    level: 0.04,
                    actionLabel: 'Order',
                    onTap: () => onNavigate(4),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (low.isNotEmpty) ...[
          SectionCard(
            title: 'Low stock (${low.length})',
            subtitle: 'At or below their reorder level',
            child: Column(
              children: [
                for (final p in low)
                  _AlertRow(
                    icon: Icons.warning_amber_rounded,
                    color: AppColors.warning,
                    title: p.name,
                    detail:
                        '${p.stock} ${p.unit} left · reorder at ${p.reorderLevel}',
                    level: p.reorderLevel <= 0
                        ? 0
                        : (p.stock / p.reorderLevel).clamp(0.0, 1.0),
                    actionLabel: 'Order',
                    onTap: () => onNavigate(4),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (overduePo.isNotEmpty) ...[
          SectionCard(
            title: 'Overdue deliveries (${overduePo.length})',
            subtitle: 'Purchase orders past their expected date',
            child: Column(
              children: [
                for (final o in overduePo)
                  _AlertRow(
                    icon: Icons.local_shipping_outlined,
                    color: AppColors.danger,
                    title:
                        '${o.number} · ${store.supplierById(o.supplierId).name}',
                    detail:
                        'Expected ${dateLabel(o.expectedAt)} · ${money(o.total)}',
                    actionLabel: 'View',
                    onTap: () => onNavigate(4),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (overdueSo.isNotEmpty)
          SectionCard(
            title: 'Overdue sales orders (${overdueSo.length})',
            subtitle: 'Customer orders past their due date',
            child: Column(
              children: [
                for (final o in overdueSo)
                  _AlertRow(
                    icon: Icons.point_of_sale_outlined,
                    color: AppColors.warning,
                    title: '${o.number} · ${o.customerName}',
                    detail: 'Due ${dateLabel(o.dueAt)} · ${money(o.total)}',
                    actionLabel: 'View',
                    onTap: () => onNavigate(5),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.detail,
    required this.actionLabel,
    required this.onTap,
    this.level = 0.5,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;
  final String actionLabel;
  final VoidCallback onTap;
  final double level;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                AnimatedGradientBar(height: 7, value: level, color: color),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(onPressed: onTap, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
