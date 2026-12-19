import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/inventory_store.dart';
import 'data/supabase_service.dart';
import 'screens/dashboard_screen.dart';
import 'screens/movements_screen.dart';
import 'screens/products_screen.dart';
import 'screens/purchase_orders_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/sales_orders_screen.dart';
import 'screens/suppliers_screen.dart';
import 'widgets/animations.dart';

class InventoryApp extends StatelessWidget {
  const InventoryApp({super.key, required this.store});

  final InventoryStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Inventory Management System',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: AppShell(store: store),
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _destinations = [
  _Destination('Dashboard', Icons.dashboard_outlined, Icons.dashboard_rounded),
  _Destination(
    'Products',
    Icons.inventory_2_outlined,
    Icons.inventory_2_rounded,
  ),
  _Destination(
    'Suppliers',
    Icons.local_shipping_outlined,
    Icons.local_shipping_rounded,
  ),
  _Destination(
    'Stock Movements',
    Icons.swap_vert_rounded,
    Icons.swap_vert_circle_rounded,
  ),
  _Destination(
    'Purchase Orders',
    Icons.receipt_long_outlined,
    Icons.receipt_long_rounded,
  ),
  _Destination(
    'Sales Orders',
    Icons.point_of_sale_outlined,
    Icons.point_of_sale_rounded,
  ),
  _Destination('Reports', Icons.assessment_outlined, Icons.assessment_rounded),
];

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.store});

  final InventoryStore store;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final pages = [
          DashboardScreen(store: widget.store, onNavigate: _select),
          ProductsScreen(store: widget.store),
          SuppliersScreen(store: widget.store),
          MovementsScreen(store: widget.store),
          PurchaseOrdersScreen(store: widget.store),
          SalesOrdersScreen(store: widget.store),
          ReportsScreen(store: widget.store),
        ];
        return LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1024;
            final body = Column(
              children: [
                if (!SupabaseConfig.isConfigured) const _DemoBanner(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.035, 0.02),
                            end: Offset.zero,
                          ).animate(animation),
                          child: ScaleTransition(
                            scale: Tween<double>(
                              begin: 0.992,
                              end: 1,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey(_index),
                      child: pages[_index],
                    ),
                  ),
                ),
              ],
            );
            if (!wide) {
              return Scaffold(
                appBar: AppBar(
                  backgroundColor: AppColors.sidebar,
                  foregroundColor: Colors.white,
                  title: const Text(
                    'Inventory Manager',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                body: body,
                bottomNavigationBar: NavigationBar(
                  height: 66,
                  labelBehavior:
                      NavigationDestinationLabelBehavior.onlyShowSelected,
                  selectedIndex: _index,
                  onDestinationSelected: _select,
                  destinations: [
                    for (final d in _destinations)
                      NavigationDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: d.label == 'Stock Movements'
                            ? 'Movements'
                            : d.label == 'Purchase Orders'
                                ? 'Orders'
                                : d.label == 'Sales Orders'
                                    ? 'Sales'
                                    : d.label,
                      ),
                  ],
                ),
              );
            }
            return Scaffold(
              body: Row(
                children: [
                  _Sidebar(
                    index: _index,
                    onSelect: _select,
                    lowStockCount: widget.store.lowStockProducts.length,
                  ),
                  Expanded(child: body),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFFFFBEB),
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
        vertical: 8,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              MediaQuery.sizeOf(context).width < 600
                  ? 'Demo mode — sample data'
                  : 'Demo mode — realistic sample data. Add Supabase keys with '
                      '--dart-define=SUPABASE_URL / SUPABASE_ANON_KEY to connect the live database.',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF92400E)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.index,
    required this.onSelect,
    required this.lowStockCount,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final int lowStockCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 272,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF17152E), Color(0xFF241B4D), Color(0xFF123B3C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: AuroraOrbs()),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
                child: Row(
                  children: [
                    GentleFloat(
                      distance: 4,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: AppColors.heroGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.45),
                              blurRadius: 16,
                              offset: const Offset(0, 7),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.warehouse_rounded,
                          color: Colors.white,
                          size: 25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Inventory',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            'Management System',
                            style: TextStyle(
                              color: Color(0xFFA5B4FC),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'MAIN MENU',
                  style: TextStyle(
                    color: Color(0xFF8B8BB8),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < _destinations.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 3,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    transform: Matrix4.translationValues(
                      i == index ? 5 : 0,
                      0,
                      0,
                    ),
                    decoration: BoxDecoration(
                      gradient: i == index ? AppColors.heroGradient : null,
                      color: i == index ? null : Colors.transparent,
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: i == index
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(
                                  alpha: 0.45,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 7),
                              ),
                            ]
                          : const [],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(13),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: () => onSelect(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                i == index
                                    ? _destinations[i].selectedIcon
                                    : _destinations[i].icon,
                                color: i == index
                                    ? Colors.white
                                    : const Color(0xFFC7C9E8),
                                size: 21,
                              ),
                              const SizedBox(width: 13),
                              Expanded(
                                child: Text(
                                  _destinations[i].label,
                                  style: TextStyle(
                                    color: i == index
                                        ? Colors.white
                                        : const Color(0xFFC7C9E8),
                                    fontWeight: i == index
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                              if (i == 1 && lowStockCount > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.warning,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$lowStockCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              Container(
                margin: const EdgeInsets.all(18),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.cloud_outlined,
                          color: Color(0xFF5EEAD4),
                          size: 19,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Supabase ready',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Schema, RLS policies and seed SQL are in the supabase/ folder of the repo.',
                      style: TextStyle(
                        color: Color(0xFFB9BBD9),
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, 20),
                child: Text(
                  'Built with Flutter Web',
                  style: TextStyle(color: Color(0xFF8B8BB8), fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
