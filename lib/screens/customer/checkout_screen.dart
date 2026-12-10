import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'order_screens.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _area = TextEditingController();
  final _notes = TextEditingController();
  String _method = 'COD';
  bool _busy = false;
  bool _save = true;
  late final String _idemKey;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _idemKey = 'app_${Api.randomId(24)}';
    final u = context.read<AuthState>().user;
    if (u != null) {
      _name.text = u.name;
      _email.text = u.email;
      _phone.text = u.phone;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address, _city, _area, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final cart = context.read<CartState>();
    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      final body = <String, dynamic>{
        'customerName': _name.text.trim(),
        'customerEmail': _email.text.trim(),
        'customerPhone': _phone.text.trim(),
        'addressLine': _address.text.trim(),
        'city': _city.text.trim(),
        'area': _area.text.trim(),
        'notes': _notes.text.trim(),
        'paymentMethod': _method,
        'idempotencyKey': _idemKey,
        'saveAddress': _save,
      };
      if (cart.coupon != null) body['couponCode'] = cart.coupon;
      final res = await Api.instance.post('/orders', body: body);
      final o = res.map['order'];
      if (o is! Map<String, dynamic>) throw ApiException('Order ka jawab samajh nahi aaya.');
      final order = Order.fromJson(o);
      cart.clearLocal();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => OrderSuccessScreen(order: order)),
        (r) => r.isFirst,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = e.fieldErrors);
      showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _req(String? v, String label) => (v == null || v.trim().isEmpty) ? '$label zaroori hai' : null;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>().cart;
    final site = context.watch<SiteState>().config;
    final methods = site.payments.where((m) => m.enabled).toList();
    if (methods.isNotEmpty && !methods.any((m) => m.code == _method)) _method = methods.first.code;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(title: const Text('Checkout', style: TextStyle(fontWeight: FontWeight.w800)), backgroundColor: Colors.white, surfaceTintColor: Colors.white),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.only(top: 14, bottom: 24),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Delivery details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 12),
                  TextFormField(controller: _name, textCapitalization: TextCapitalization.words, decoration: fieldDecoration('Poora naam', error: _errors['customerName']), validator: (v) => _req(v, 'Naam')),
                  const SizedBox(height: 12),
                  TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: fieldDecoration('Phone number', error: _errors['customerPhone']), validator: (v) => _req(v, 'Phone')),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: fieldDecoration('Email', error: _errors['customerEmail']),
                    validator: (v) => (v == null || !v.contains('@')) ? 'Sahi email likhein' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(controller: _address, maxLines: 2, decoration: fieldDecoration('Poora pata', error: _errors['addressLine']), validator: (v) => _req(v, 'Pata')),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextFormField(controller: _city, decoration: fieldDecoration('Shehar', error: _errors['city']), validator: (v) => _req(v, 'Shehar'))),
                      const SizedBox(width: 10),
                      Expanded(child: TextFormField(controller: _area, decoration: fieldDecoration('Area', error: _errors['area']), validator: (v) => _req(v, 'Area'))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(controller: _notes, maxLines: 2, decoration: fieldDecoration('Notes (optional)')),
                  if (context.watch<AuthState>().loggedIn)
                    CheckboxListTile(
                      value: _save,
                      onChanged: (v) => setState(() => _save = v ?? true),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: Brand.brown,
                      title: const Text('Ye pata save kar lein', style: TextStyle(fontSize: 13.5)),
                    ),
                ],
              ),
            ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Payment', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 10),
                  for (final m in methods)
                    InkWell(
                      onTap: () => setState(() => _method = m.code),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _method == m.code ? Brand.soft : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _method == m.code ? Brand.brown : Brand.line, width: _method == m.code ? 1.6 : 1),
                        ),
                        child: Row(
                          children: [
                            Icon(_method == m.code ? Icons.radio_button_checked : Icons.radio_button_off, color: _method == m.code ? Brand.brown : Brand.muted),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(m.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  if (m.instructions.isNotEmpty) Text(m.instructions, style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Panel(
              child: Column(
                children: [
                  KeyValue('Subtotal (${cart.itemCount} items)', rs(cart.subtotal)),
                  if (cart.discount > 0) KeyValue('Discount', '- ${rs(cart.discount)}', color: Brand.green),
                  KeyValue('Delivery', cart.deliveryFee == 0 ? 'Free' : rs(cart.deliveryFee)),
                  const Divider(height: 18),
                  KeyValue('Total', rs(cart.total), bold: true),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: PrimaryButton(label: 'Order place karein · ${rs(cart.total)}', busy: _busy, onPressed: _busy ? null : _submit),
        ),
      ),
    );
  }
}
