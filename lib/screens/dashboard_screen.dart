import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../models/models.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen(
      {super.key, required this.store, required this.onNavigate});

  final InventoryStore store;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final low = store.lowStockProducts;
    final recent = store.recentMovements.take(6).toList();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _HeroBanner(store: store, onNavigate: onNavigate),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1100
                ? 4
                : constraints.maxWidth >= 620
                    ? 2
                    : 1;
            final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
            final cards = [
              StatCard(
                label: 'Total products',
                value: '${store.products.length}',
                icon: Icons.inventory_2_outlined,
                color: AppColors.primary,
                caption: '${store.categories.length} categories',
              ),
              StatCard(
                label: 'Units in stock',
                value: '${store.totalUnits}',
                icon: Icons.warehouse_outlined,
                color: AppColors.accent,
                caption: '${store.suppliers.length} suppliers',
              ),
              StatCard(
                label: 'Stock value (cost)',
                value: compactMoney(store.stockValue),
                icon: Icons.payments_outlined,
                color: const Color(0xFF7C3AED),
                caption: 'Retail ${compactMoney(store.retailValue)}',
              ),
              StatCard(
                label: 'Need attention',
                value: '${low.length}',
                icon: Icons.warning_amber_rounded,
                color: AppColors.warning,
                caption: '${store.outOfStockCount} out of stock',
              ),
            ];
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final card in cards) SizedBox(width: width, child: card)
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final chart = SectionCard(
              title: 'Stock value by category',
              subtitle: 'Where your inventory money is sitting',
              child: _CategoryBars(store: store),
            );
            final alerts = SectionCard(
              title: 'Low-stock alerts',
              subtitle: low.isEmpty
                  ? 'Everything is comfortably stocked'
                  : '${low.length} products at or below reorder level',
              trailing: TextButton(
                onPressed: () => onNavigate(1),
                child: const Text('View products'),
              ),
              child: low.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline,
                              color: AppColors.success),
                          SizedBox(width: 10),
                          Text('No low-stock products right now.'),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        for (final product in low.take(6))
                          _LowStockRow(store: store, product: product),
                      ],
                    ),
            );
            if (constraints.maxWidth < 980) {
              return Column(
                  children: [chart, const SizedBox(height: 20), alerts]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: chart),
                const SizedBox(width: 20),
                Expanded(flex: 5, child: alerts),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: 'Recent stock movements',
          subtitle: 'Latest stock in, stock out and adjustments',
          trailing: TextButton(
            onPressed: () => onNavigate(3),
            child: const Text('View all'),
          ),
          child: recent.isEmpty
              ? const Text('No movements recorded yet.',
                  style: TextStyle(color: AppColors.muted))
              : Column(
                  children: [
                    for (final movement in recent)
                      MovementRow(store: store, movement: movement),
                  ],
                ),
        ),
      ],
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.store, required this.onNavigate});

  final InventoryStore store;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.30),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      padding: const EdgeInsets.all(28),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 24,
        runSpacing: 20,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Inventory at a glance',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${store.totalUnits} units worth ${money(store.stockValue)} at cost. '
                  '${store.lowStockProducts.length} products need reordering soon.',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 15,
                      height: 1.45),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primaryDark,
                      ),
                      onPressed: () => onNavigate(1),
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: const Text('Manage products'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.65)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => onNavigate(4),
                      icon: const Icon(Icons.assessment_outlined),
                      label: const Text('Open reports'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
            ),
            child: const Icon(Icons.warehouse_rounded,
                size: 62, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _CategoryBars extends StatelessWidget {
  const _CategoryBars({required this.store});

  final InventoryStore store;

  @override
  Widget build(BuildContext context) {
    final entries = store.valueByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxValue = entries.fold<double>(0, (m, e) => math.max(m, e.value));
    if (maxValue <= 0) {
      return const Text('Add products to see category values.',
          style: TextStyle(color: AppColors.muted));
    }
    return Column(
      children: [
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: Color(entry.key.colorValue),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(entry.key.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600))),
                    Text(compactMoney(entry.value),
                        style: const TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: entry.value / maxValue,
                    minHeight: 12,
                    backgroundColor: AppColors.background,
                    color: Color(entry.key.colorValue),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _LowStockRow extends StatelessWidget {
  const _LowStockRow({required this.store, required this.product});

  final InventoryStore store;
  final Product product;

  @override
  Widget build(BuildContext context) {
    final category = store.categoryById(product.categoryId);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          AvatarBadge(
              name: product.name, color: Color(category.colorValue), size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '${product.sku} • reorder at ${product.reorderLevel}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${product.stock} ${product.unit}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: product.isOutOfStock
                      ? AppColors.danger
                      : AppColors.warning,
                ),
              ),
              StatusPill(product: product),
            ],
          ),
        ],
      ),
    );
  }
}

class MovementRow extends StatelessWidget {
  const MovementRow({super.key, required this.store, required this.movement});

  final InventoryStore store;
  final StockMovement movement;

  @override
  Widget build(BuildContext context) {
    final product = store.productById(movement.productId);
    final isIn = movement.quantity > 0;
    final color = movement.type == MovementType.adjustment
        ? AppColors.warning
        : isIn
            ? AppColors.success
            : AppColors.danger;
    final icon = movement.type == MovementType.adjustment
        ? Icons.tune_rounded
        : isIn
            ? Icons.arrow_downward_rounded
            : Icons.arrow_upward_rounded;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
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
                  product?.name ?? 'Deleted product',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${movement.type.label} • ${movement.reason} • ${dateTimeLabel(movement.createdAt)}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            '${movement.quantity > 0 ? '+' : ''}${movement.quantity}',
            style: TextStyle(
                color: color, fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ],
      ),
    );
  }
}
