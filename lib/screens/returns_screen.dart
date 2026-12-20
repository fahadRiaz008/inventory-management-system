import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../models/models.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// Returns — closing the sales cycle. A return is raised against a
/// shipped/delivered sales order, can never exceed what was sold, and
/// restocks exactly once when the units come back resellable (damaged
/// units close without touching stock).
///
/// Signature touch for this module: the **Aurora Return Loop**. Where the
/// Aurora Dispatch rides a straight beam out to the customer, the Return
/// Loop bends back on itself — an animated dashed arc loops from the
/// final stage home to the first, with a glowing parcel dot travelling
/// the arc backwards while the return is open and the current stage
/// node breathing with a pulsing ring.
class ReturnsScreen extends StatefulWidget {
  const ReturnsScreen({super.key, required this.store});

  final InventoryStore store;

  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends State<ReturnsScreen> {
  ReturnStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final returns = store.returns
        .where((r) => _filter == null || r.status == _filter)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeader(
          title: 'Returns',
          subtitle: 'Goods coming back, looped into stock',
          action: FilledButton.icon(
            onPressed: () => _showCreateDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('New return'),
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
                label: 'Open returns',
                value: '${store.openReturns.length}',
                numericValue: store.openReturns.length.toDouble(),
                valueFormat: (v) => '${v.round()}',
                icon: Icons.assignment_return_rounded,
                color: AppColors.warning,
                caption: 'in the return loop',
              ),
              StatCard(
                label: 'Returns value',
                value: compactMoney(store.returnsValue),
                numericValue: store.returnsValue,
                valueFormat: compactMoney,
                icon: Icons.payments_rounded,
                color: AppColors.accent,
                caption: 'refund / credit value',
              ),
              StatCard(
                label: 'Restocked value',
                value: compactMoney(store.restockedReturnsValue),
                numericValue: store.restockedReturnsValue,
                valueFormat: compactMoney,
                icon: Icons.shelves,
                color: AppColors.success,
                caption: 'back on the shelf',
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
            for (final status in ReturnStatus.values)
              ChoiceChip(
                label: Text(status.label),
                selected: _filter == status,
                onSelected: (_) => setState(() => _filter = status),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (returns.isEmpty)
          const EmptyState(
            icon: Icons.assignment_return_outlined,
            title: 'No returns here',
            message: 'Raise one against a shipped or delivered sales order '
                'and watch it ride the Aurora Return Loop back into stock.',
          )
        else
          for (var i = 0; i < returns.length; i++) ...[
            FadeSlideIn(
              delay: Duration(milliseconds: 60 * i),
              child: _ReturnCard(store: store, salesReturn: returns[i]),
            ),
            const SizedBox(height: 14),
          ],
      ],
    );
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    final store = widget.store;
    final orders = store.returnableOrders;
    if (orders.isEmpty) {
      showSnack(
        context,
        'No shipped or delivered orders yet — returns need one of those.',
      );
      return;
    }
    final formKey = GlobalKey<FormState>();
    final note = TextEditingController();
    // One quantity controller per order line, created lazily so switching
    // orders in the dialog keeps what was typed for each.
    final qtyControllers = <String, TextEditingController>{};
    TextEditingController qtyFor(SalesOrder order, SalesOrderItem item) =>
        qtyControllers.putIfAbsent(
          '${order.id}:${item.productId}',
          () => TextEditingController(text: '0'),
        );

    var selectedOrder = orders.first;
    var reason = ReturnReason.qualityIssue;
    var condition = ReturnCondition.resellable;
    String? errorText;

    final createdNumber = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) {
          final refundTotal = selectedOrder.items.fold(0.0, (sum, item) {
            final qty =
                int.tryParse(qtyFor(selectedOrder, item).text.trim()) ?? 0;
            return sum + qty * item.unitPrice;
          });

          return AlertDialog(
            title: const Text('New return'),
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
                        key: const ValueKey('return-order'),
                        initialValue: selectedOrder.id,
                        decoration: const InputDecoration(
                          labelText: 'Sales order',
                        ),
                        items: [
                          for (final order in orders)
                            DropdownMenuItem(
                              value: order.id,
                              child: Text(
                                '${order.number} · ${order.customerName} · '
                                '${order.status.label}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setLocal(() {
                            selectedOrder = orders.firstWhere(
                              (o) => o.id == value,
                            );
                            errorText = null;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'How many units are coming back?',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      for (final item in selectedOrder.items) ...[
                        _returnLineEditor(
                          store: store,
                          order: selectedOrder,
                          item: item,
                          controller: qtyFor(selectedOrder, item),
                          onChanged: () => setLocal(() => errorText = null),
                        ),
                        const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 4),
                      DropdownButtonFormField<ReturnReason>(
                        isExpanded: true,
                        initialValue: reason,
                        decoration: const InputDecoration(labelText: 'Reason'),
                        items: [
                          for (final value in ReturnReason.values)
                            DropdownMenuItem(
                              value: value,
                              child: Text(value.label),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setLocal(() => reason = value);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Condition of the returned units',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 9,
                        runSpacing: 9,
                        children: [
                          ChoiceChip(
                            avatar: const Icon(Icons.shelves, size: 17),
                            label: const Text('Resellable — restock'),
                            selected: condition == ReturnCondition.resellable,
                            onSelected: (_) => setLocal(
                              () => condition = ReturnCondition.resellable,
                            ),
                          ),
                          ChoiceChip(
                            avatar: const Icon(
                              Icons.broken_image_outlined,
                              size: 17,
                            ),
                            label: const Text('Damaged — no restock'),
                            selected: condition == ReturnCondition.damaged,
                            onSelected: (_) => setLocal(
                              () => condition = ReturnCondition.damaged,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: note,
                        decoration: const InputDecoration(
                          labelText: 'Note (optional)',
                          hintText: 'Anything the warehouse should know',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Return value ${money(refundTotal)}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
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
                  final result = store.createReturn(
                    salesOrderId: selectedOrder.id,
                    items: [
                      for (final item in selectedOrder.items)
                        ReturnItem(
                          productId: item.productId,
                          quantity: int.tryParse(
                                qtyFor(selectedOrder, item).text.trim(),
                              ) ??
                              0,
                          unitPrice: item.unitPrice,
                        ),
                    ],
                    reason: reason,
                    condition: condition,
                    note: note.text,
                  );
                  if (result.error != null) {
                    setLocal(() => errorText = result.error);
                    return;
                  }
                  Navigator.pop(context, result.salesReturn!.number);
                },
                child: const Text('Create return'),
              ),
            ],
          );
        },
      ),
    );
    // Dispose after the dialog's exit animation finishes rebuilding.
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      note.dispose();
      for (final controller in qtyControllers.values) {
        controller.dispose();
      }
    });
    if (createdNumber != null && context.mounted) {
      showSnack(
        context,
        '$createdNumber requested — approve it to start the return loop.',
      );
    }
  }

  Widget _returnLineEditor({
    required InventoryStore store,
    required SalesOrder order,
    required SalesOrderItem item,
    required TextEditingController controller,
    required VoidCallback onChanged,
  }) {
    final product = store.productById(item.productId);
    final returnable = store.returnableQuantity(order, item.productId);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 14),
          child: Icon(
            Icons.inventory_2_outlined,
            size: 18,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text(
                product?.name ?? 'Removed product',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                'Sold ${item.quantity} · $returnable can still come back · '
                '${money(item.unitPrice)} each',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 84,
          child: TextFormField(
            key: ValueKey('return-qty-${item.productId}'),
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Qty'),
            onChanged: (_) => onChanged(),
            validator: (value) {
              final parsed = int.tryParse(value?.trim() ?? '');
              if (parsed == null || parsed < 0) return 'Invalid';
              if (parsed > returnable) return 'Max $returnable';
              return null;
            },
          ),
        ),
      ],
    );
  }
}

class _ReturnCard extends StatelessWidget {
  const _ReturnCard({required this.store, required this.salesReturn});

  final InventoryStore store;
  final SalesReturn salesReturn;

  Color get _statusColor => switch (salesReturn.status) {
        ReturnStatus.requested => AppColors.warning,
        ReturnStatus.approved => AppColors.accent,
        ReturnStatus.received => AppColors.primary,
        ReturnStatus.restocked => AppColors.success,
        ReturnStatus.closed => AppColors.muted,
        ReturnStatus.rejected => AppColors.danger,
      };

  void _advance(BuildContext context) {
    final error = store.advanceReturn(salesReturn.id);
    final message = error ??
        switch (salesReturn.status) {
          ReturnStatus.requested =>
            '${salesReturn.number} approved — waiting for the goods.',
          ReturnStatus.approved =>
            '${salesReturn.number} received at the warehouse.',
          ReturnStatus.received
              when salesReturn.condition == ReturnCondition.resellable =>
            '${salesReturn.number} restocked — ${salesReturn.totalUnits} '
                'units back on the shelf.',
          ReturnStatus.received =>
            '${salesReturn.number} closed — damaged units were not '
                'restocked.',
          _ => '${salesReturn.number} updated.',
        };
    showSnack(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final r = salesReturn;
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
                      Icons.assignment_return_rounded,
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
                          '${r.number} · ${r.customerName}',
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
                          'Against ${r.salesOrderNumber} · '
                          '${dateLabel(r.createdAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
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
                        money(r.total),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _chip(r.status.label, _statusColor, pulse: r.isOpen),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip(r.reason.label, AppColors.accent),
                  _chip(
                    r.condition.label,
                    r.condition == ReturnCondition.resellable
                        ? AppColors.success
                        : AppColors.danger,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (final item in r.items)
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
              if (r.note.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.sticky_note_2_outlined,
                      size: 16,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        r.note,
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _AuroraReturnLoop(salesReturn: r, color: _statusColor),
              if (r.isOpen) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _advance(context),
                      icon: Icon(switch (r.status) {
                        ReturnStatus.requested => Icons.thumb_up_alt_rounded,
                        ReturnStatus.approved => Icons.move_to_inbox_rounded,
                        _ => r.condition == ReturnCondition.resellable
                            ? Icons.shelves
                            : Icons.lock_outline_rounded,
                      }),
                      label: Text(switch (r.status) {
                        ReturnStatus.requested => 'Approve return',
                        ReturnStatus.approved => 'Mark received',
                        _ => r.condition == ReturnCondition.resellable
                            ? 'Restock & close'
                            : 'Close return',
                      }),
                    ),
                    if (r.canReject)
                      OutlinedButton.icon(
                        onPressed: () {
                          final error = store.rejectReturn(r.id);
                          showSnack(
                            context,
                            error ??
                                '${r.number} rejected — quantities are '
                                    'returnable again.',
                          );
                        },
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text('Reject'),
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
                              'Goods received — rejection closed',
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

  Widget _chip(String label, Color color, {bool pulse = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pulse) ...[PulsingDot(color: color), const SizedBox(width: 6)],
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

/// The Aurora Return Loop: Requested → Approved → Received →
/// Restocked/Closed along a track that bends back on itself. A dashed
/// gradient arc loops from the final node home to the first, a glowing
/// parcel dot rides the arc backwards while the return is open, and the
/// current stage node pulses.
class _AuroraReturnLoop extends StatefulWidget {
  const _AuroraReturnLoop({required this.salesReturn, required this.color});

  final SalesReturn salesReturn;
  final Color color;

  @override
  State<_AuroraReturnLoop> createState() => _AuroraReturnLoopState();
}

class _AuroraReturnLoopState extends State<_AuroraReturnLoop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.salesReturn;
    if (r.status == ReturnStatus.rejected) {
      return Row(
        children: [
          Icon(Icons.block_rounded, size: 16, color: AppColors.muted),
          SizedBox(width: 7),
          Expanded(
            child: Text(
              'This return was rejected before the goods arrived — no '
              'stock was touched.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
        ],
      );
    }

    final stage = r.status.stageIndex;
    final finalLabel =
        r.condition == ReturnCondition.resellable ? 'Restocked' : 'Closed';
    final stages = <(String, IconData)>[
      ('Requested', Icons.assignment_return_rounded),
      ('Approved', Icons.thumb_up_alt_rounded),
      ('Received', Icons.move_to_inbox_rounded),
      (
        finalLabel,
        r.condition == ReturnCondition.resellable
            ? Icons.shelves
            : Icons.lock_outline_rounded,
      ),
    ];
    const nodeSize = 30.0;
    const trackY = 52.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const inset = 36.0;
        double centerX(int i) => inset + (width - inset * 2) * (i / 3);

        return SizedBox(
          height: 100,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = r.isOpen ? _controller.value : 0.0;
              final pulse = (t * 2) % 1;
              final ringSize = nodeSize + 18 * pulse;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // The loop-back arc, dashed and travelling homewards.
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ReturnLoopPainter(
                        startX: centerX(3),
                        endX: centerX(0),
                        trackY: trackY,
                        progress: r.status.loopProgress,
                        phase: t,
                        color: widget.color,
                        animate: r.isOpen,
                      ),
                    ),
                  ),
                  // Pulsing ring around the current stage.
                  if (r.isOpen)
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
                  for (var i = 0; i < stages.length; i++) ...[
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
                          i < stage ? Icons.check_rounded : stages[i].$2,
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
                        stages[i].$1,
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
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// Paints the straight track bed, the gradient fill up to the current
/// stage, and the dashed loop-back arc with its travelling parcel dot.
class _ReturnLoopPainter extends CustomPainter {
  const _ReturnLoopPainter({
    required this.startX,
    required this.endX,
    required this.trackY,
    required this.progress,
    required this.phase,
    required this.color,
    required this.animate,
  });

  /// Right-hand (final) node centre x — where the loop starts.
  final double startX;

  /// Left-hand (first) node centre x — where the loop lands home.
  final double endX;
  final double trackY;
  final double progress;
  final double phase;
  final Color color;
  final bool animate;

  Offset _arcPoint(double t) {
    // Quadratic bezier from the final node, bowing up and back home.
    final start = Offset(startX, trackY - 14);
    final control = Offset((startX + endX) / 2, trackY - 72);
    final end = Offset(endX, trackY - 14);
    final a = Offset.lerp(start, control, t)!;
    final b = Offset.lerp(control, end, t)!;
    return Offset.lerp(a, b, t)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Track bed.
    final bed = Paint()
      ..color = AppColors.border.withValues(alpha: 0.7)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(endX, trackY), Offset(startX, trackY), bed);

    // Gradient fill to the current stage.
    if (progress > 0) {
      final fill = Paint()
        ..shader = AppColors.heroGradient.createShader(
          Rect.fromLTWH(endX, trackY - 3, startX - endX, 6),
        )
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(endX, trackY),
        Offset(endX + (startX - endX) * progress, trackY),
        fill,
      );
    }

    // Dashed loop-back arc; dashes march homewards while open.
    final arcPaint = Paint()
      ..shader = LinearGradient(colors: [color, AppColors.accent])
          .createShader(Rect.fromLTWH(endX, 0, startX - endX, trackY))
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const segments = 72;
    for (var i = 0; i < segments; i++) {
      final t0 = i / segments;
      final marching = (t0 + (animate ? phase : 0)) % 0.14;
      if (marching > 0.085) continue;
      canvas.drawLine(_arcPoint(t0), _arcPoint((i + 1) / segments), arcPaint);
    }

    // Arrowhead where the loop lands home.
    final tip = _arcPoint(1);
    final before = _arcPoint(0.965);
    final direction = (tip - before);
    final length = direction.distance == 0 ? 1.0 : direction.distance;
    final unit = direction / length;
    final normal = Offset(-unit.dy, unit.dx);
    final arrowPaint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(tip, tip - unit * 9 + normal * 5, arrowPaint);
    canvas.drawLine(tip, tip - unit * 9 - normal * 5, arrowPaint);

    // Glowing parcel dot riding the arc home.
    if (animate) {
      final dotT = Curves.easeInOut.transform(phase);
      final dot = _arcPoint(dotT);
      final opacity = phase < 0.08
          ? phase / 0.08
          : phase > 0.9
              ? (1 - phase) / 0.1
              : 1.0;
      canvas.drawCircle(
        dot,
        10,
        Paint()..color = AppColors.accent.withValues(alpha: 0.28 * opacity),
      );
      canvas.drawCircle(
        dot,
        6.5,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF14B8A6), Color(0xFF059669)],
          ).createShader(Rect.fromCircle(center: dot, radius: 6.5))
          ..color = Colors.white.withValues(alpha: opacity),
      );
      canvas.drawCircle(
        dot,
        2.6,
        Paint()..color = Colors.white.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(_ReturnLoopPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.animate != animate ||
      oldDelegate.startX != startX ||
      oldDelegate.endX != endX;
}
