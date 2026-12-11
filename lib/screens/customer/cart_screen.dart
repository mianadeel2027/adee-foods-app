import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'checkout_screen.dart';
import 'product_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _coupon = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CartState>().refresh();
    });
  }

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  Future<void> _setQty(CartItem item, int qty) async {
    try {
      await context.read<CartState>().setQuantity(item.id, qty);
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  Future<void> _applyCoupon() async {
    final code = _coupon.text.trim();
    if (code.isEmpty) return;
    try {
      await context.read<CartState>().applyCoupon(code);
      if (mounted) {
        showMsg(context, 'Coupon lag gaya');
        _coupon.clear();
      }
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CartState>();
    final cart = state.cart;
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text('My Cart', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: () async {
                final ok = await confirmDialog(context, 'Cart khali karein?', 'Saari cheezein cart se hata di jayengi.', yes: 'Khali karein', no: 'Nahi');
                if (!ok || !context.mounted) return;
                try {
                  await Api.instance.delete('/cart');
                  if (context.mounted) await context.read<CartState>().refresh();
                } on ApiException catch (e) {
                  if (context.mounted) showMsg(context, e.message, error: true);
                }
              },
              child: const Text('Clear', style: TextStyle(color: Brand.red, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: cart.isEmpty
          ? EmptyView(
              icon: Icons.shopping_cart_outlined,
              title: 'Aap ka cart khali hai',
              subtitle: 'Shop se kuch taaza cheezein add karein.',
              action: SizedBox(width: 200, child: PrimaryButton(label: 'Shopping shuru karein', onPressed: () => tabIndex.value = 1)),
            )
          : RefreshIndicator(
              color: Brand.brown,
              onRefresh: () => context.read<CartState>().refresh(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
                children: [
                  if (cart.amountToFreeDelivery > 0 && cart.freeDeliveryThreshold > 0) _freeDeliveryBar(cart),
                  for (final item in cart.items) _itemTile(item, state.busy),
                  _couponBox(state),
                  _summary(cart),
                ],
              ),
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Brand.line))),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!cart.canCheckout)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          cart.minOrderAmount > cart.subtotal
                              ? 'Kam az kam order ${rs(cart.minOrderAmount)} ka hona chahiye.'
                              : 'Kuch cheezein available nahi hain. Unhein cart se hata dein.',
                          style: const TextStyle(color: Brand.red, fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    PrimaryButton(
                      label: 'Checkout · ${rs(cart.total)}',
                      icon: Icons.lock_outline,
                      onPressed: cart.canCheckout ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen())) : null,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _freeDeliveryBar(CartData cart) {
    final progress = (cart.subtotal / cart.freeDeliveryThreshold).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Brand.soft, borderRadius: BorderRadius.circular(12), border: Border.all(color: Brand.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Free delivery ke liye ${rs(cart.amountToFreeDelivery)} aur add karein', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: progress, minHeight: 7, color: Brand.yellow, backgroundColor: Brand.line),
          ),
        ],
      ),
    );
  }

  Widget _itemTile(CartItem item, bool busy) {
    final bad = item.issue == 'UNAVAILABLE' || item.issue == 'OUT_OF_STOCK';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: bad ? Brand.red : Brand.line)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(slug: item.product.slug, preview: item.product))),
            child: NetImage(item.product.image, width: 74, height: 74, radius: BorderRadius.circular(10)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                Text(item.variantLabel ?? item.product.unit, style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                if (bad)
                  const Text('Available nahi hai', style: TextStyle(color: Brand.red, fontSize: 12, fontWeight: FontWeight.w700))
                else if (item.issue == 'LOW_STOCK')
                  Text('Sirf ${item.maxQuantity} bacha hai', style: const TextStyle(color: Color(0xFFE08A00), fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(rs(item.lineTotal), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)))),
                    _qtyButton(Icons.remove, busy ? null : () => _setQty(item, item.quantity - 1)),
                    SizedBox(width: 34, child: Text('${item.quantity}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
                    _qtyButton(Icons.add, busy || item.quantity >= item.maxQuantity ? null : () => _setQty(item, item.quantity + 1)),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: busy ? null : () => _setQty(item, 0),
            icon: const Icon(Icons.delete_outline, color: Brand.red),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(color: onTap == null ? Brand.line : Brand.yellow, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 18, color: Brand.ink),
      ),
    );
  }

  Widget _couponBox(CartState state) {
    final applied = state.cart.couponCode;
    return Panel(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 12),
      child: applied != null
          ? Row(
              children: [
                const Icon(Icons.local_offer_outlined, color: Brand.green),
                const SizedBox(width: 10),
                Expanded(child: Text('Coupon $applied laga hua hai', style: const TextStyle(fontWeight: FontWeight.w700))),
                TextButton(onPressed: () => context.read<CartState>().removeCoupon(), child: const Text('Hatayein', style: TextStyle(color: Brand.red))),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _coupon,
                    textCapitalization: TextCapitalization.characters,
                    decoration: fieldDecoration('Coupon code', prefix: const Icon(Icons.local_offer_outlined)),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: state.busy ? null : _applyCoupon,
                    style: FilledButton.styleFrom(backgroundColor: Brand.brown, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _summary(CartData cart) {
    return Panel(
      child: Column(
        children: [
          KeyValue('Subtotal (${cart.itemCount} items)', rs(cart.subtotal)),
          if (cart.discount > 0) KeyValue('Discount', '- ${rs(cart.discount)}', color: Brand.green),
          KeyValue('Delivery', cart.deliveryFee == 0 ? 'Free' : rs(cart.deliveryFee)),
          const Divider(height: 18),
          KeyValue('Total', rs(cart.total), bold: true),
        ],
      ),
    );
  }
}
