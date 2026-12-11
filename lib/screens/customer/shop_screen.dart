import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';

const List<List<String>> kSorts = [
  ['recommended', 'Recommended'],
  ['newest', 'Newest'],
  ['popularity', 'Most popular'],
  ['price-asc', 'Price: low to high'],
  ['price-desc', 'Price: high to low'],
  ['rating', 'Top rated'],
  ['name-asc', 'Name: A to Z'],
];

class ShopScreen extends StatefulWidget {
  final String? category;
  final String? title;
  final bool autofocusSearch;
  final bool onlyOffers;
  final bool asTab;

  const ShopScreen({super.key, this.category, this.title, this.autofocusSearch = false, this.onlyOffers = false, this.asTab = false});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final TextEditingController _search = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<Product> _products = <Product>[];
  List<Category> _categories = <Category>[];
  String? _category;
  String _sort = 'recommended';
  int _page = 1;
  bool _hasNext = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _total = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _category = widget.category;
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400 && _hasNext && !_loadingMore && !_loading) {
        _loadMore();
      }
    });
    _loadCategories();
    _load(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final res = await Api.instance.get('/categories');
      if (!mounted) return;
      setState(() {
        _categories = asMapList(res.map['categories']).map(Category.fromJson).where((c) => c.parentId == null && c.isActive).toList();
      });
    } catch (_) {}
  }

  Map<String, dynamic> _query(int page) => {
        'search': _search.text.trim(),
        'category': _category,
        'sort': _sort,
        'page': page.toString(),
        'limit': '20',
        'onSale': widget.onlyOffers ? 'true' : null,
      };

  Future<void> _load({bool reset = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      if (reset) _page = 1;
    });
    try {
      final res = await Api.instance.get('/products', query: _query(1));
      if (!mounted) return;
      setState(() {
        _products
          ..clear()
          ..addAll(asMapList(res.map['products']).map(Product.fromJson));
        _hasNext = res.hasNext;
        _total = asInt(res.meta['total'], _products.length);
        _page = 1;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorText(e);
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final res = await Api.instance.get('/products', query: _query(_page + 1));
      if (!mounted) return;
      setState(() {
        _products.addAll(asMapList(res.map['products']).map(Product.fromJson));
        _hasNext = res.hasNext;
        _page += 1;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _load(reset: true));
  }

  Future<void> _pickSort() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(padding: EdgeInsets.all(16), child: Text('Sort by', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            for (final s in kSorts)
              ListTile(
                title: Text(s[1]),
                trailing: _sort == s[0] ? const Icon(Icons.check, color: Brand.brown) : null,
                onTap: () => Navigator.pop(ctx, s[0]),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null && picked != _sort) {
      _sort = picked;
      _load(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title ?? (widget.onlyOffers ? 'Offers' : 'Shop');
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: !widget.asTab,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(onPressed: _pickSort, icon: const Icon(Icons.sort_rounded), tooltip: 'Sort'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _search,
              autofocus: widget.autofocusSearch,
              textInputAction: TextInputAction.search,
              onChanged: _onSearchChanged,
              onSubmitted: (_) => _load(reset: true),
              decoration: fieldDecoration(
                'Search products',
                prefix: const Icon(Icons.search),
                suffix: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          _load(reset: true);
                        },
                      ),
              ),
            ),
          ),
          if (_categories.isNotEmpty)
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _chip('All', _category == null, () {
                    _category = null;
                    _load(reset: true);
                  }),
                  for (final c in _categories)
                    _chip(c.name, _category == c.slug, () {
                      _category = c.slug;
                      _load(reset: true);
                    }),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Text(_loading ? 'Loading...' : '$_total products', style: const TextStyle(color: Brand.muted, fontSize: 13)),
                const Spacer(),
                Flexible(child: Text(kSorts.firstWhere((s) => s[0] == _sort)[1], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Brand.muted, fontSize: 13))),
              ],
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: Brand.yellow,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, color: selected ? Brand.ink : Brand.muted, fontSize: 13),
        side: BorderSide(color: selected ? Brand.yellow : Brand.line),
        showCheckmark: false,
      ),
    );
  }

  Widget _body() {
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorView(_error!, onRetry: () => _load(reset: true));
    if (_products.isEmpty) {
      return const EmptyView(icon: Icons.search_off_rounded, title: 'Koi product nahi mila', subtitle: 'Doosra naam ya category try karein.');
    }
    return RefreshIndicator(
      color: Brand.brown,
      onRefresh: () => _load(reset: true),
      child: SingleChildScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            ProductGrid(products: _products),
            if (_loadingMore) const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: Brand.brown)),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
