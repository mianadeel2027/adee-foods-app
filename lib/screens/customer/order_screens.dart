import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'account_screen.dart';

/// Shown right after a successful checkout.
class OrderSuccessScreen extends StatelessWidget {
  final Order order;
  const OrderSuccessScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, color: Brand.green, size: 84),
              const SizedBox(height: 16),
              const Text('Shukriya! Order place ho gaya', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Order number: ${order.orderNumber}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Brand.brown)),
              const SizedBox(height: 4),
              Text('Total: ${rs(order.total)} · ${paymentMethodLabel(order.paymentMethod)}', style: const TextStyle(color: Brand.muted)),
              const SizedBox(height: 8),
              Text('Confirmation ${order.customerEmail} par bhej di gayi hai.', textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 13)),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Order dekhein',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order, email: order.customerEmail)),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  tabIndex.value = 0;
                  Navigator.of(context).popUntil((r) => r.isFirst);
                },
                child: const Text('Shopping jaari rakhein', style: TextStyle(color: Brand.brown, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Orders" tab: my orders when logged in, tracking form for guests.
class OrdersTab extends StatefulWidget {
  const OrdersTab({super.key});

  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab> {
  List<Order>? _orders;
  String? _error;
  bool _loading = false;
  bool _wasLoggedIn = false;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await Api.instance.get('/orders/my', query: {'limit': 50});
      _orders = asMapList(res.map['orders']).map(Order.fromJson).toList();
    } catch (e) {
      _error = errorText(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    if (auth.loggedIn && !_wasLoggedIn) {
      _wasLoggedIn = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    } else if (!auth.loggedIn && _wasLoggedIn) {
      _wasLoggedIn = false;
      _orders = null;
    }
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(auth.loggedIn ? 'My Orders' : 'Track Order', style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (auth.loggedIn) IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: !auth.loggedIn ? const TrackForm() : _body(),
    );
  }

  Widget _body() {
    if (_loading && _orders == null) return const LoadingView();
    if (_error != null && _orders == null) return ErrorView(_error!, onRetry: _load);
    final list = _orders ?? [];
    if (list.isEmpty) {
      return EmptyView(
        icon: Icons.receipt_long_outlined,
        title: 'Abhi koi order nahi',
        subtitle: 'Aap ke orders yahan nazar aayenge.',
        action: SizedBox(width: 200, child: PrimaryButton(label: 'Shopping karein', onPressed: () => tabIndex.value = 1)),
      );
    }
    return RefreshIndicator(
      color: Brand.brown,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        itemCount: list.length,
        itemBuilder: (_, i) {
          final o = list[i];
          return InkWell(
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(order: o, email: o.customerEmail)));
              if (mounted) _load();
            },
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(o.orderNumber, style: const TextStyle(fontWeight: FontWeight.w800))),
                      StatusChip(o.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(dateTimeLabel(o.createdAt), style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text('${o.itemCount} items', style: const TextStyle(color: Brand.muted)),
                      const Spacer(),
                      Text(rs(o.total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Guest tracking form (order number + email).
class TrackForm extends StatefulWidget {
  const TrackForm({super.key});

  @override
  State<TrackForm> createState() => _TrackFormState();
}

class _TrackFormState extends State<TrackForm> {
  final _number = TextEditingController();
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _number.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _track() async {
    final n = _number.text.trim();
    final e = _email.text.trim();
    if (n.isEmpty || e.isEmpty) {
      showMsg(context, 'Order number aur email dono likhein', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final res = await Api.instance.get('/orders/track/${Uri.encodeComponent(n)}', query: {'email': e});
      final o = res.map['order'];
      if (o is! Map<String, dynamic>) throw ApiException('Order nahi mila.');
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(order: Order.fromJson(o), email: e)));
    } on ApiException catch (ex) {
      if (mounted) showMsg(context, ex.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(top: 14, bottom: 24),
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Apna order track karein', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              const Text('Order number aur checkout wali email likhein.', style: TextStyle(color: Brand.muted, fontSize: 13)),
              const SizedBox(height: 14),
              TextField(controller: _number, textCapitalization: TextCapitalization.characters, decoration: fieldDecoration('Order number')),
              const SizedBox(height: 12),
              TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: fieldDecoration('Email')),
              const SizedBox(height: 14),
              PrimaryButton(label: 'Track karein', busy: _busy, onPressed: _busy ? null : _track),
            ],
          ),
        ),
        Panel(
          child: Row(
            children: [
              const Icon(Icons.person_outline, color: Brand.brown),
              const SizedBox(width: 10),
              const Expanded(child: Text('Login karein to saare orders ek jagah mil jayenge.', style: TextStyle(fontSize: 13))),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: const Text('Login', style: TextStyle(color: Brand.brown, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class OrderDetailScreen extends StatefulWidget {
  final Order order;
  final String email;
  const OrderDetailScreen({super.key, required this.order, required this.email});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Order _order = widget.order;
  bool _busy = false;

  Future<void> _reload() async {
    try {
      final res = await Api.instance.get('/orders/track/${Uri.encodeComponent(_order.orderNumber)}', query: {'email': widget.email});
      final o = res.map['order'];
      if (o is Map<String, dynamic> && mounted) setState(() => _order = Order.fromJson(o));
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _cancel() async {
    final ok = await confirmDialog(context, 'Order cancel karein?', 'Ye order cancel ho jayega.', yes: 'Cancel karein', no: 'Nahi');
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await Api.instance.post('/orders/${Uri.encodeComponent(_order.orderNumber)}/cancel', body: {'email': widget.email, 'reason': 'Customer ne app se cancel kiya'});
      await _reload();
      if (mounted) showMsg(context, 'Order cancel ho gaya');
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    const steps = ['PENDING', 'CONFIRMED', 'PACKED', 'OUT_FOR_DELIVERY', 'DELIVERED'];
    final idx = steps.indexOf(o.status);
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(title: Text(o.orderNumber, style: const TextStyle(fontWeight: FontWeight.w800)), backgroundColor: Colors.white, surfaceTintColor: Colors.white),
      body: RefreshIndicator(
        color: Brand.brown,
        onRefresh: _reload,
        child: ListView(
          padding: const EdgeInsets.only(top: 14, bottom: 24),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [const Text('Status', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)), const Spacer(), StatusChip(o.status)]),
                  const SizedBox(height: 12),
                  if (o.status == 'CANCELLED')
                    Text(o.cancelReason.isEmpty ? 'Ye order cancel ho chuka hai.' : 'Cancel: ${o.cancelReason}', style: const TextStyle(color: Brand.red))
                  else
                    Row(
                      children: [
                        for (var i = 0; i < steps.length; i++) ...[
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: i <= idx ? Brand.green : Brand.line),
                            child: Icon(Icons.check, size: 14, color: i <= idx ? Colors.white : Colors.transparent),
                          ),
                          if (i < steps.length - 1) Expanded(child: Container(height: 3, color: i < idx ? Brand.green : Brand.line)),
                        ],
                      ],
                    ),
                  const SizedBox(height: 8),
                  Text(dateTimeLabel(o.createdAt), style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                ],
              ),
            ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Items', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 8),
                  for (final it in o.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          NetImage(it.image, width: 46, height: 46, radius: BorderRadius.circular(8)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(it.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text('${it.unit} × ${it.quantity}', style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                              ],
                            ),
                          ),
                          Text(rs(it.lineTotal), style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  const Divider(height: 20),
                  KeyValue('Subtotal', rs(o.subtotal)),
                  if (o.discount > 0) KeyValue('Discount', '- ${rs(o.discount)}', color: Brand.green),
                  KeyValue('Delivery', o.deliveryFee == 0 ? 'Free' : rs(o.deliveryFee)),
                  KeyValue('Total', rs(o.total), bold: true),
                ],
              ),
            ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Delivery & payment', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 8),
                  KeyValue('Naam', o.customerName),
                  KeyValue('Phone', o.customerPhone),
                  KeyValue('Pata', '${o.addressLine}, ${o.area}, ${o.city}'),
                  KeyValue('Payment', paymentMethodLabel(o.paymentMethod)),
                  KeyValue('Payment status', paymentStatusLabel(o.paymentStatus)),
                ],
              ),
            ),
            if (o.canCancel)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _cancel,
                  icon: const Icon(Icons.close, color: Brand.red),
                  label: const Text('Order cancel karein', style: TextStyle(color: Brand.red)),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), side: const BorderSide(color: Brand.red)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
