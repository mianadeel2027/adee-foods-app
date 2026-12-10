import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'admin_orders.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  String _range = '7d';
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;

  static const _ranges = {'today': 'Aaj', '7d': '7 din', '30d': '30 din', '90d': '90 din'};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await Api.instance.get('/admin/stats', query: {'range': _range});
      _data = res.map;
    } catch (e) {
      _error = errorText(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  Map<String, dynamic> _m(dynamic v) => v is Map<String, dynamic> ? v : <String, dynamic>{};

  Widget _stat(String label, String value, IconData icon, {Color? color}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Brand.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color ?? Brand.brown, size: 22),
          const SizedBox(height: 6),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19))),
          Text(label, style: const TextStyle(color: Brand.muted, fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading && _data == null) {
      body = const LoadingView();
    } else if (_error != null && _data == null) {
      body = ErrorView(_error!, onRetry: _load);
    } else {
      final t = _m(_data!['totals']);
      final recent = asMapList(_data!['recentOrders']).map(Order.fromJson).toList();
      final low = asMapList(_data!['lowStockProducts']).map(Product.fromJson).toList();
      final top = asMapList(_data!['topProducts']);
      final byStatus = asMapList(_data!['ordersByStatus']);
      body = RefreshIndicator(
        color: Brand.brown,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 24),
          children: [
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final e in _ranges.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: _range == e.key,
                        selectedColor: Brand.yellow,
                        onSelected: (_) {
                          _range = e.key;
                          _load();
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.7,
                children: [
                  _stat('Sales', rs(asDouble(t['sales'])), Icons.payments_outlined),
                  _stat('Orders', '${asInt(t['orders'])}', Icons.shopping_bag_outlined),
                  _stat('Pending orders', '${asInt(t['pendingOrders'])}', Icons.pending_actions, color: const Color(0xFFE08A00)),
                  _stat('Aaj ke orders', '${asInt(t['ordersToday'])}', Icons.today_outlined),
                  _stat('Customers', '${asInt(t['customers'])}', Icons.people_outline),
                  _stat('Low / out of stock', '${asInt(t['lowStock'])} / ${asInt(t['outOfStock'])}', Icons.warning_amber_outlined, color: Brand.red),
                ],
              ),
            ),
            if (byStatus.isNotEmpty)
              Panel(
                margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Orders by status', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [for (final s in byStatus) StatusChip(asString(s['status']), label: '${statusLabel(asString(s['status']))}: ${asInt(s['count'])}')],
                    ),
                  ],
                ),
              ),
            if (recent.isNotEmpty)
              Panel(
                margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Recent orders', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    for (final o in recent.take(6))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text('${o.orderNumber} · ${o.customerName}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${rs(o.total)} · ${dateTimeLabel(o.createdAt)}'),
                        trailing: StatusChip(o.status),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminOrderDetail(orderId: o.id))),
                      ),
                  ],
                ),
              ),
            if (low.isNotEmpty)
              Panel(
                margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Low stock', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    for (final p in low.take(8))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(p.name),
                        trailing: Text('${p.stock} bacha', style: TextStyle(color: p.stock <= 0 ? Brand.red : const Color(0xFFE08A00), fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
            if (top.isNotEmpty)
              Panel(
                margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Top products', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    for (final p in top.take(5))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(asString(p['name'])),
                        subtitle: Text('${asInt(p['quantity'])} sold'),
                        trailing: Text(rs(asDouble(p['revenue'])), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Dashboard', style: TextStyle(fontWeight: FontWeight.w800)),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).maybePop()),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
      ),
      body: body,
    );
  }
}
