import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';
import 'shop_screen.dart';

class _HeroSlide {
  final String image;
  final String top;
  final String highlight;
  final String subtitle;
  final String cta;
  final String href;
  _HeroSlide(this.image, this.top, this.highlight, this.subtitle, this.cta, this.href);
}

class _HomeData {
  final List<_HeroSlide> slides;
  final List<Category> categories;
  final List<Product> featured;
  final List<Product> offers;
  _HomeData(this.slides, this.categories, this.featured, this.offers);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<_HomeData> _future;
  final PageController _pager = PageController();
  Timer? _timer;
  int _page = 0;
  int _slideCount = 0;

  @override
  void initState() {
    super.initState();
    _future = _load();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (_slideCount > 1 && _pager.hasClients) {
        final next = (_page + 1) % _slideCount;
        _pager.animateToPage(next, duration: const Duration(milliseconds: 450), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pager.dispose();
    super.dispose();
  }

  Future<_HomeData> _load() async {
    final api = Api.instance;
    final results = await Future.wait<ApiResult?>([
      api.get('/content/hero-slides').then<ApiResult?>((v) => v).catchError((_) => null),
      api.get('/categories').then<ApiResult?>((v) => v),
      api.get('/products', query: {'featured': 'true', 'limit': '8'}).then<ApiResult?>((v) => v),
      api.get('/products', query: {'onSale': 'true', 'limit': '6'}).then<ApiResult?>((v) => v).catchError((_) => null),
    ]);
    final slidesRaw = results[0] == null ? <Map<String, dynamic>>[] : asMapList(results[0]!.map['slides'] ?? results[0]!.map['heroSlides'] ?? results[0]!.data);
    final slides = <_HeroSlide>[];
    for (final s in slidesRaw) {
      final img = imgUrl(s['mobileImage'] ?? s['image']);
      if (img.isEmpty) continue;
      slides.add(_HeroSlide(
        img,
        asString(s['titleTop']),
        asString(s['titleHighlight']),
        asString(s['subtitle']),
        asString(s['ctaLabel'], 'Shop Now'),
        asString(s['href'], '/shop'),
      ));
    }
    final cats = asMapList(results[1]!.map['categories']).map(Category.fromJson).where((c) => c.parentId == null && c.isActive).toList();
    final featured = asMapList(results[2]!.map['products']).map(Product.fromJson).toList();
    final offers = results[3] == null ? <Product>[] : asMapList(results[3]!.map['products']).map(Product.fromJson).toList();
    return _HomeData(slides, cats, featured, offers);
  }

  void _reload() {
    setState(() => _future = _load());
  }

  void _openHref(String href) {
    String? category;
    final q = href.indexOf('?');
    if (q >= 0) {
      category = Uri.splitQueryString(href.substring(q + 1))['category'];
    } else if (href.startsWith('/category/')) {
      category = href.substring('/category/'.length);
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => ShopScreen(category: category, title: category == null ? 'Shop' : null)));
  }

  @override
  Widget build(BuildContext context) {
    final site = context.watch<SiteState>().config;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            Image.asset('assets/images/logo.jpg', height: 38),
          ],
        ),
      ),
      body: RefreshIndicator(
        color: Brand.brown,
        onRefresh: () async {
          _reload();
          await _future.catchError((_) => _HomeData([], [], [], []));
        },
        child: FutureBuilder<_HomeData>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const LoadingView();
            if (snap.hasError) {
              return ListView(children: [SizedBox(height: 360, child: ErrorView(errorText(snap.error!), onRetry: _reload))]);
            }
            final data = snap.data!;
            _slideCount = data.slides.length;
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _searchBar(context),
                if (site.announcement.isNotEmpty) _announcement(site.announcement),
                _hero(data),
                if (data.categories.isNotEmpty) ...[
                  SectionTitle('Shop by Category', action: 'Sab dekhein', onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen()))),
                  _categories(data.categories),
                ],
                if (data.featured.isNotEmpty) ...[
                  const SectionTitle('Featured Products'),
                  ProductGrid(products: data.featured),
                ],
                if (data.offers.isNotEmpty) ...[
                  SectionTitle('Special Offers', action: 'Sab dekhein', onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen(onlyOffers: true, title: 'Offers')))),
                  ProductGrid(products: data.offers),
                ],
                _deliveryCard(site),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _searchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen(autofocusSearch: true))),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: Brand.soft, borderRadius: BorderRadius.circular(12), border: Border.all(color: Brand.line)),
          child: const Row(
            children: [
              Icon(Icons.search, color: Brand.muted),
              SizedBox(width: 10),
              Expanded(child: Text('Apni pasand ki cheez dhoondein...', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Brand.muted))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _announcement(String text) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: Brand.ink, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          const Icon(Icons.local_shipping_outlined, color: Brand.yellow, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Widget _hero(_HomeData data) {
    if (data.slides.isEmpty) {
      return Container(
        height: 150,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: Brand.soft, borderRadius: BorderRadius.circular(16)),
        alignment: Alignment.center,
        child: const Text('Fresh Food  /  Daily Essentials  /  Better Living', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, color: Brand.brown, fontSize: 16)),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 176,
          child: PageView.builder(
            controller: _pager,
            itemCount: data.slides.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) {
              final s = data.slides[i];
              return GestureDetector(
                onTap: () => _openHref(s.href),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      NetImage(s.image),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Colors.black.withAlpha(150), Colors.black.withAlpha(0)],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (s.top.isNotEmpty) Text(s.top, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                            if (s.highlight.isNotEmpty) Text(s.highlight, style: const TextStyle(color: Brand.yellow, fontSize: 22, fontWeight: FontWeight.w900)),
                            if (s.subtitle.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              SizedBox(width: 200, child: Text(s.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12.5))),
                            ],
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(color: Brand.yellow, borderRadius: BorderRadius.circular(20)),
                              child: Text(s.cta, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Brand.ink)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (data.slides.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                data.slides.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(color: i == _page ? Brand.brown : Brand.line, borderRadius: BorderRadius.circular(3)),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _categories(List<Category> cats) {
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: cats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final c = cats[i];
          return GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ShopScreen(category: c.slug, title: c.name))),
            child: SizedBox(
              width: 80,
              child: Column(
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Brand.yellow, width: 2)),
                    padding: const EdgeInsets.all(2),
                    child: ClipOval(child: NetImage(c.image, width: 66, height: 66)),
                  ),
                  const SizedBox(height: 6),
                  Text(c.name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.15)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _deliveryCard(SiteConfig site) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 22, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Brand.soft, borderRadius: BorderRadius.circular(16), border: Border.all(color: Brand.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Kyun Adee Foods?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          _point(Icons.local_shipping_outlined, 'Free delivery ${rs(site.freeThreshold)} se upar ke orders par'),
          _point(Icons.schedule, site.estimate),
          _point(Icons.verified_outlined, '100% pure aur khaalis products'),
          _point(Icons.payments_outlined, 'Cash on Delivery ki sahulat'),
        ],
      ),
    );
  }

  Widget _point(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: Brand.brown),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
        ],
      ),
    );
  }
}
