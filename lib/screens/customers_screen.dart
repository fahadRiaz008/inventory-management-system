import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../models/models.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// Customers — the buying side of the sales cycle. Every sales order can
/// be linked to a customer here, and each card rolls up their orders,
/// spend, outstanding value and returns. The Returns module (Aurora
/// Return Loop) is one tap away from the header.
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key, required this.store, this.onOpenReturns});

  final InventoryStore store;

  /// Opens the Returns module. On mobile the floating pill has no room
  /// for a ninth entry, so Returns lives behind this button (and the
  /// matching one on Sales Orders); the web sidebar lists it directly.
  final VoidCallback? onOpenReturns;

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String _query = '';
  CustomerSegment? _segment;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final query = _query.trim().toLowerCase();
    final customers = store.customers.where((c) {
      final matchesQuery = query.isEmpty ||
          c.name.toLowerCase().contains(query) ||
          c.contactPerson.toLowerCase().contains(query) ||
          c.city.toLowerCase().contains(query) ||
          c.email.toLowerCase().contains(query);
      final matchesSegment = _segment == null || c.segment == _segment;
      return matchesQuery && matchesSegment;
    }).toList()
      ..sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeader(
          title: 'Customers',
          subtitle:
              '${store.customers.length} customers buying from your shelves',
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
                onPressed: () => showCustomerDialog(context, store),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add customer'),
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
                label: 'Total customers',
                value: '${store.customers.length}',
                numericValue: store.customers.length.toDouble(),
                valueFormat: (v) => '${v.round()}',
                icon: Icons.people_alt_rounded,
                color: AppColors.primary,
                caption: 'across all segments',
              ),
              StatCard(
                label: 'Outstanding orders',
                value: compactMoney(store.totalOutstanding),
                numericValue: store.totalOutstanding,
                valueFormat: compactMoney,
                icon: Icons.hourglass_top_rounded,
                color: AppColors.accent,
                caption: 'still to deliver',
              ),
              StatCard(
                label: 'Returns value',
                value: compactMoney(store.returnsValue),
                numericValue: store.returnsValue,
                valueFormat: compactMoney,
                icon: Icons.assignment_return_rounded,
                color: AppColors.warning,
                caption: '${store.openReturns.length} open returns',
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
        SizedBox(
          width: 360,
          child: TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Search customer, contact or city…',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
        ),
        const SizedBox(height: 14),
        ChipScroller(
          children: [
            ChoiceChip(
              label: const Text('All segments'),
              selected: _segment == null,
              onSelected: (_) => setState(() => _segment = null),
            ),
            for (final segment in CustomerSegment.values)
              ChoiceChip(
                label: Text(segment.label),
                selected: _segment == segment,
                onSelected: (_) => setState(() => _segment = segment),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (customers.isEmpty)
          const EmptyState(
            icon: Icons.people_outline_rounded,
            title: 'No customers found',
            message: 'Try another search, or add a new customer.',
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 1150
                  ? 3
                  : constraints.maxWidth >= 720
                      ? 2
                      : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 16) / columns;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (var i = 0; i < customers.length; i++)
                    FadeSlideIn(
                      delay: Duration(milliseconds: 60 * i),
                      child: SizedBox(
                        width: width,
                        child: _CustomerCard(
                          store: store,
                          customer: customers[i],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

Color segmentColor(CustomerSegment segment) => switch (segment) {
      CustomerSegment.retail => AppColors.primary,
      CustomerSegment.wholesale => AppColors.accent,
      CustomerSegment.corporate => const Color(0xFF0F766E),
      CustomerSegment.online => const Color(0xFF0284C7),
    };

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({required this.segment});

  final CustomerSegment segment;

  @override
  Widget build(BuildContext context) {
    final color = segmentColor(segment);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        segment.label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.store, required this.customer});

  final InventoryStore store;
  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final orders = store.orderCountForCustomer(customer);
    final returns = store.returnsForCustomer(customer).length;
    return HoverLift(
      glowColor: segmentColor(customer.segment),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _showDetail(context),
          child: Padding(
            padding: EdgeInsets.all(isMobile(context) ? 16 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AvatarBadge(
                      name: customer.name,
                      color: segmentColor(customer.segment),
                      size: 50,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customer.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 7,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _SegmentChip(segment: customer.segment),
                              Text(
                                customer.city,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert_rounded,
                        color: AppColors.muted,
                      ),
                      onSelected: (value) async {
                        if (value == 'edit') {
                          showCustomerDialog(
                            context,
                            store,
                            customer: customer,
                          );
                        } else if (value == 'delete') {
                          if (orders > 0 || returns > 0) {
                            showSnack(
                              context,
                              'Cannot delete: ${customer.name} has $orders '
                              'orders and $returns returns on record.',
                            );
                            return;
                          }
                          final confirmed = await confirmDelete(
                            context,
                            title: 'Delete customer?',
                            message: '"${customer.name}" will be removed.',
                          );
                          if (confirmed && context.mounted) {
                            store.deleteCustomer(customer.id);
                            showSnack(context, 'Customer deleted.');
                          }
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit customer'),
                        ),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _infoRow(Icons.person_outline_rounded, customer.contactPerson),
                _infoRow(Icons.mail_outline_rounded, customer.email),
                _infoRow(Icons.phone_outlined, customer.phone),
                const Divider(height: 26, color: AppColors.border),
                Row(
                  children: [
                    _miniStat('$orders', 'orders'),
                    _miniStat(
                      compactMoney(store.totalSpentForCustomer(customer)),
                      'total spent',
                    ),
                    _miniStat(
                      compactMoney(store.outstandingForCustomer(customer)),
                      'outstanding',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniStat(String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.muted),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDetail(BuildContext context) async {
    final orders = store.salesOrdersForCustomer(customer);
    final returns = store.returnsForCustomer(customer);
    final outstanding = store.outstandingForCustomer(customer);
    final creditUse = customer.creditLimit > 0
        ? (outstanding / customer.creditLimit).clamp(0.0, 1.0)
        : 0.0;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            AvatarBadge(
              name: customer.name,
              color: segmentColor(customer.segment),
              size: 46,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${customer.segment.label} · ${customer.city}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _infoRow(Icons.person_outline_rounded, customer.contactPerson),
                _infoRow(Icons.mail_outline_rounded, customer.email),
                _infoRow(Icons.phone_outlined, customer.phone),
                _infoRow(Icons.location_city_rounded, customer.city),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = (constraints.maxWidth - 12) / 2;
                    final stats = [
                      (
                        'Total orders',
                        '${store.orderCountForCustomer(customer)}',
                      ),
                      (
                        'Total spent',
                        money(store.totalSpentForCustomer(customer)),
                      ),
                      ('Outstanding', money(outstanding)),
                      (
                        'Returns',
                        '${returns.length} · '
                            '${money(store.returnsValueForCustomer(customer))}',
                      ),
                    ];
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final stat in stats)
                          SizedBox(
                            width: width,
                            child: Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(
                                  alpha: 0.06,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stat.$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    stat.$1,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                if (customer.creditLimit > 0) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Credit limit used',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '${money(outstanding)} of '
                        '${money(customer.creditLimit)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedGradientBar(
                    value: creditUse,
                    color:
                        creditUse > 0.85 ? AppColors.danger : AppColors.primary,
                  ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'Recent orders',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 8),
                if (orders.isEmpty)
                  const Text(
                    'No orders yet — pick this customer on a new sales order.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  )
                else
                  for (final order in orders.take(4))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.point_of_sale_rounded,
                            size: 17,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              '${order.number} · ${order.status.label} · '
                              '${dateLabel(order.createdAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ),
                          Text(
                            money(order.total),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                if (returns.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Returns',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  for (final salesReturn in returns.take(3))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.assignment_return_outlined,
                            size: 17,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              '${salesReturn.number} · '
                              '${salesReturn.status.label} · '
                              '${salesReturn.reason.label}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ),
                          Text(
                            money(salesReturn.total),
                            style: const TextStyle(fontWeight: FontWeight.w700),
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
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              showCustomerDialog(context, store, customer: customer);
            },
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Edit customer'),
          ),
        ],
      ),
    );
  }
}

Future<void> showCustomerDialog(
  BuildContext context,
  InventoryStore store, {
  Customer? customer,
}) async {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController(text: customer?.name ?? '');
  final contact = TextEditingController(text: customer?.contactPerson ?? '');
  final email = TextEditingController(text: customer?.email ?? '');
  final phone = TextEditingController(text: customer?.phone ?? '');
  final city = TextEditingController(text: customer?.city ?? '');
  final credit = TextEditingController(
    text: customer == null || customer.creditLimit == 0
        ? ''
        : '${customer.creditLimit.round()}',
  );
  var segment = customer?.segment ?? CustomerSegment.retail;

  String? required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  await showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setLocal) => AlertDialog(
        title: Text(customer == null ? 'Add customer' : 'Edit customer'),
        content: SizedBox(
          width: 520,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const ValueKey('customer-name'),
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Customer name *',
                      hintText: 'e.g. City Mart Retail',
                    ),
                    validator: required,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: contact,
                          decoration: const InputDecoration(
                            labelText: 'Contact person *',
                          ),
                          validator: required,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: city,
                          decoration: const InputDecoration(
                            labelText: 'City *',
                          ),
                          validator: required,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const ValueKey('customer-email'),
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email *'),
                    validator: (value) {
                      final base = required(value);
                      if (base != null) return base;
                      if (!value!.contains('@') || !value.contains('.')) {
                        return 'Enter a valid email';
                      }
                      if (store.customerEmailExists(
                        value,
                        exceptCustomerId: customer?.id,
                      )) {
                        return 'Another customer already uses this email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: phone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone *',
                          ),
                          validator: required,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: credit,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Credit limit (Rs)',
                            hintText: '0 = no limit set',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return null;
                            }
                            final parsed = double.tryParse(value.trim());
                            return parsed == null || parsed < 0
                                ? 'Enter 0 or more'
                                : null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<CustomerSegment>(
                    initialValue: segment,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Segment'),
                    items: [
                      for (final value in CustomerSegment.values)
                        DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setLocal(() => segment = value);
                    },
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
              final creditLimit = double.tryParse(credit.text.trim()) ?? 0;
              if (customer == null) {
                store.addCustomer(
                  name: name.text,
                  contactPerson: contact.text,
                  email: email.text,
                  phone: phone.text,
                  city: city.text,
                  segment: segment,
                  creditLimit: creditLimit,
                );
              } else {
                store.updateCustomer(
                  customer.copyWith(
                    name: name.text.trim(),
                    contactPerson: contact.text.trim(),
                    email: email.text.trim(),
                    phone: phone.text.trim(),
                    city: city.text.trim(),
                    segment: segment,
                    creditLimit: creditLimit,
                  ),
                );
              }
              Navigator.pop(context);
              showSnack(
                context,
                customer == null ? 'Customer added.' : 'Customer updated.',
              );
            },
            child: Text(customer == null ? 'Add customer' : 'Save changes'),
          ),
        ],
      ),
    ),
  );
}
