import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api.dart';
import 'core/config.dart';
import 'screens/customer/account_screen.dart';
import 'screens/customer/cart_screen.dart';
import 'screens/customer/home_screen.dart';
import 'screens/customer/order_screens.dart';
import 'screens/customer/shop_screen.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.instance.init();
  runApp(const AdeeFoodsApp());
}

class AdeeFoodsApp extends StatelessWidget {
  const AdeeFoodsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthState()),
        ChangeNotifierProvider(create: (_) => SiteState()),
        ChangeNotifierProvider(create: (_) => CartState()),
        ChangeNotifierProvider(create: (_) => FavouritesState()),
      ],
      child: MaterialApp(
        title: 'Adee Foods',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        builder: (context, child) {
          // Keep layouts intact when the phone uses a very large system font.
          final mq = MediaQuery.of(context);
          final scale = mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.1);
          return MediaQuery(data: mq.copyWith(textScaler: scale), child: child ?? const SizedBox.shrink());
        },
        home: const RootShell(),
      ),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthState>();
      final site = context.read<SiteState>();
      final cart = context.read<CartState>();
      final favs = context.read<FavouritesState>();
      await Future.wait([auth.init(), site.load(), favs.init()]);
      await cart.refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final count = context.watch<CartState>().count;
    return ValueListenableBuilder<int>(
      valueListenable: tabIndex,
      builder: (context, index, _) {
        return PopScope(
          canPop: index == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) tabIndex.value = 0;
          },
          child: Scaffold(
            body: IndexedStack(
              index: index,
              children: const [
                HomeScreen(),
                ShopScreen(asTab: true),
                CartScreen(),
                OrdersTab(),
                AccountTab(),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: index,
              backgroundColor: Colors.white,
              indicatorColor: Brand.yellow,
              onDestinationSelected: (i) => tabIndex.value = i,
              destinations: [
                const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
                const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Shop'),
                NavigationDestination(
                  icon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: const Icon(Icons.shopping_cart_outlined)),
                  selectedIcon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: const Icon(Icons.shopping_cart)),
                  label: 'Cart',
                ),
                const NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Orders'),
                const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
              ],
            ),
          ),
        );
      },
    );
  }
}
