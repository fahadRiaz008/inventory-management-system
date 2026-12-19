import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'dashboard_screen.dart' show MovementRow;

class MovementsScreen extends StatefulWidget {
  const MovementsScreen({super.key, required this.store});

  final InventoryStore store;

  @override
  State<MovementsScreen> createState() => _MovementsScreenState();
}

class _MovementsScreenState extends State<MovementsScreen> {
  MovementType? _type;

  @override
  Widget build(BuildContext context) {
    final movements = widget.store.recentMovements
        .where((m) => _type == null || m.type == _type)
        .toList();
    final totalIn = widget.store.movements
        .where((m) => m.quantity > 0)
        .fold(0, (sum, m) => sum + m.quantity);
    final totalOut = widget.store.movements
        .where((m) => m.quantity < 0)
        .fold(0, (sum, m) => sum - m.quantity);

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeader(
          title: 'Stock movements',
          subtitle: 'Every stock in, stock out and adjustment, newest first',
          action: FilledButton.icon(
            onPressed: () => showMovementDialog(context, widget.store),
            icon: const Icon(Icons.swap_vert_rounded),
            label: const Text('Record movement'),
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
                  : 260,
              child: StatCard(
                label: 'Units received (all time)',
                value: '+$totalIn',
                icon: Icons.arrow_downward_rounded,
                color: AppColors.success,
              ),
            ),
            SizedBox(
              width: isMobile(context)
                  ? (MediaQuery.sizeOf(context).width - 44) / 2
                  : 260,
              child: StatCard(
                label: 'Units issued (all time)',
                value: '-$totalOut',
                icon: Icons.arrow_upward_rounded,
                color: AppColors.danger,
              ),
            ),
            SizedBox(
              width: isMobile(context)
                  ? (MediaQuery.sizeOf(context).width - 44) / 2
                  : 260,
              child: StatCard(
                label: 'Movements recorded',
                value: '${widget.store.movements.length}',
                icon: Icons.receipt_long_outlined,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        ChipScroller(
          children: [
            ChoiceChip(
              label: const Text('All movements'),
              selected: _type == null,
              onSelected: (_) => setState(() => _type = null),
            ),
            for (final type in MovementType.values)
              ChoiceChip(
                label: Text(type.label),
                selected: _type == type,
                onSelected: (_) => setState(() => _type = type),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (movements.isEmpty)
          const EmptyState(
            icon: Icons.swap_vert_rounded,
            title: 'No movements here',
            message: 'Record a stock movement and it will appear in this list.',
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  for (var i = 0; i < movements.length; i++) ...[
                    MovementRow(store: widget.store, movement: movements[i]),
                    if (i != movements.length - 1)
                      const Divider(
                        height: 1,
                        indent: 52,
                        color: AppColors.border,
                      ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

Future<void> showMovementDialog(
  BuildContext context,
  InventoryStore store, {
  Product? product,
}) async {
  if (store.products.isEmpty) {
    showSnack(context, 'Add a product first.');
    return;
  }
  final formKey = GlobalKey<FormState>();
  final quantity = TextEditingController();
  final reason = TextEditingController();
  var productId = product?.id ?? store.products.first.id;
  var type = MovementType.stockIn;
  String? error;

  await showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final selected = store.productById(productId);
        return AlertDialog(
          title: const Text('Record stock movement'),
          content: SizedBox(
            width: 500,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: productId,
                    decoration: const InputDecoration(labelText: 'Product'),
                    items: [
                      for (final p in store.products)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.name} (${p.stock} ${p.unit})'),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => productId = value ?? productId),
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<MovementType>(
                    segments: const [
                      ButtonSegment(
                        value: MovementType.stockIn,
                        label: Text('Stock In'),
                        icon: Icon(Icons.arrow_downward_rounded),
                      ),
                      ButtonSegment(
                        value: MovementType.stockOut,
                        label: Text('Stock Out'),
                        icon: Icon(Icons.arrow_upward_rounded),
                      ),
                      ButtonSegment(
                        value: MovementType.adjustment,
                        label: Text('Adjust'),
                        icon: Icon(Icons.tune_rounded),
                      ),
                    ],
                    selected: {type},
                    onSelectionChanged: (selection) =>
                        setState(() => type = selection.first),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: quantity,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Quantity *',
                      helperText: selected == null
                          ? null
                          : 'Currently ${selected.stock} ${selected.unit} in stock',
                    ),
                    validator: (value) {
                      final parsed = int.tryParse(value ?? '');
                      if (parsed == null || parsed <= 0) {
                        return 'Enter a quantity above zero';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: reason,
                    decoration: const InputDecoration(
                      labelText: 'Reason',
                      hintText: 'Purchase order, sale, damage…',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.danger,
                            size: 19,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              error!,
                              style: const TextStyle(color: AppColors.danger),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final result = store.recordMovement(
                  productId: productId,
                  type: type,
                  quantity: int.parse(quantity.text),
                  reason: reason.text,
                );
                if (result != null) {
                  setState(() => error = result);
                  return;
                }
                Navigator.pop(context);
                showSnack(context, '${type.label} recorded.');
              },
              child: const Text('Save movement'),
            ),
          ],
        );
      },
    ),
  );
}
