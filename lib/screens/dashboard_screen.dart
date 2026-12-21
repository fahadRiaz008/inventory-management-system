import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../models/models.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.store,
    required this.onNavigate,
  });

  final InventoryStore store;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final low = store.lowStockProducts;
    final recent = store.recentMovements.take(6).toList();
    return ListView(
      padding: pagePadding(context),
      children: [
        _HeroBanner(store: store, onNavigate: onNavigate),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1100
                ? 3
                : constraints.maxWidth >= 320
                    ? 2
                    : 1;
            final gap = constraints.maxWidth < 600 ? 12.0 : 16.0;
            final width =
                (constraints.maxWidth - (columns - 1) * gap) / columns;
            final cards = [
              StatCard(
                label: 'Total products',
                value: '${store.products.length}',
                icon: Icons.inventory_2_outlined,
                color: AppColors.primary,
                caption: '${store.categories.length} categories',
                numericValue: store.products.length.toDouble(),
                valueFormat: (v) => '${v.round()}',
              ),
              StatCard(
                label: 'Units in stock',
                value: '${store.totalUnits}',
                icon: Icons.warehouse_outlined,
                color: AppColors.accent,
                caption: '${store.suppliers.length} suppliers',
                numericValue: store.totalUnits.toDouble(),
                valueFormat: (v) => '${v.round()}',
              ),
              StatCard(
                label: 'Stock value (cost)',
                value: compactMoney(store.stockValue),
                icon: Icons.payments_outlined,
                color: const Color(0xFF7C3AED),
                caption: 'Retail ${compactMoney(store.retailValue)}',
                numericValue: store.stockValue,
                valueFormat: compactMoney,
              ),
              StatCard(
                label: 'Customers',
                value: '${store.customers.length}',
                icon: Icons.people_alt_rounded,
                color: AppColors.accent,
                caption: '${compactMoney(store.totalOutstanding)} outstanding',
                numericValue: store.customers.length.toDouble(),
                valueFormat: (v) => '${v.round()}',
              ),
              StatCard(
                label: 'Returns value',
                value: compactMoney(store.returnsValue),
                icon: Icons.assignment_return_rounded,
                color: AppColors.warning,
                caption: '${store.openReturns.length} open returns',
                numericValue: store.returnsValue,
                valueFormat: compactMoney,
              ),
              StatCard(
                label: 'Need attention',
                value: '${low.length}',
                icon: Icons.warning_amber_rounded,
                color: AppColors.warning,
                caption: '${store.outOfStockCount} out of stock',
                numericValue: low.length.toDouble(),
                valueFormat: (v) => '${v.round()}',
              ),
            ];
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < cards.length; i++)
                  SizedBox(
                    width: width,
                    child: FadeSlideIn(
                      delay: Duration(milliseconds: 90 * i),
                      child: cards[i],
                    ),
                  ),
              ],
            );
          },
        ),
        // Stock-flow graph only appears once real movements/orders exist,
        // so it never sits flat at zero on an empty database.
        if (store.movements.isNotEmpty ||
            store.purchaseOrders.isNotEmpty ||
            store.salesOrders.isNotEmpty) ...[
          const SizedBox(height: 20),
          ScrollReveal(child: _StockFlowCard(store: store)),
        ],
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final chart = SectionCard(
              title: 'Category Shelves',
              subtitle: 'Boxes show how full each shelf is',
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
                          Icon(
                            Icons.check_circle_outline,
                            color: AppColors.success,
                          ),
                          SizedBox(width: 10),
                          Text('No low-stock products right now.'),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < low.take(6).length; i++)
                          FadeSlideIn(
                            delay: Duration(milliseconds: 70 * i),
                            offset: const Offset(14, 0),
                            child: _LowStockRow(store: store, product: low[i]),
                          ),
                      ],
                    ),
            );
            if (constraints.maxWidth < 980) {
              return Column(
                children: [chart, const SizedBox(height: 20), alerts],
              );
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
              ? Text(
                  'No movements recorded yet.',
                  style: TextStyle(color: AppColors.muted),
                )
              : Column(
                  children: [
                    for (var i = 0; i < recent.length; i++)
                      FadeSlideIn(
                        delay: Duration(milliseconds: 70 * i),
                        offset: const Offset(14, 0),
                        child: MovementRow(store: store, movement: recent[i]),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Stock in vs out over the last 14 days — animated draw-on graph
/// (Claude-onboard suggestion applied 2026-12-21).
class _StockFlowCard extends StatelessWidget {
  const _StockFlowCard({required this.store});
  final InventoryStore store;

  @override
  Widget build(BuildContext context) {
    // Events: stock movements when present, otherwise orders (purchase
    // received = in, sales shipped/created = out) so the graph always
    // shows real flow even before any movement is recorded.
    final events = <(DateTime, double)>[
      if (store.movements.isNotEmpty)
        for (final m in store.movements) (m.createdAt, m.quantity.toDouble())
      else ...[
        for (final o in store.purchaseOrders)
          (o.receivedAt ?? o.createdAt, o.totalUnits.toDouble()),
        for (final o in store.salesOrders)
          (o.shippedAt ?? o.createdAt, -o.totalUnits.toDouble()),
      ],
    ];
    var today = DateTime.now();
    // Anchor on today only when an event really falls in the last 14
    // days; otherwise (older or future-dated demo data) anchor on the
    // latest event so the graph never looks dead.
    if (events.isNotEmpty) {
      final latest =
          events.map((e) => e.$1).reduce((a, b) => a.isAfter(b) ? a : b);
      final age = today.difference(latest).inDays;
      if (age < 0 || age >= 14) today = latest;
    }
    final days = List.generate(
      14,
      (i) => DateTime(today.year, today.month, today.day - (13 - i)),
    );
    final inV = List<double>.filled(14, 0);
    final outV = List<double>.filled(14, 0);
    for (final e in events) {
      final d = DateTime(e.$1.year, e.$1.month, e.$1.day);
      final idx = days.indexWhere((x) => x == d);
      if (idx < 0) continue;
      if (e.$2 > 0) {
        inV[idx] += e.$2;
      } else {
        outV[idx] += -e.$2;
      }
    }
    final totalIn = inV.fold<double>(0, (a, b) => a + b);
    final totalOut = outV.fold<double>(0, (a, b) => a + b);
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return SectionCard(
      title: 'Stock flow — last 14 days',
      subtitle: 'Stock in vs stock out, day by day',
      trailing: Wrap(
        spacing: 14,
        children: [
          _LegendDot(
            color: AppColors.success,
            label: 'In +${totalIn.round()}',
          ),
          _LegendDot(
            color: AppColors.warning,
            label: 'Out −${totalOut.round()}',
          ),
        ],
      ),
      child: AnimatedFlowChart(
        inValues: inV,
        outValues: outV,
        labels: [for (final d in days) '${d.day} ${months[d.month - 1]}'],
        height: isMobile(context) ? 150 : 190,
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 13,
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
    final mobile = isMobile(context);
    final wide = MediaQuery.sizeOf(context).width >= 1280;
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F5C4A).withValues(alpha: 0.35),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(child: AuroraOrbs()),
          Padding(
            padding: EdgeInsets.all(mobile ? 16 : 28),
            child: Flex(
              direction: wide ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: wide
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: Image.network(
                              'icons/Icon-512.png',
                              width: 34,
                              height: 34,
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, st) => const Icon(Icons.inventory_2_rounded, color: Color(0xFF0F5C4A)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'STOCK ROOM',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Total Stock Value',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedCount(
                        value: store.stockValue,
                        format: (v) => 'Rs ${compactMoney(v).replaceAll('Rs ', '')}',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: mobile ? 32 : 46,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${store.totalUnits} units across ${store.categories.length} categories. '
                        '${store.lowStockProducts.length} products need reordering soon.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 14.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF0F5C4A),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 15,
                              ),
                            ),
                            onPressed: () => onNavigate(5),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('New Sale'),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => onNavigate(1),
                            icon: const Icon(Icons.inventory_2_outlined),
                            label: Text(mobile ? 'Products' : 'Manage products'),
                          ),
                        ],
                      ),
                      if (mobile) ...[
                        const SizedBox(height: 20),
                        _MobileShelfStrip(store: store),
                      ],
                    ],
                  ),
                ),
                if (wide) ...[
                  const SizedBox(width: 28),
                  Expanded(child: _ShelfWall(store: store)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Stock Room signature: category shelves filled with little boxes.
/// A short shelf shows an amber gap — reorder soon.
class _ShelfWall extends StatelessWidget {
  const _ShelfWall({required this.store});
  final InventoryStore store;

  @override
  Widget build(BuildContext context) {
    final entries = store.valueByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxValue = entries.fold<double>(0, (m, e) => math.max(m, e.value));
    final shown = entries.take(5).toList();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Crate label with the app logo stamped on it.
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFC9A227).withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.network(
                      'icons/Icon-512.png',
                      width: 30,
                      height: 30,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, st) => const Icon(Icons.inventory_2_rounded, color: Color(0xFF0F5C4A)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'STOCK ROOM',
                        style: TextStyle(
                          color: Color(0xFF083B30),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.6,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'ALL SHELVES ORGANISED',
                        style: TextStyle(
                          color: Color(0xFF5C4A12),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 0) const SizedBox(width: 14),
                Expanded(
                  child: _Shelf(
                    name: shown[i].key.name,
                    color: Color(shown[i].key.colorValue),
                    fill: maxValue <= 0 ? 0 : shown[i].value / maxValue,
                    delay: Duration(milliseconds: 160 * i),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Shelf extends StatelessWidget {
  const _Shelf({
    required this.name,
    required this.color,
    required this.fill,
    required this.delay,
  });
  final String name;
  final Color color;
  final double fill;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final pct = (fill.clamp(0.0, 1.0) * 100).round();
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.inventory_2_rounded,
              size: 14,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          AnimatedGradientBar(
            value: fill.clamp(0.0, 1.0),
            color: color,
            height: 7,
            delay: delay,
          ),
          const SizedBox(height: 7),
          Text(
            '$pct% full',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
          if (fill < 0.45) ...[
            const SizedBox(height: 7),
            const Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    size: 13, color: Color(0xFFE8A33D)),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Reorder soon',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFFE8A33D),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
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
      return Text(
        'Add products to see category values.',
        style: TextStyle(color: AppColors.muted),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < entries.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Color(entries[i].key.colorValue)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.inventory_2_rounded,
                        size: 19,
                        color: Color(entries[i].key.colorValue),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        entries[i].key.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    _MiniBoxes(
                      color: Color(entries[i].key.colorValue),
                      fill: entries[i].value / maxValue,
                    ),
                    const SizedBox(width: 12),
                    AnimatedCount(
                      value: store.stockValue <= 0
                          ? 0
                          : entries[i].value / store.stockValue * 100,
                      format: (v) =>
                          '${compactMoney(entries[i].value)} • ${v.round()}%',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FadeSlideIn(
                  delay: Duration(milliseconds: 90 * i),
                  offset: const Offset(0, 6),
                  child: AnimatedGradientBar(
                    value: entries[i].value / maxValue,
                    color: Color(entries[i].key.colorValue),
                    delay: Duration(milliseconds: 180 * i),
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
    final level = product.reorderLevel <= 0
        ? 0.0
        : (product.stock / product.reorderLevel).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
        children: [
          AvatarBadge(
            name: product.name,
            color: Color(category.colorValue),
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  '${product.sku} • reorder at ${product.reorderLevel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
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
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 52),
            child: AnimatedGradientBar(
              value: level,
              height: 7,
              color: product.isOutOfStock
                  ? AppColors.danger
                  : AppColors.warning,
            ),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  '${movement.type.label} • ${movement.reason} • ${dateTimeLabel(movement.createdAt)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            '${movement.quantity > 0 ? '+' : ''}${movement.quantity}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

/// Five little shelf boxes, filled by category share.
class _MiniBoxes extends StatelessWidget {
  const _MiniBoxes({required this.color, required this.fill});
  final Color color;
  final double fill;

  @override
  Widget build(BuildContext context) {
    final filled = (fill.clamp(0.0, 1.0) * 5).round().clamp(0, 5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var b = 0; b < 5; b++)
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: FadeSlideIn(
              delay: Duration(milliseconds: 90 * b),
              offset: const Offset(0, 6),
              child: Container(
                width: 15,
                height: 16,
                decoration: BoxDecoration(
                  color: b < filled
                      ? color
                      : color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(
                  Icons.inventory_2_rounded,
                  size: 10,
                  color: b < filled
                      ? Colors.white
                      : color.withValues(alpha: 0.45),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Mobile Stock Room strip: one shelf line of category boxes.
class _MobileShelfStrip extends StatelessWidget {
  const _MobileShelfStrip({required this.store});
  final InventoryStore store;

  @override
  Widget build(BuildContext context) {
    final entries = store.valueByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxValue = entries.fold<double>(0, (m, e) => math.max(m, e.value));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Color(entries[i].key.colorValue),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  SizedBox(
                    width: 104,
                    child: Text(
                      entries[i].key.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: AnimatedGradientBar(
                      value: maxValue <= 0
                          ? 0
                          : (entries[i].value / maxValue).clamp(0.0, 1.0),
                      color: Color(entries[i].key.colorValue),
                      height: 6,
                      delay: Duration(milliseconds: 140 * i),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 38,
                    child: Text(
                      '${maxValue <= 0 ? 0 : (entries[i].value / maxValue * 100).round()}%',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
