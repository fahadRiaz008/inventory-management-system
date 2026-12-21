import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/inventory_store.dart';
import 'data/supabase_service.dart';
import 'screens/alerts_screen.dart';
import 'screens/customers_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/manual_screen.dart';
import 'screens/movements_screen.dart';
import 'screens/products_screen.dart';
import 'screens/purchase_orders_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/returns_screen.dart';
import 'screens/sales_orders_screen.dart';
import 'screens/suppliers_screen.dart';
import 'widgets/animations.dart';

class InventoryApp extends StatefulWidget {
  const InventoryApp({super.key, required this.store});

  final InventoryStore store;

  @override
  State<InventoryApp> createState() => _InventoryAppState();
}

class _InventoryAppState extends State<InventoryApp> {
  bool _dark = false;

  void _toggleDark() => setState(() {
        _dark = !_dark;
        AppColors.dark = _dark;
      });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Inventory Management System',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(dark: _dark),
      home: AppShell(
        store: widget.store,
        dark: _dark,
        onToggleDark: _toggleDark,
      ),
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
  _Destination(
    'Customers',
    Icons.people_outline_rounded,
    Icons.people_alt_rounded,
  ),
  _Destination(
    'Returns',
    Icons.assignment_return_outlined,
    Icons.assignment_return_rounded,
  ),
  _Destination('Reports', Icons.assessment_outlined, Icons.assessment_rounded),
  _Destination('User Manual', Icons.menu_book_outlined, Icons.menu_book_rounded),
];

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.store,
    this.dark = false,
    this.onToggleDark,
  });

  final InventoryStore store;
  final bool dark;
  final VoidCallback? onToggleDark;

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
          SalesOrdersScreen(
            store: widget.store,
            onOpenReturns: () => _select(7),
          ),
          CustomersScreen(store: widget.store, onOpenReturns: () => _select(7)),
          ReturnsScreen(store: widget.store),
          ReportsScreen(store: widget.store),
          ManualScreen(onNavigate: _select),
          AlertsScreen(store: widget.store, onNavigate: _select),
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
                body: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      _MobileHeader(
                        lowStockCount: widget.store.lowStockProducts.length,
                        onAlerts: () => _select(10),
                        onManual: () => _select(9),
                        dark: widget.dark,
                        onToggleDark: widget.onToggleDark,
                      ),
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(child: body),
                            // Scroll fade: cards melt under the header
                            // instead of cutting off hard.
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: 30,
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        AppColors.background,
                                        AppColors.background
                                            .withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                bottomNavigationBar: _FloatingNav(
                  index: _index < _destinations.length ? _index : -1,
                  onSelect: _select,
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
                    dark: widget.dark,
                    onToggleDark: widget.onToggleDark,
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

/// Short labels for the floating mobile navigation pill.
const _shortLabels = [
  'Home',
  'Products',
  'Suppliers',
  'Stock',
  'Purchase',
  'Sales',
  'Clients',
  'Returns',
  'Reports',
  'Manual',
];

/// Destinations shown in the floating mobile pill. Nine entries would
/// crowd a 360px pill, so Returns (index 7) is reached from the
/// Customers and Sales Orders headers on mobile; the web sidebar
/// lists all nine. Customers joins the pill as 'Clients'.
const _mobileIndices = [0, 1, 2, 3, 4, 5, 6, 8];

class _MobileHeader extends StatelessWidget {
  const _MobileHeader({
    required this.lowStockCount,
    required this.onAlerts,
    required this.onManual,
    this.dark = false,
    this.onToggleDark,
  });

  final int lowStockCount;
  final VoidCallback onAlerts;
  final VoidCallback onManual;
  final bool dark;
  final VoidCallback? onToggleDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 2),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F5C4A).withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Image.network(
              'icons/Icon-512.png',
              width: 38,
              height: 38,
              fit: BoxFit.cover,
              errorBuilder: (c, e, st) => const Icon(Icons.inventory_2_rounded, color: Color(0xFF0F5C4A)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Inventory Manager',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Stock, orders & reports',
                  style: TextStyle(fontSize: 11.5, color: Color(0xFFA7E8D4)),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.white.withValues(alpha: 0.16),
            shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.35))),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onManual,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  Icons.menu_book_outlined,
                  size: 19,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.white.withValues(alpha: 0.16),
            shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.35))),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onToggleDark,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  size: 19,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.16),
                shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.35))),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onAlerts,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.notifications_outlined,
                      size: 19,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              if (lowStockCount > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.background, width: 2),
                    ),
                    child: Text(
                      '$lowStockCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dribbble-style floating dark pill navigation: the selected item
/// expands into a gradient pill with its label, the rest stay as
/// clean icons.
class _FloatingNav extends StatelessWidget {
  const _FloatingNav({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppColors.sidebar,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.28),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final i in _mobileIndices)
                  Semantics(
                    label: 'nav-${_shortLabels[i]}',
                    button: true,
                    selected: i == index,
                    child: GestureDetector(
                      onTap: () => onSelect(i),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.symmetric(
                          horizontal: i == index ? 12 : 8,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: i == index ? AppColors.heroGradient : null,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              i == index
                                  ? _destinations[i].selectedIcon
                                  : _destinations[i].icon,
                              size: 21,
                              color: i == index
                                  ? Colors.white
                                  : const Color(0xFF9DB8AE),
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutCubic,
                              child: i == index
                                  ? Padding(
                                      padding: const EdgeInsets.only(left: 7),
                                      child: Text(
                                        _shortLabels[i],
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.dark ? const Color(0xFF2A2113) : const Color(0xFFFFFBEB),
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
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.dark
                    ? const Color(0xFFFCD34D)
                    : const Color(0xFF92400E),
              ),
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
    this.dark = false,
    this.onToggleDark,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final int lowStockCount;
  final bool dark;
  final VoidCallback? onToggleDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 272,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0A1F1A), Color(0xFF0C2B23), Color(0xFF083344)],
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
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.network(
                          'icons/Icon-512.png',
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                          errorBuilder: (c, e, st) => const Icon(Icons.inventory_2_rounded, color: Color(0xFF0F5C4A)),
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
                              color: Color(0xFF6EE7B7),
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
                    color: Color(0xFF7FA396),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Nine modules no longer fit every window height, so the
              // menu scrolls while the header and footer stay pinned.
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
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
                              gradient:
                                  i == index ? AppColors.heroGradient : null,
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
                                            : const Color(0xFFC4D8D0),
                                        size: 21,
                                      ),
                                      const SizedBox(width: 13),
                                      Expanded(
                                        child: Text(
                                          _destinations[i].label,
                                          style: TextStyle(
                                            color: i == index
                                                ? Colors.white
                                                : const Color(0xFFC4D8D0),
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
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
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
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
                child: Material(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onToggleDark,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            dark
                                ? Icons.light_mode_outlined
                                : Icons.dark_mode_outlined,
                            color: const Color(0xFF5EEAD4),
                            size: 20,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              dark ? 'Light mode' : 'Dark mode',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width: 42,
                            height: 24,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: dark
                                  ? AppColors.primary
                                  : Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: AnimatedAlign(
                              duration: const Duration(milliseconds: 250),
                              alignment: dark
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
