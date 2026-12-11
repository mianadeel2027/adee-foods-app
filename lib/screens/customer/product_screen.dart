import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';

class ProductScreen extends StatefulWidget {
  final String slug;
  final Product? preview;
  const ProductScreen({super.key, required this.slug, this.preview});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  Product? _product;
  List<Product> _related = <Product>[];
  String? _error;
  bool _loading = true;
  int _qty = 1;
  String? _variantId;
  int _image = 0;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _product = widget.preview;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await Api.instance.get('/products/${Uri.encodeComponent(widget.slug)}');
      final p = res.map['product'];
      if (!mounted) return;
      if (p is Map<String, dynamic>) {
        final product = Product.fromJson(p);
        setState(() {
          _product = product;
          _related = asMapList(res.map['related']).map(Product.fromJson).toList();
          _variantId ??= _defaultVariant(product)?.id;
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorText(e);
        _loading = false;
      });
    }
  }

  Variant? _defaultVariant(Product p) {
    final active = p.variants.where((v) => v.isActive).toList();
    if (active.isEmpty) return null;
    for (final v in active) {
      if (v.id == p.defaultVariantId) return v;
    }
    for (final v in active) {
      if (v.isDefault) return v;
    }
    return active.first;
  }

  Variant? get _selected {
    final p = _product;
    if (p == null || !p.hasVariants) return null;
    for (final v in p.variants) {
      if (v.id == _variantId) return v;
    }
    return _defaultVariant(p);
  }

  Future<void> _add({bool buyNow = false}) async {
    final p = _product;
    if (p == null) return;
    final cart = context.read<CartState>();
    setState(() => _adding = true);
    try {
      await cart.add(p.id, variantId: _selected?.id, quantity: _qty);
      if (!mounted) return;
      if (buyNow) {
        Navigator.popUntil(context, (route) => route.isFirst);
        tabIndex.value = 2;
      } else {
        showMsg(context, '${p.name} cart mein add ho gaya');
      }
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _product;
    final fav = context.watch<FavouritesState>();
    final cartCount = context.watch<CartState>().count;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: Text(p?.name ?? 'Product', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        actions: [
          if (p != null)
            IconButton(
              onPressed: () => fav.toggle(p.slug),
              icon: Icon(fav.has(p.slug) ? Icons.favorite : Icons.favorite_border, color: fav.has(p.slug) ? Brand.red : Brand.ink),
            ),
          IconButton(
            onPressed: () {
              Navigator.popUntil(context, (route) => route.isFirst);
              tabIndex.value = 2;
            },
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              backgroundColor: Brand.red,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
        ],
      ),
      body: _body(p),
      bottomNavigationBar: p == null ? null : _bottomBar(p),
    );
  }

  Widget _body(Product? p) {
    if (p == null) {
      if (_loading) return const LoadingView();
      return ErrorView(_error ?? 'Product nahi mila', onRetry: _load);
    }
    final images = <String>[
      if (p.image.isNotEmpty) p.image,
      ...p.gallery.where((g) => g != p.image),
    ];
    final v = _selected;
    final price = v?.price ?? p.price;
    final compare = v?.comparePrice ?? p.comparePrice;
    final stock = v?.stock ?? p.stock;
    final inStock = v?.inStock ?? p.inStock;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        AspectRatio(
          aspectRatio: 1.2,
          child: Stack(
            children: [
              PageView.builder(
                itemCount: images.isEmpty ? 1 : images.length,
                onPageChanged: (i) => setState(() => _image = i),
                itemBuilder: (_, i) => Container(
                  color: Brand.soft,
                  child: NetImage(images.isEmpty ? '' : images[i], fit: BoxFit.contain),
                ),
              ),
              if (images.length > 1)
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      images.length,
                      (i) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _image ? 16 : 6,
                        height: 6,
                        decoration: BoxDecoration(color: i == _image ? Brand.brown : Brand.line, borderRadius: BorderRadius.circular(3)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.categoryName.isNotEmpty) Text(p.categoryName.toUpperCase(), style: const TextStyle(color: Brand.brown, fontWeight: FontWeight.w700, fontSize: 12)),
              const SizedBox(height: 4),
              Text(p.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.2)),
              const SizedBox(height: 4),
              Text(v?.label ?? p.unit, style: const TextStyle(color: Brand.muted, fontSize: 14)),
              const SizedBox(height: 10),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 6,
                children: [
                  PriceBlock(price: price, comparePrice: compare, size: 22),
                  if (compare != null && compare > price)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Brand.red, borderRadius: BorderRadius.circular(6)),
                      child: Text('${((compare - price) / compare * 100).round()}% OFF', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(inStock ? Icons.check_circle : Icons.cancel, size: 16, color: inStock ? Brand.green : Brand.red),
                  const SizedBox(width: 6),
                  Text(
                    inStock ? (stock <= p.lowStockThreshold && stock > 0 ? 'Sirf $stock bacha hai' : 'In stock') : 'Out of stock',
                    style: TextStyle(color: inStock ? Brand.green : Brand.red, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  if (p.reviewCount > 0) ...[
                    const Spacer(),
                    const Icon(Icons.star_rounded, color: Color(0xFFF5A000), size: 18),
                    Text(' ${p.rating.toStringAsFixed(1)} (${p.reviewCount})', style: const TextStyle(fontSize: 13)),
                  ],
                ],
              ),
              if (p.hasVariants) ...[
                const SizedBox(height: 16),
                const Text('Pack size', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final variant in p.variants.where((e) => e.isActive))
                      ChoiceChip(
                        label: Text('${variant.label}  ·  ${rs(variant.price)}'),
                        selected: v?.id == variant.id,
                        onSelected: variant.inStock ? (_) => setState(() => _variantId = variant.id) : null,
                        selectedColor: Brand.yellow,
                        backgroundColor: Colors.white,
                        showCheckmark: false,
                        side: BorderSide(color: v?.id == variant.id ? Brand.yellow : Brand.line),
                        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Quantity', style: TextStyle(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  _stepper(),
                ],
              ),
              if (p.description.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text('Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 6),
                Text(p.description, style: const TextStyle(height: 1.45, color: Brand.ink)),
              ],
            ],
          ),
        ),
        if (_related.isNotEmpty) ...[
          const SectionTitle('Aap ko yeh bhi pasand aa sakta hai'),
          ProductGrid(products: _related.take(4).toList()),
        ],
      ],
    );
  }

  Widget _stepper() {
    Widget btn(IconData icon, VoidCallback? onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(border: Border.all(color: Brand.line), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 20),
          ),
        );
    return Row(
      children: [
        btn(Icons.remove, _qty > 1 ? () => setState(() => _qty--) : null),
        SizedBox(width: 44, child: Text('$_qty', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        btn(Icons.add, _qty < 99 ? () => setState(() => _qty++) : null),
      ],
    );
  }

  Widget _bottomBar(Product p) {
    final v = _selected;
    final inStock = v?.inStock ?? p.inStock;
    final price = (v?.price ?? p.price) * _qty;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Brand.line))),
        child: Row(
          children: [
            Expanded(
              child: PrimaryButton(
                label: inStock ? 'Add · ${rs(price)}' : 'Out of stock',
                icon: Icons.shopping_cart_outlined,
                busy: _adding,
                onPressed: inStock ? () => _add() : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: inStock && !_adding ? () => _add(buyNow: true) : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Brand.brown,
                  side: const BorderSide(color: Brand.brown),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Buy now', maxLines: 1, style: TextStyle(fontWeight: FontWeight.w800))),
              ),
            ),
            ),
          ],
        ),
      ),
    );
  }
}
