import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key, required this.store});

  final InventoryStore store;

  @override
  Widget build(BuildContext context) {
    final topProducts = List.of(store.products)
      ..sort((a, b) => b.stockValue.compareTo(a.stockValue));
    final reorder = store.lowStockProducts;
    final grossMargin = store.retailValue - store.stockValue;

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeader(
          title: 'Reports',
          subtitle: 'Valuation, category breakdown and reorder planning',
          action: FilledButton.icon(
            onPressed: () => _showCsv(context),
            icon: const Icon(Icons.download_rounded),
            label: const Text('Export CSV'),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: isMobile(context) ? 12 : 16,
          runSpacing: isMobile(context) ? 12 : 16,
          children: [
            SizedBox(
              width: isMobile(context)
                  ? (MediaQuery.sizeOf(context).width - 44) / 2
                  : 270,
              child: StatCard(
                label: 'Inventory value (cost)',
                value: money(store.stockValue),
                icon: Icons.account_balance_wallet_outlined,
                color: AppColors.primary,
              ),
            ),
            SizedBox(
              width: isMobile(context)
                  ? (MediaQuery.sizeOf(context).width - 44) / 2
                  : 270,
              child: StatCard(
                label: 'Retail value',
                value: money(store.retailValue),
                icon: Icons.sell_outlined,
                color: AppColors.accent,
              ),
            ),
            SizedBox(
              width: isMobile(context)
                  ? (MediaQuery.sizeOf(context).width - 44) / 2
                  : 270,
              child: StatCard(
                label: 'Potential gross margin',
                value: money(grossMargin),
                icon: Icons.trending_up_rounded,
                color: const Color(0xFF7C3AED),
                caption: store.stockValue <= 0
                    ? null
                    : '${(grossMargin / store.stockValue * 100).toStringAsFixed(0)}% on cost',
              ),
            ),
            SizedBox(
              width: isMobile(context)
                  ? (MediaQuery.sizeOf(context).width - 44) / 2
                  : 270,
              child: StatCard(
                label: 'Products to reorder',
                value: '${reorder.length}',
                icon: Icons.shopping_cart_outlined,
                color: AppColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final categoryCard = SectionCard(
              title: 'Value by category',
              subtitle: 'Units, cost value and share of inventory',
              child: Column(
                children: [
                  Center(
                    child: AnimatedDonut(
                      values: [
                        for (final c in store.categories)
                          store.valueByCategory[c] ?? 0,
                      ],
                      colors: [
                        for (final c in store.categories)
                          Color(c.colorValue),
                      ],
                      centerValue: compactMoney(store.stockValue),
                      centerLabel: 'stock value',
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (final category in store.categories) ...[
                    _CategoryReportRow(store: store, categoryId: category.id),
                    if (category != store.categories.last)
                      Divider(height: 22, color: AppColors.border),
                  ],
                ],
              ),
            );
            final topCard = SectionCard(
              title: 'Top products by stock value',
              subtitle: 'Your most valuable lines right now',
              child: Column(
                children: [
                  for (var i = 0; i < topProducts.take(6).length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: AppColors.primary.withValues(
                              alpha: 0.12,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  topProducts[i].name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                                Text(
                                  '${topProducts[i].stock} ${topProducts[i].unit} • ${store.categoryById(topProducts[i].categoryId).name}',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            money(topProducts[i].stockValue),
                            maxLines: 1,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
            if (constraints.maxWidth < 980) {
              return Column(
                children: [categoryCard, const SizedBox(height: 20), topCard],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: categoryCard),
                const SizedBox(width: 20),
                Expanded(child: topCard),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: 'Reorder list',
          subtitle:
              'Products at or below their reorder level, with suggested order quantities',
          child: reorder.isEmpty
              ? Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: AppColors.success,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Nothing to reorder — stock levels look healthy.',
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    for (final product in reorder)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 4,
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
                                    '${product.sku} • ${store.supplierById(product.supplierId).name} • '
                                    '${store.supplierById(product.supplierId).leadTimeDays}-day lead time',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: isMobile(context) ? 72 : 130,
                              child: Text(
                                '${product.stock} / ${product.reorderLevel} ${product.unit}',
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: product.isOutOfStock
                                      ? AppColors.danger
                                      : AppColors.warning,
                                ),
                              ),
                            ),
                            SizedBox(width: isMobile(context) ? 10 : 18),
                            SizedBox(
                              width: isMobile(context) ? 96 : 170,
                              child: Text(
                                'Order ${(product.reorderLevel * 2 - product.stock).clamp(1, 100000)} ${product.unit} '
                                '(${money((product.reorderLevel * 2 - product.stock).clamp(1, 100000) * product.costPrice)})',
                                textAlign: TextAlign.end,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _showCsv(BuildContext context) async {
    final csv = store.productsCsv();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Products CSV export'),
        content: SizedBox(
          width: 720,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Copy this CSV and paste it into Excel, Google Sheets or save it as a .csv file.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              Container(
                constraints: const BoxConstraints(maxHeight: 320),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    csv,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csv));
              if (context.mounted) {
                Navigator.pop(context);
                showSnack(context, 'CSV copied to clipboard.');
              }
            },
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copy CSV'),
          ),
        ],
      ),
    );
  }
}

class _CategoryReportRow extends StatelessWidget {
  const _CategoryReportRow({required this.store, required this.categoryId});

  final InventoryStore store;
  final String categoryId;

  @override
  Widget build(BuildContext context) {
    final category = store.categoryById(categoryId);
    final products =
        store.products.where((p) => p.categoryId == categoryId).toList();
    final units = products.fold(0, (sum, p) => sum + p.stock);
    final value = products.fold<double>(0, (sum, p) => sum + p.stockValue);
    final share = store.stockValue <= 0 ? 0.0 : value / store.stockValue;
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: Color(category.colorValue),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              Text(
                '${products.length} products • $units units',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: share,
                  minHeight: 8,
                  backgroundColor: AppColors.background,
                  color: Color(category.colorValue),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              money(value),
              maxLines: 1,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            Text(
              '${(share * 100).toStringAsFixed(1)}%',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }
}
