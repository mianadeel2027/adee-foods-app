import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/config.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../screens/customer/product_screen.dart';
import '../state/app_state.dart';
import 'common.dart';

class PriceBlock extends StatelessWidget {
  final double price;
  final double? comparePrice;
  final double size;
  const PriceBlock({super.key, required this.price, this.comparePrice, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 6,
      children: [
        Text(rs(price), style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: Brand.ink)),
        if (comparePrice != null && comparePrice! > price)
          Text(
            rs(comparePrice),
            style: TextStyle(fontSize: size - 4, color: Brand.muted, decoration: TextDecoration.lineThrough),
          ),
      ],
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard({super.key, required this.product});

  Future<void> _add(BuildContext context) async {
    final cart = context.read<CartState>();
    if (product.hasVariants) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(slug: product.slug, preview: product)));
      return;
    }
    try {
      await cart.add(product.id);
      if (context.mounted) showMsg(context, '${product.name} cart mein add ho gaya');
    } on ApiException catch (e) {
      if (context.mounted) showMsg(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fav = context.watch<FavouritesState>();
    final isFav = fav.has(product.slug);
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(slug: product.slug, preview: product))),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Brand.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.08,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NetImage(product.image),
                  if (product.discountPercent > 0 || product.onSale)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(color: Brand.red, borderRadius: BorderRadius.circular(6)),
                        child: Text(
                          product.discountPercent > 0 ? '-${product.discountPercent}%' : 'SALE',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: GestureDetector(
                      onTap: () => fav.toggle(product.slug),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: Icon(isFav ? Icons.favorite : Icons.favorite_border, size: 19, color: isFav ? Brand.red : Brand.muted),
                      ),
                    ),
                  ),
                  if (!product.inStock)
                    Positioned.fill(
                      child: Container(
                        color: Colors.white.withAlpha(170),
                        alignment: Alignment.center,
                        child: const Text('Out of stock', style: TextStyle(fontWeight: FontWeight.w800, color: Brand.red)),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.2)),
                    const SizedBox(height: 2),
                    Text(product.unit, style: const TextStyle(color: Brand.muted, fontSize: 12)),
                    const Spacer(),
                    PriceBlock(price: product.price, comparePrice: product.comparePrice, size: 15),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      height: 34,
                      child: FilledButton(
                        onPressed: product.inStock ? () => _add(context) : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: Brand.brown,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                          textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(product.hasVariants ? 'Select size' : 'Add to Cart', maxLines: 1)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A non-scrolling product grid for use inside other scroll views.
class ProductGrid extends StatelessWidget {
  final List<Product> products;
  final EdgeInsets padding;
  final bool shrink;
  final ScrollController? controller;

  const ProductGrid({
    super.key,
    required this.products,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 16),
    this.shrink = true,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite ? constraints.maxWidth : MediaQuery.of(context).size.width;
        final columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
        final cardWidth = (width - padding.horizontal - 12 * (columns - 1)) / columns;
        return GridView.builder(
          controller: controller,
          shrinkWrap: shrink,
          physics: shrink ? const NeverScrollableScrollPhysics() : null,
          padding: padding,
          itemCount: products.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: cardWidth / 1.08 + 146,
          ),
          itemBuilder: (context, i) => ProductCard(product: products[i]),
        );
      },
    );
  }
}
