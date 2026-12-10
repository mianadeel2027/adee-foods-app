import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';
import '../admin/admin_shell.dart';
import 'shop_screen.dart';

Future<void> _open(BuildContext context, String url) async {
  try {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) showMsg(context, 'Link nahi khul saka', error: true);
  } catch (_) {
    if (context.mounted) showMsg(context, 'Link nahi khul saka', error: true);
  }
}

class AccountTab extends StatelessWidget {
  const AccountTab({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final site = context.watch<SiteState>().config;
    final user = auth.user;
    final waDigits = site.whatsapp.replaceAll(RegExp(r'[^0-9]'), '');

    Widget tile(IconData icon, String title, VoidCallback onTap, {String? sub, Color? color}) {
      return ListTile(
        leading: Icon(icon, color: color ?? Brand.brown),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
        subtitle: sub == null ? null : Text(sub, style: const TextStyle(fontSize: 12.5)),
        trailing: const Icon(Icons.chevron_right, color: Brand.muted),
        onTap: onTap,
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Account', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: 14, bottom: 30),
        children: [
          Panel(
            child: user == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Adee Foods mein khush amdeed', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                      const SizedBox(height: 4),
                      const Text('Login karke orders, favourites aur addresses ek jagah dekhein.', style: TextStyle(color: Brand.muted, fontSize: 13)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: PrimaryButton(label: 'Login', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())))),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), side: const BorderSide(color: Brand.brown)),
                              child: const Text('Register', style: TextStyle(color: Brand.brown, fontWeight: FontWeight.w800)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: Brand.yellow,
                        child: Text(user.name.isEmpty ? '?' : user.name[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: Brand.ink)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                            Text(user.email, style: const TextStyle(color: Brand.muted, fontSize: 13)),
                            if (user.isStaff) Padding(padding: const EdgeInsets.only(top: 4), child: StatusChip('CONFIRMED', label: user.role)),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          if (user != null && user.isStaff)
            Panel(
              padding: EdgeInsets.zero,
              child: tile(Icons.admin_panel_settings_outlined, 'Admin Panel', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminShell())),
                  sub: 'Orders, products, stock aur customers manage karein'),
            ),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                tile(Icons.favorite_border, 'Favourites', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FavouritesScreen()))),
                const Divider(height: 1),
                tile(Icons.local_offer_outlined, 'Offers', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen(onlyOffers: true, title: 'Offers')))),
                if (user != null) ...[
                  const Divider(height: 1),
                  tile(Icons.person_outline, 'Profile edit karein', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()))),
                  const Divider(height: 1),
                  tile(Icons.lock_outline, 'Password badlein', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen()))),
                ],
              ],
            ),
          ),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                if (site.supportPhone.isNotEmpty) tile(Icons.call_outlined, 'Call karein', () => _open(context, 'tel:${site.supportPhone.replaceAll(' ', '')}'), sub: site.supportPhone),
                if (waDigits.isNotEmpty) ...[
                  const Divider(height: 1),
                  tile(Icons.chat_outlined, 'WhatsApp', () => _open(context, 'https://wa.me/$waDigits')),
                ],
                if (site.supportEmail.isNotEmpty) ...[
                  const Divider(height: 1),
                  tile(Icons.mail_outline, 'Email', () => _open(context, 'mailto:${site.supportEmail}'), sub: site.supportEmail),
                ],
                const Divider(height: 1),
                tile(Icons.language, 'Website', () => _open(context, 'https://www.adeefoods.com')),
              ],
            ),
          ),
          if (user != null)
            Panel(
              padding: EdgeInsets.zero,
              child: tile(Icons.logout, 'Logout', () async {
                final ok = await confirmDialog(context, 'Logout karein?', 'Aap account se logout ho jayenge.', yes: 'Logout', no: 'Nahi');
                if (!ok || !context.mounted) return;
                await context.read<AuthState>().logout();
                if (context.mounted) await context.read<CartState>().reset();
              }, color: Brand.red),
            ),
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Center(child: Text('Adee Foods App v1.0.0', style: TextStyle(color: Brand.muted, fontSize: 12))),
          ),
        ],
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_email.text.trim().isEmpty || _pass.text.isEmpty) {
      showMsg(context, 'Email aur password likhein', error: true);
      return;
    }
    final cart = context.read<CartState>();
    final auth = context.read<AuthState>();
    try {
      await auth.login(_email.text, _pass.text);
      await cart.reset();
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthState>().busy;
    return Scaffold(
      appBar: AppBar(title: const Text('Login', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: Image.asset('assets/images/logo.jpg', height: 90)),
          const SizedBox(height: 24),
          TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: fieldDecoration('Email', prefix: const Icon(Icons.mail_outline))),
          const SizedBox(height: 14),
          TextField(
            controller: _pass,
            obscureText: _hide,
            decoration: fieldDecoration('Password', prefix: const Icon(Icons.lock_outline), suffix: IconButton(icon: Icon(_hide ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _hide = !_hide))),
            onSubmitted: (_) => _submit(),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
              child: const Text('Password bhool gaye?', style: TextStyle(color: Brand.brown)),
            ),
          ),
          const SizedBox(height: 6),
          PrimaryButton(label: 'Login', busy: busy, onPressed: busy ? null : _submit),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
            child: const Text('Naya account banayein', style: TextStyle(color: Brand.brown, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  Map<String, String> _errors = {};

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final cart = context.read<CartState>();
    final auth = context.read<AuthState>();
    setState(() => _errors = {});
    try {
      await auth.register(_name.text, _email.text, _pass.text, _phone.text);
      await cart.reset();
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = e.fieldErrors);
      showMsg(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthState>().busy;
    return Scaffold(
      appBar: AppBar(title: const Text('Register', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: fieldDecoration('Poora naam', error: _errors['name'])),
          const SizedBox(height: 14),
          TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: fieldDecoration('Email', error: _errors['email'])),
          const SizedBox(height: 14),
          TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: fieldDecoration('Phone (optional)', error: _errors['phone'])),
          const SizedBox(height: 14),
          TextField(controller: _pass, obscureText: true, decoration: fieldDecoration('Password (kam az kam 8 characters)', error: _errors['password'])),
          const SizedBox(height: 20),
          PrimaryButton(label: 'Account banayein', busy: busy, onPressed: busy ? null : _submit),
        ],
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await Api.instance.post('/auth/forgot-password', body: {'email': _email.text.trim()});
      if (mounted) {
        showMsg(context, 'Agar email maujood hai to reset link bhej diya gaya hai');
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Password reset', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Apni email likhein, hum reset link bhej denge.', style: TextStyle(color: Brand.muted)),
          const SizedBox(height: 16),
          TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: fieldDecoration('Email')),
          const SizedBox(height: 16),
          PrimaryButton(label: 'Link bhejein', busy: _busy, onPressed: _busy ? null : _submit),
        ],
      ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthState>().user;
    _name = TextEditingController(text: u?.name ?? '');
    _phone = TextEditingController(text: u?.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await context.read<AuthState>().updateProfile(_name.text, _phone.text);
      if (mounted) {
        showMsg(context, 'Profile save ho gayi');
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(controller: _name, decoration: fieldDecoration('Naam')),
          const SizedBox(height: 14),
          TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: fieldDecoration('Phone')),
          const SizedBox(height: 20),
          PrimaryButton(label: 'Save', busy: _busy, onPressed: _busy ? null : _save),
        ],
      ),
    );
  }
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await Api.instance.post('/auth/change-password', body: {'currentPassword': _old.text, 'newPassword': _new.text});
      if (mounted) {
        showMsg(context, 'Password badal gaya');
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Password badlein', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(controller: _old, obscureText: true, decoration: fieldDecoration('Purana password')),
          const SizedBox(height: 14),
          TextField(controller: _new, obscureText: true, decoration: fieldDecoration('Naya password')),
          const SizedBox(height: 20),
          PrimaryButton(label: 'Save', busy: _busy, onPressed: _busy ? null : _save),
        ],
      ),
    );
  }
}

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  List<Product>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final slugs = context.read<FavouritesState>().slugs.toList();
    if (slugs.isEmpty) {
      setState(() => _items = []);
      return;
    }
    try {
      final res = await Api.instance.get('/products', query: {'slugs': slugs.join(','), 'limit': 50});
      if (mounted) setState(() => _items = asMapList(res.map['products']).map(Product.fromJson).toList());
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final favs = context.watch<FavouritesState>();
    final shown = (_items ?? []).where((p) => favs.has(p.slug)).toList();
    Widget body;
    if (_error != null) {
      body = ErrorView(_error!, onRetry: _load);
    } else if (_items == null) {
      body = const LoadingView();
    } else if (shown.isEmpty) {
      body = const EmptyView(icon: Icons.favorite_border, title: 'Koi favourite nahi', subtitle: 'Products par dil ka nishan dabayein.');
    } else {
      body = SingleChildScrollView(padding: const EdgeInsets.only(top: 12), child: ProductGrid(products: shown));
    }
    return Scaffold(appBar: AppBar(title: const Text('Favourites', style: TextStyle(fontWeight: FontWeight.w800))), body: body);
  }
}
