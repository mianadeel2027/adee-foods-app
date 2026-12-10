import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

class AdminMore extends StatelessWidget {
  const AdminMore({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    Widget tile(IconData icon, String title, Widget page) => ListTile(
          leading: Icon(icon, color: Brand.brown),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right, color: Brand.muted),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
        );
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(backgroundColor: Colors.white, surfaceTintColor: Colors.white, title: const Text('More', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.only(top: 14),
        children: [
          Panel(
            child: Row(
              children: [
                const Icon(Icons.verified_user_outlined, color: Brand.brown),
                const SizedBox(width: 10),
                Expanded(child: Text('${user?.name ?? ''} · ${user?.role ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700))),
              ],
            ),
          ),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                if (user?.can('catalog:read') ?? false) tile(Icons.category_outlined, 'Categories', const AdminCategories()),
                if (user?.can('customers:read') ?? false) ...[const Divider(height: 1), tile(Icons.people_outline, 'Customers', const AdminCustomers())],
                if (user?.can('messages:manage') ?? false) ...[const Divider(height: 1), tile(Icons.mail_outline, 'Messages', const AdminMessages())],
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined, color: Brand.brown),
                  title: const Text('Customer app par wapas', style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AdminCategories extends StatefulWidget {
  const AdminCategories({super.key});

  @override
  State<AdminCategories> createState() => _AdminCategoriesState();
}

class _AdminCategoriesState extends State<AdminCategories> {
  List<Category>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await Api.instance.get('/categories', query: {'includeInactive': 'true', 'withProductCount': 'true'});
      if (mounted) setState(() => _items = asMapList(res.map['categories']).map(Category.fromJson).toList());
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    }
  }

  Future<void> _edit([Category? c]) async {
    final name = TextEditingController(text: c?.name ?? '');
    final desc = TextEditingController(text: c?.description ?? '');
    String image = c?.image ?? '';
    bool active = c?.isActive ?? true;
    bool busy = false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(c == null ? 'Nayi category' : 'Category edit'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: busy
                      ? null
                      : () async {
                          final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
                          if (f == null) return;
                          setS(() => busy = true);
                          try {
                            final url = await Api.instance.uploadImage(f.path, folder: 'categories');
                            setS(() => image = imgUrl(url));
                          } on ApiException catch (e) {
                            if (ctx.mounted) showMsg(ctx, e.message, error: true);
                          }
                          setS(() => busy = false);
                        },
                  child: NetImage(image, width: 90, height: 90, radius: BorderRadius.circular(12)),
                ),
                const Text('Photo badalne ke liye dabayein', style: TextStyle(fontSize: 11, color: Brand.muted)),
                const SizedBox(height: 10),
                TextField(controller: name, decoration: fieldDecoration('Naam')),
                const SizedBox(height: 10),
                TextField(controller: desc, maxLines: 2, decoration: fieldDecoration('Description')),
                SwitchListTile(value: active, onChanged: (v) => setS(() => active = v), title: const Text('Active'), contentPadding: EdgeInsets.zero),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      setS(() => busy = true);
                      try {
                        final body = <String, dynamic>{'name': name.text.trim(), 'description': desc.text.trim(), 'isActive': active};
                        if (image.isNotEmpty) body['image'] = image;
                        if (c == null) {
                          await Api.instance.post('/categories', body: body);
                        } else {
                          await Api.instance.patch('/categories/${c.id}', body: body);
                        }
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
    name.dispose();
    desc.dispose();
    if (saved == true) _load();
  }

  Future<void> _delete(Category c) async {
    final ok = await confirmDialog(context, 'Category delete karein?', '"${c.name}" delete ho jayegi.', yes: 'Delete', no: 'Nahi');
    if (!ok) return;
    try {
      await Api.instance.delete('/categories/${c.id}');
      _load();
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = context.watch<AuthState>().user?.can('categories:write') ?? false;
    Widget body;
    if (_error != null && _items == null) {
      body = ErrorView(_error!, onRetry: _load);
    } else if (_items == null) {
      body = const LoadingView();
    } else {
      body = RefreshIndicator(
        color: Brand.brown,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 90),
          children: [
            for (final c in _items!)
              Panel(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    NetImage(c.image, width: 50, height: 50, radius: BorderRadius.circular(10)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${c.productCount} products${c.isActive ? '' : ' · hidden'}', style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    if (canWrite) ...[
                      IconButton(onPressed: () => _edit(c), icon: const Icon(Icons.edit_outlined)),
                      IconButton(onPressed: () => _delete(c), icon: const Icon(Icons.delete_outline, color: Brand.red)),
                    ],
                  ],
                ),
              ),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(title: const Text('Categories', style: TextStyle(fontWeight: FontWeight.w800))),
      body: body,
      floatingActionButton: canWrite ? FloatingActionButton(onPressed: () => _edit(), backgroundColor: Brand.yellow, foregroundColor: Brand.ink, child: const Icon(Icons.add)) : null,
    );
  }
}

class AdminCustomers extends StatefulWidget {
  const AdminCustomers({super.key});

  @override
  State<AdminCustomers> createState() => _AdminCustomersState();
}

class _AdminCustomersState extends State<AdminCustomers> {
  final _search = TextEditingController();
  List<AppUser>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final q = <String, dynamic>{'limit': 50};
      if (_search.text.trim().isNotEmpty) q['search'] = _search.text.trim();
      final res = await Api.instance.get('/admin/customers', query: q);
      if (mounted) setState(() {
        _error = null;
        _items = asMapList(res.map['customers']).map(AppUser.fromJson).toList();
      });
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    }
  }

  Future<void> _toggle(AppUser u) async {
    try {
      await Api.instance.patch('/admin/customers/${u.id}', body: {'isActive': !u.isActive});
      _load();
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = context.watch<AuthState>().user?.can('customers:write') ?? false;
    Widget body;
    if (_error != null && _items == null) {
      body = ErrorView(_error!, onRetry: _load);
    } else if (_items == null) {
      body = const LoadingView();
    } else if (_items!.isEmpty) {
      body = const EmptyView(icon: Icons.people_outline, title: 'Koi customer nahi mila');
    } else {
      body = RefreshIndicator(
        color: Brand.brown,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          children: [
            for (final u in _items!)
              Panel(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(backgroundColor: Brand.yellow, child: Text(u.name.isEmpty ? '?' : u.name[0].toUpperCase(), style: const TextStyle(color: Brand.ink, fontWeight: FontWeight.w800))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${u.email}${u.phone.isEmpty ? '' : '\n${u.phone}'}', style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                          Text('${u.orderCount} orders${u.isActive ? '' : ' · disabled'}', style: TextStyle(fontSize: 12.5, color: u.isActive ? Brand.muted : Brand.red)),
                        ],
                      ),
                    ),
                    if (canWrite) Switch(value: u.isActive, activeColor: Brand.brown, onChanged: (_) => _toggle(u)),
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
        title: const Text('Customers', style: TextStyle(fontWeight: FontWeight.w800)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(controller: _search, textInputAction: TextInputAction.search, onSubmitted: (_) => _load(), decoration: fieldDecoration('Naam, email ya phone', prefix: const Icon(Icons.search))),
          ),
        ),
      ),
      body: body,
    );
  }
}

class AdminMessages extends StatefulWidget {
  const AdminMessages({super.key});

  @override
  State<AdminMessages> createState() => _AdminMessagesState();
}

class _AdminMessagesState extends State<AdminMessages> {
  List<Map<String, dynamic>>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await Api.instance.get('/admin/messages', query: {'limit': 50});
      if (mounted) setState(() => _items = asMapList(res.map['messages']));
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    }
  }

  Future<void> _setStatus(String id, String status) async {
    try {
      await Api.instance.patch('/admin/messages/$id/status', body: {'status': status});
      _load();
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_error != null && _items == null) {
      body = ErrorView(_error!, onRetry: _load);
    } else if (_items == null) {
      body = const LoadingView();
    } else if (_items!.isEmpty) {
      body = const EmptyView(icon: Icons.mail_outline, title: 'Koi message nahi');
    } else {
      body = RefreshIndicator(
        color: Brand.brown,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          children: [
            for (final m in _items!)
              Panel(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(asString(m['subject'], 'Message'), style: const TextStyle(fontWeight: FontWeight.w800))),
                        Text(asString(m['status']), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: asString(m['status']) == 'RESOLVED' ? Brand.green : const Color(0xFFE08A00))),
                      ],
                    ),
                    Text('${asString(m['name'])} · ${asString(m['email'])}${asString(m['phone']).isEmpty ? '' : ' · ${asString(m['phone'])}'}', style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    Text(asString(m['message'])),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(dateTimeLabel(m['createdAt']), style: const TextStyle(color: Brand.muted, fontSize: 12)),
                        const Spacer(),
                        if (asString(m['status']) != 'RESOLVED') TextButton(onPressed: () => _setStatus(asString(m['id']), 'RESOLVED'), child: const Text('Resolved', style: TextStyle(color: Brand.green))),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }
    return Scaffold(backgroundColor: const Color(0xFFFAFAFA), appBar: AppBar(title: const Text('Messages', style: TextStyle(fontWeight: FontWeight.w800))), body: body);
  }
}
