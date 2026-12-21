import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/inventory_store.dart';
import '../models/models.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key, required this.store});

  final InventoryStore store;

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final suppliers = widget.store.suppliers.where((s) {
      return query.isEmpty ||
          s.name.toLowerCase().contains(query) ||
          s.contactPerson.toLowerCase().contains(query) ||
          s.city.toLowerCase().contains(query);
    }).toList()
      ..sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeader(
          title: 'Suppliers',
          subtitle:
              '${widget.store.suppliers.length} suppliers keeping your shelves stocked',
          action: FilledButton.icon(
            onPressed: () => showSupplierDialog(context, widget.store),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add supplier'),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: 360,
          child: TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Search supplier, contact or city…',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (suppliers.isEmpty)
          const EmptyState(
            icon: Icons.local_shipping_outlined,
            title: 'No suppliers found',
            message: 'Try another search, or add a new supplier.',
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
                  for (final supplier in suppliers)
                    SizedBox(
                      width: width,
                      child: _SupplierCard(
                        store: widget.store,
                        supplier: supplier,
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

class _SupplierCard extends StatelessWidget {
  const _SupplierCard({required this.store, required this.supplier});

  final InventoryStore store;
  final Supplier supplier;

  @override
  Widget build(BuildContext context) {
    final count = store.productCountForSupplier(supplier.id);
    return Card(
      child: Padding(
        padding: EdgeInsets.all(isMobile(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarBadge(
                  name: supplier.name,
                  color: AppColors.accent,
                  size: 50,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        supplier.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        supplier.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded, color: AppColors.muted),
                  onSelected: (value) async {
                    if (value == 'edit') {
                      showSupplierDialog(context, store, supplier: supplier);
                    } else if (value == 'delete') {
                      if (count > 0) {
                        showSnack(
                          context,
                          'Cannot delete: $count products still use this supplier.',
                        );
                        return;
                      }
                      final confirmed = await confirmDelete(
                        context,
                        title: 'Delete supplier?',
                        message: '"${supplier.name}" will be removed.',
                      );
                      if (confirmed && context.mounted) {
                        store.deleteSupplier(supplier.id);
                        showSnack(context, 'Supplier deleted.');
                      }
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit supplier')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            _infoRow(Icons.person_outline_rounded, supplier.contactPerson),
            _infoRow(Icons.mail_outline_rounded, supplier.email),
            _infoRow(Icons.phone_outlined, supplier.phone),
            _infoRow(
              Icons.schedule_rounded,
              '${supplier.leadTimeDays}-day lead time',
            ),
            const SizedBox(height: 14),
            AnimatedGradientBar(
              height: 8,
              value: store.products.isEmpty
                  ? 0
                  : count / store.products.length,
              color: AppColors.accent,
            ),
            Divider(height: 28, color: AppColors.border),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$count',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        'products',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        compactMoney(store.stockValueForSupplier(supplier.id)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        'stock value',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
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
              style: TextStyle(fontSize: 13.5, color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showSupplierDialog(
  BuildContext context,
  InventoryStore store, {
  Supplier? supplier,
}) async {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController(text: supplier?.name ?? '');
  final contact = TextEditingController(text: supplier?.contactPerson ?? '');
  final email = TextEditingController(text: supplier?.email ?? '');
  final phone = TextEditingController(text: supplier?.phone ?? '');
  final city = TextEditingController(text: supplier?.city ?? '');
  final lead = TextEditingController(text: '${supplier?.leadTimeDays ?? 3}');

  String? required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(supplier == null ? 'Add supplier' : 'Edit supplier'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Supplier name *',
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
                          labelText: 'Contact *',
                        ),
                        validator: required,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: city,
                        decoration: const InputDecoration(labelText: 'City *'),
                        validator: required,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email *'),
                  validator: (value) {
                    final base = required(value);
                    if (base != null) return base;
                    if (!value!.contains('@') || !value.contains('.')) {
                      return 'Enter a valid email';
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
                        decoration: const InputDecoration(labelText: 'Phone *'),
                        validator: required,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: lead,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Lead days *',
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value ?? '');
                          if (parsed == null || parsed < 0)
                            return 'Enter 0 or more';
                          return null;
                        },
                      ),
                    ),
                  ],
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
            if (supplier == null) {
              store.addSupplier(
                name: name.text,
                contactPerson: contact.text,
                email: email.text,
                phone: phone.text,
                city: city.text,
                leadTimeDays: int.parse(lead.text),
              );
            } else {
              store.updateSupplier(
                supplier.copyWith(
                  name: name.text.trim(),
                  contactPerson: contact.text.trim(),
                  email: email.text.trim(),
                  phone: phone.text.trim(),
                  city: city.text.trim(),
                  leadTimeDays: int.parse(lead.text),
                ),
              );
            }
            Navigator.pop(context);
            showSnack(
              context,
              supplier == null ? 'Supplier added.' : 'Supplier updated.',
            );
          },
          child: Text(supplier == null ? 'Add supplier' : 'Save changes'),
        ),
      ],
    ),
  );
}
