import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../state/app_state.dart';
import 'admin_dashboard.dart';
import 'admin_more.dart';
import 'admin_orders.dart';
import 'admin_products.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    if (user == null || !user.isStaff) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Panel')),
        body: const Center(child: Text('Is section ke liye staff login zaroori hai.')),
      );
    }
    final tabs = <_Tab>[
      if (user.can('dashboard:view')) _Tab('Dashboard', Icons.dashboard_outlined, Icons.dashboard, const AdminDashboard()),
      if (user.can('orders:read')) _Tab('Orders', Icons.receipt_long_outlined, Icons.receipt_long, const AdminOrders()),
      if (user.can('catalog:read')) _Tab('Products', Icons.inventory_2_outlined, Icons.inventory_2, const AdminProducts()),
      _Tab('More', Icons.menu, Icons.menu_open, const AdminMore()),
    ];
    if (_index >= tabs.length) _index = 0;
    return Scaffold(
      body: IndexedStack(index: _index, children: [for (final t in tabs) t.page]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: Colors.white,
        indicatorColor: Brand.yellow,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in tabs) NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: t.label),
        ],
      ),
    );
  }
}

class _Tab {
  final String label;
  final IconData icon;
  final IconData selected;
  final Widget page;
  _Tab(this.label, this.icon, this.selected, this.page);
}
