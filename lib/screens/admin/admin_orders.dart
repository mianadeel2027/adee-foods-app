import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

class AdminOrders extends StatefulWidget {
  const AdminOrders({super.key});

  @override
  State<AdminOrders> createState() => _AdminOrdersState();
}

class _AdminOrdersState extends State<AdminOrders> {
  final List<Order> _orders = [];
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _status = '';
  int _page = 1;
  bool _hasNext = false;
  bool _loading = true;
  bool _more = false;
  String? _error;

  static const _filters = ['', 'PENDING', 'CONFIRMED', 'PACKED', 'OUT_FOR_DELIVERY', 'DELIVERED', 'CANCELLED'];

  @override
  void initState() {
    super.initState();
    _load(reset: true);
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300 && _hasNext && !_more && !_loading) _load();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      _page = 1;
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      setState(() => _more = true);
    }
    try {
      final q = <String, dynamic>{'page': _page, 'limit': 20};
      if (_status.isNotEmpty) q['status'] = _status;
      if (_search.text.trim().isNotEmpty) q['search'] = _search.text.trim();
      final res = await Api.instance.get('/admin/orders', query: q);
      final list = asMapList(res.map['orders']).map(Order.fromJson).toList();
      if (reset) _orders.clear();
      _orders.addAll(list);
      _hasNext = res.hasNext;
      _page++;
    } catch (e) {
      _error = errorText(e);
    }
    if (mounted) {
      setState(() {
        _loading = false;
        _more = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const LoadingView();
    } else if (_error != null && _orders.isEmpty) {
      body = ErrorView(_error!, onRetry: () => _load(reset: true));
    } else if (_orders.isEmpty) {
      body = const EmptyView(icon: Icons.receipt_long_outlined, title: 'Koi order nahi mila');
    } else {
      body = RefreshIndicator(
        color: Brand.brown,
        onRefresh: () => _load(reset: true),
        child: ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.only(top: 6, bottom: 24),
          itemCount: _orders.length + (_more ? 1 : 0),
          itemBuilder: (_, i) {
            if (i >= _orders.length) return const LoadingView();
            final o = _orders[i];
            return InkWell(
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => AdminOrderDetail(orderId: o.id)));
                if (mounted) _load(reset: true);
              },
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [Expanded(child: Text(o.orderNumber, style: const TextStyle(fontWeight: FontWeight.w800))), StatusChip(o.status)]),
                    const SizedBox(height: 4),
                    Text('${o.customerName} · ${o.customerPhone}', style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(dateTimeLabel(o.createdAt), style: const TextStyle(color: Brand.muted, fontSize: 12)),
                        const Spacer(),
                        Text(paymentStatusLabel(o.paymentStatus), style: TextStyle(fontSize: 12, color: o.paymentStatus == 'PAID' ? Brand.green : Brand.muted, fontWeight: FontWeight.w700)),
                        const SizedBox(width: 10),
                        Text(rs(o.total), style: const TextStyle(fontWeight: FontWeight.w800)),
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
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Orders', style: TextStyle(fontWeight: FontWeight.w800)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(104),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _load(reset: true),
                  decoration: fieldDecoration('Order number, naam ya phone', prefix: const Icon(Icons.search)),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final f in _filters)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(f.isEmpty ? 'Sab' : statusLabel(f)),
                          selected: _status == f,
                          selectedColor: Brand.yellow,
                          onSelected: (_) {
                            _status = f;
                            _load(reset: true);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: body,
    );
  }
}

class AdminOrderDetail extends StatefulWidget {
  final String orderId;
  const AdminOrderDetail({super.key, required this.orderId});

  @override
  State<AdminOrderDetail> createState() => _AdminOrderDetailState();
}

class _AdminOrderDetailState extends State<AdminOrderDetail> {
  Order? _order;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await Api.instance.get('/admin/orders/${widget.orderId}');
      final o = res.map['order'];
      if (o is! Map<String, dynamic>) throw ApiException('Order nahi mila.');
      if (mounted) setState(() => _order = Order.fromJson(o));
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    }
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      await _load();
      if (mounted) showMsg(context, done);
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _askText(String title, {String hint = '', bool number = false, String initial = ''}) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, autofocus: true, keyboardType: number ? TextInputType.number : TextInputType.text, maxLines: number ? 1 : 3, decoration: InputDecoration(hintText: hint)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _changeStatus(String status) async {
    final note = await _askText('${statusLabel(status)} karein', hint: 'Note (optional)');
    if (note == null) return;
    await _run(() async {
      final body = <String, dynamic>{'status': status};
      if (note.isNotEmpty) body['note'] = note;
      await Api.instance.patch('/admin/orders/${widget.orderId}/status', body: body);
    }, 'Status ${statusLabel(status)} ho gaya');
  }

  Future<void> _addPayment() async {
    final o = _order!;
    final remaining = (o.total - o.amountPaid).clamp(0, double.infinity);
    final v = await _askText('Payment record karein', hint: 'Amount', number: true, initial: remaining.toStringAsFixed(0));
    if (v == null) return;
    final amount = double.tryParse(v);
    if (amount == null || amount <= 0) {
      if (mounted) showMsg(context, 'Sahi amount likhein', error: true);
      return;
    }
    await _run(() async {
      await Api.instance.post('/admin/orders/${widget.orderId}/payments', body: {'amount': amount, 'reference': 'App', 'note': 'App se record hui'});
    }, 'Payment record ho gayi');
  }

  Future<void> _note() async {
    final v = await _askText('Admin note', hint: 'Note likhein', initial: _order?.adminNote ?? '');
    if (v == null) return;
    await _run(() async {
      await Api.instance.patch('/admin/orders/${widget.orderId}/note', body: {'note': v});
    }, 'Note save ho gaya');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    final canWrite = user?.can('orders:write') ?? false;
    final o = _order;
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(title: Text(o?.orderNumber ?? 'Order', style: const TextStyle(fontWeight: FontWeight.w800)), backgroundColor: Colors.white, surfaceTintColor: Colors.white),
      body: o == null
          ? (_error != null ? ErrorView(_error!, onRetry: _load) : const LoadingView())
          : RefreshIndicator(
              color: Brand.brown,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(top: 14, bottom: 30),
                children: [
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [const Text('Status', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)), const Spacer(), StatusChip(o.status)]),
                        Text(dateTimeLabel(o.createdAt), style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                        if (canWrite && (o.nextStatuses.isNotEmpty || o.canCancel)) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final s in o.nextStatuses)
                                FilledButton(
                                  onPressed: _busy ? null : () => _changeStatus(s),
                                  style: FilledButton.styleFrom(backgroundColor: s == 'CANCELLED' ? Brand.red : Brand.brown),
                                  child: Text(statusLabel(s)),
                                ),
                              if (o.canCancel && !o.nextStatuses.contains('CANCELLED'))
                                OutlinedButton(
                                  onPressed: _busy ? null : () => _changeStatus('CANCELLED'),
                                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Brand.red)),
                                  child: const Text('Cancel order', style: TextStyle(color: Brand.red)),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Customer', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 8),
                        KeyValue('Naam', o.customerName),
                        KeyValue('Phone', o.customerPhone),
                        KeyValue('Email', o.customerEmail),
                        KeyValue('Pata', '${o.addressLine}, ${o.area}, ${o.city}'),
                        if (o.notes.isNotEmpty) KeyValue('Notes', o.notes),
                      ],
                    ),
                  ),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Items', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 6),
                        for (final it in o.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                NetImage(it.image, width: 42, height: 42, radius: BorderRadius.circular(8)),
                                const SizedBox(width: 10),
                                Expanded(child: Text('${it.name}\n${it.unit} × ${it.quantity}', style: const TextStyle(fontSize: 13.5))),
                                Text(rs(it.lineTotal), style: const TextStyle(fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        const Divider(height: 18),
                        KeyValue('Subtotal', rs(o.subtotal)),
                        if (o.discount > 0) KeyValue('Discount', '- ${rs(o.discount)}', color: Brand.green),
                        KeyValue('Delivery', rs(o.deliveryFee)),
                        KeyValue('Total', rs(o.total), bold: true),
                      ],
                    ),
                  ),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Payment', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 8),
                        KeyValue('Method', paymentMethodLabel(o.paymentMethod)),
                        KeyValue('Status', paymentStatusLabel(o.paymentStatus)),
                        KeyValue('Received', rs(o.amountPaid)),
                        if (canWrite && o.paymentStatus != 'PAID' && o.status != 'CANCELLED')
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: OutlinedButton.icon(onPressed: _busy ? null : _addPayment, icon: const Icon(Icons.payments_outlined), label: const Text('Payment record karein')),
                          ),
                      ],
                    ),
                  ),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Text('Admin note', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          const Spacer(),
                          if (canWrite) TextButton(onPressed: _busy ? null : _note, child: const Text('Edit', style: TextStyle(color: Brand.brown))),
                        ]),
                        Text(o.adminNote.isEmpty ? 'Koi note nahi' : o.adminNote, style: const TextStyle(color: Brand.muted)),
                      ],
                    ),
                  ),
                  if (o.history.isNotEmpty)
                    Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('History', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          const SizedBox(height: 6),
                          for (final h in o.history)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text('${statusLabel(h.to)} · ${dateTimeLabel(h.createdAt)}${h.actor.isEmpty ? '' : ' · ${h.actor}'}${h.note.isEmpty ? '' : '\n${h.note}'}', style: const TextStyle(fontSize: 13)),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
