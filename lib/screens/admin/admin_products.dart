import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

class AdminProducts extends StatefulWidget {
  const AdminProducts({super.key});

  @override
  State<AdminProducts> createState() => _AdminProductsState();
}

class _AdminProductsState extends State<AdminProducts> {
  final List<Product> _items = [];
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _status = 'all';
  int _page = 1;
  bool _hasNext = false;
  bool _loading = true;
  bool _more = false;
  String? _error;

  static const _statuses = {'all': 'Sab', 'active': 'Active', 'draft': 'Draft', 'archived': 'Archived'};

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
      final q = <String, dynamic>{'page': _page, 'limit': 20, 'status': _status};
      if (_search.text.trim().isNotEmpty) q['search'] = _search.text.trim();
      final res = await Api.instance.get('/admin/products', query: q);
      final list = asMapList(res.map['products']).map(Product.fromJson).toList();
      if (reset) _items.clear();
      _items.addAll(list);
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

  Future<void> _openForm([Product? p]) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ProductFormScreen(product: p)));
    if (changed == true && mounted) _load(reset: true);
  }

  Future<void> _stock(Product p) async {
    final ok = await showStockDialog(context, p);
    if (ok == true && mounted) _load(reset: true);
  }

  Future<void> _action(Product p, String what) async {
    try {
      if (what == 'archive') {
        await Api.instance.post('/products/${p.id}/archive');
      } else if (what == 'restore') {
        await Api.instance.post('/products/${p.id}/restore');
      } else if (what == 'delete') {
        final ok = await confirmDialog(context, 'Product delete karein?', '"${p.name}" hamesha ke liye delete ho jayega.', yes: 'Delete', no: 'Nahi');
        if (!ok) return;
        await Api.instance.delete('/products/${p.id}');
      }
      if (mounted) {
        showMsg(context, 'Ho gaya');
        _load(reset: true);
      }
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    final canWrite = user?.can('products:write') ?? false;
    final canStock = user?.can('inventory:write') ?? false;
    Widget body;
    if (_loading) {
      body = const LoadingView();
    } else if (_error != null && _items.isEmpty) {
      body = ErrorView(_error!, onRetry: () => _load(reset: true));
    } else if (_items.isEmpty) {
      body = const EmptyView(icon: Icons.inventory_2_outlined, title: 'Koi product nahi mila');
    } else {
      body = RefreshIndicator(
        color: Brand.brown,
        onRefresh: () => _load(reset: true),
        child: ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.only(top: 6, bottom: 90),
          itemCount: _items.length + (_more ? 1 : 0),
          itemBuilder: (_, i) {
            if (i >= _items.length) return const LoadingView();
            final p = _items[i];
            return Panel(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              padding: const EdgeInsets.all(10),
              child: InkWell(
                onTap: canWrite ? () => _openForm(p) : null,
                child: Row(
                  children: [
                    NetImage(p.image, width: 60, height: 60, radius: BorderRadius.circular(10)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${rs(p.price)} · ${p.categoryName}', style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                          const SizedBox(height: 2),
                          Text(
                            p.isArchived ? 'Archived' : (!p.isActive ? 'Draft' : (p.stock <= 0 ? 'Out of stock' : 'Stock: ${p.stock}')),
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.isArchived || !p.isActive ? Brand.muted : (p.stock <= 0 ? Brand.red : (p.lowStock ? const Color(0xFFE08A00) : Brand.green))),
                          ),
                        ],
                      ),
                    ),
                    if (canStock || canWrite)
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'edit') _openForm(p);
                          if (v == 'stock') _stock(p);
                          if (v == 'archive' || v == 'restore' || v == 'delete') _action(p, v);
                        },
                        itemBuilder: (_) => [
                          if (canWrite) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                          if (canStock) const PopupMenuItem(value: 'stock', child: Text('Stock adjust')),
                          if (canWrite) PopupMenuItem(value: p.isArchived ? 'restore' : 'archive', child: Text(p.isArchived ? 'Restore' : 'Archive')),
                          if (canWrite) const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Brand.red))),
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
        title: const Text('Products', style: TextStyle(fontWeight: FontWeight.w800)),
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
                  decoration: fieldDecoration('Product search', prefix: const Icon(Icons.search)),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final e in _statuses.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(e.value),
                          selected: _status == e.key,
                          selectedColor: Brand.yellow,
                          onSelected: (_) {
                            _status = e.key;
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
      floatingActionButton: canWrite
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: Brand.yellow,
              foregroundColor: Brand.ink,
              icon: const Icon(Icons.add),
              label: const Text('Naya product', style: TextStyle(fontWeight: FontWeight.w800)),
            )
          : null,
    );
  }
}

Future<bool?> showStockDialog(BuildContext context, Product p) {
  final qty = TextEditingController();
  final note = TextEditingController();
  String type = 'RESTOCK';
  String? variantId = p.hasVariants && p.variants.isNotEmpty ? (p.defaultVariantId ?? p.variants.first.id) : null;
  bool busy = false;
  const types = {'RESTOCK': 'Restock (+)', 'DAMAGE': 'Damage (-)', 'ADJUSTMENT': 'Adjust (+/-)', 'RETURN': 'Return (+)', 'CORRECTION': 'Correction (+/-)'};

  return showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: Text('Stock: ${p.name}', maxLines: 2, overflow: TextOverflow.ellipsis),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Maujooda stock: ${p.stock}', style: const TextStyle(color: Brand.muted)),
              const SizedBox(height: 10),
              if (variantId != null)
                Wrap(
                  spacing: 6,
                  children: [
                    for (final v in p.variants)
                      ChoiceChip(label: Text('${v.label} (${v.stock})'), selected: variantId == v.id, selectedColor: Brand.yellow, onSelected: (_) => setS(() => variantId = v.id)),
                  ],
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final e in types.entries) ChoiceChip(label: Text(e.value), selected: type == e.key, selectedColor: Brand.yellow, onSelected: (_) => setS(() => type = e.key)),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qty,
                keyboardType: const TextInputType.numberWithOptions(signed: true),
                decoration: fieldDecoration(type == 'ADJUSTMENT' || type == 'CORRECTION' ? 'Quantity (- ya +)' : 'Quantity'),
              ),
              const SizedBox(height: 10),
              TextField(controller: note, decoration: fieldDecoration('Wajah (kam az kam 3 huroof)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: busy
                ? null
                : () async {
                    var n = int.tryParse(qty.text.trim());
                    if (n == null || n == 0) {
                      showMsg(ctx, 'Sahi quantity likhein', error: true);
                      return;
                    }
                    if (type == 'DAMAGE') n = -n.abs();
                    if (type == 'RESTOCK' || type == 'RETURN') n = n.abs();
                    if (note.text.trim().length < 3) {
                      showMsg(ctx, 'Wajah likhein', error: true);
                      return;
                    }
                    setS(() => busy = true);
                    try {
                      final body = <String, dynamic>{'productId': p.id, 'type': type, 'delta': n, 'note': note.text.trim()};
                      if (variantId != null) body['variantId'] = variantId;
                      await Api.instance.post('/admin/inventory/adjust', body: body);
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } on ApiException catch (e) {
                      if (ctx.mounted) showMsg(ctx, e.message, error: true);
                      setS(() => busy = false);
                    }
                  },
            child: const Text('Save', style: TextStyle(color: Brand.brown, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    ),
  );
}

class ProductFormScreen extends StatefulWidget {
  final Product? product;
  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _unit;
  late final TextEditingController _price;
  late final TextEditingController _compare;
  late final TextEditingController _stock;
  late final TextEditingController _low;
  late final TextEditingController _desc;
  String _image = '';
  String _categoryId = '';
  String _badge = 'NONE';
  bool _featured = false;
  bool _active = true;
  bool _busy = false;
  bool _uploading = false;
  List<Category> _cats = [];
  Map<String, String> _errors = {};

  bool get _editing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _unit = TextEditingController(text: p?.unit ?? '');
    _price = TextEditingController(text: p == null ? '' : p.price.toStringAsFixed(p.price == p.price.roundToDouble() ? 0 : 2));
    _compare = TextEditingController(text: p?.comparePrice == null ? '' : p!.comparePrice!.toStringAsFixed(0));
    _stock = TextEditingController(text: '0');
    _low = TextEditingController(text: '${p?.lowStockThreshold ?? 10}');
    _desc = TextEditingController(text: p?.description ?? '');
    _image = p?.image ?? '';
    _categoryId = p?.categoryId ?? '';
    _badge = p?.badge ?? 'NONE';
    _featured = p?.isFeatured ?? false;
    _active = p?.isActive ?? true;
    _loadCats();
  }

  @override
  void dispose() {
    for (final c in [_name, _unit, _price, _compare, _stock, _low, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCats() async {
    try {
      final res = await Api.instance.get('/categories', query: {'includeInactive': 'true'});
      if (mounted) setState(() => _cats = asMapList(res.map['categories']).map(Category.fromJson).toList());
    } catch (_) {}
  }

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      final url = await Api.instance.uploadImage(file.path, folder: 'products');
      if (mounted) setState(() => _image = imgUrl(url));
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _pickCategory() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final c in _cats)
              ListTile(
                title: Text(c.parentId == null ? c.name : '   ${c.name}'),
                trailing: c.id == _categoryId ? const Icon(Icons.check, color: Brand.green) : null,
                onTap: () => Navigator.pop(ctx, c.id),
              ),
          ],
        ),
      ),
    );
    if (id != null) setState(() => _categoryId = id);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_categoryId.isEmpty) {
      showMsg(context, 'Category chunein', error: true);
      return;
    }
    final body = <String, dynamic>{
      'name': _name.text.trim(),
      'unit': _unit.text.trim(),
      'price': asDouble(_price.text),
      'comparePrice': _compare.text.trim().isEmpty ? null : asDouble(_compare.text),
      'description': _desc.text.trim(),
      'categoryId': _categoryId,
      'badge': _badge,
      'isFeatured': _featured,
      'isActive': _active,
      'lowStockThreshold': asInt(_low.text, 10),
    };
    if (_image.isNotEmpty) body['image'] = _image;
    if (!_editing) body['stock'] = asInt(_stock.text);
    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      if (_editing) {
        await Api.instance.patch('/products/${widget.product!.id}', body: body);
      } else {
        await Api.instance.post('/products', body: body);
      }
      if (mounted) {
        showMsg(context, 'Product save ho gaya');
        Navigator.pop(context, true);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _errors = e.fieldErrors);
        showMsg(context, e.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _req(String? v, String l) => (v == null || v.trim().isEmpty) ? '$l zaroori hai' : null;

  @override
  Widget build(BuildContext context) {
    final catName = _cats.where((c) => c.id == _categoryId).map((c) => c.name).firstOrNull ?? widget.product?.categoryName ?? '';
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Product edit' : 'Naya product', style: const TextStyle(fontWeight: FontWeight.w800))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: GestureDetector(
                onTap: _uploading ? null : _pickImage,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    NetImage(_image, width: 150, height: 150, radius: BorderRadius.circular(16)),
                    if (_uploading) const CircularProgressIndicator(color: Brand.brown),
                  ],
                ),
              ),
            ),
            Center(child: TextButton.icon(onPressed: _uploading ? null : _pickImage, icon: const Icon(Icons.photo_library_outlined), label: const Text('Photo chunein'))),
            const SizedBox(height: 8),
            TextFormField(controller: _name, decoration: fieldDecoration('Product ka naam', error: _errors['name']), validator: (v) => _req(v, 'Naam')),
            const SizedBox(height: 12),
            TextFormField(controller: _unit, decoration: fieldDecoration('Unit (jaise 500g, 1 kg)', error: _errors['unit']), validator: (v) => _req(v, 'Unit')),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: TextFormField(controller: _price, keyboardType: TextInputType.number, decoration: fieldDecoration('Price', error: _errors['price']), validator: (v) => asDouble(v) <= 0 ? 'Price likhein' : null)),
                const SizedBox(width: 10),
                Expanded(child: TextFormField(controller: _compare, keyboardType: TextInputType.number, decoration: fieldDecoration('Purani price', error: _errors['comparePrice']))),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (!_editing) ...[
                  Expanded(child: TextFormField(controller: _stock, keyboardType: TextInputType.number, decoration: fieldDecoration('Stock'))),
                  const SizedBox(width: 10),
                ],
                Expanded(child: TextFormField(controller: _low, keyboardType: TextInputType.number, decoration: fieldDecoration('Low stock alert'))),
              ],
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickCategory,
              child: InputDecorator(
                decoration: fieldDecoration('Category', error: _errors['categoryId'], suffix: const Icon(Icons.arrow_drop_down)),
                child: Text(catName.isEmpty ? 'Chunein' : catName),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _desc, maxLines: 4, decoration: fieldDecoration('Description')),
            const SizedBox(height: 12),
            const Text('Badge', style: TextStyle(fontWeight: FontWeight.w700)),
            Wrap(
              spacing: 8,
              children: [
                for (final b in const ['NONE', 'BEST_SELLER', 'DISCOUNT', 'NEW', 'ORGANIC'])
                  ChoiceChip(label: Text(b == 'NONE' ? 'Koi nahi' : b.replaceAll('_', ' ')), selected: _badge == b, selectedColor: Brand.yellow, onSelected: (_) => setState(() => _badge = b)),
              ],
            ),
            SwitchListTile(value: _featured, onChanged: (v) => setState(() => _featured = v), title: const Text('Featured'), activeColor: Brand.brown, contentPadding: EdgeInsets.zero),
            SwitchListTile(value: _active, onChanged: (v) => setState(() => _active = v), title: const Text('Store par dikhayein (active)'), activeColor: Brand.brown, contentPadding: EdgeInsets.zero),
            if (_editing && widget.product!.hasVariants)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Is product ke pack sizes website ke admin se edit karein.', style: TextStyle(color: Brand.muted, fontSize: 12.5)),
              ),
            const SizedBox(height: 8),
            PrimaryButton(label: 'Save', busy: _busy, onPressed: _busy || _uploading ? null : _save),
          ],
        ),
      ),
    );
  }
}
