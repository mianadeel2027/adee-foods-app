import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';

/// Which bottom tab of the customer shell is open (so any screen can switch tabs).
final ValueNotifier<int> tabIndex = ValueNotifier<int>(0);

class AuthState extends ChangeNotifier {
  AppUser? user;
  bool ready = false;
  bool busy = false;

  bool get loggedIn => user != null;
  bool get isStaff => user?.isStaff ?? false;

  Future<void> init() async {
    Api.instance.onUnauthorized = () {
      if (user != null) {
        user = null;
        Api.instance.saveToken(null);
        notifyListeners();
      }
    };
    if (Api.instance.token != null) {
      try {
        final res = await Api.instance.get('/auth/me');
        final u = res.map['user'];
        if (u is Map<String, dynamic>) user = AppUser.fromJson(u);
      } on ApiException catch (e) {
        if (e.status == 401 || e.status == 403) await Api.instance.saveToken(null);
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    busy = true;
    notifyListeners();
    try {
      final res = await Api.instance.post('/auth/login', body: {'email': email.trim(), 'password': password});
      await _accept(res);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> register(String name, String email, String password, String phone) async {
    busy = true;
    notifyListeners();
    try {
      final body = <String, dynamic>{'name': name.trim(), 'email': email.trim(), 'password': password};
      if (phone.trim().isNotEmpty) body['phone'] = phone.trim();
      final res = await Api.instance.post('/auth/register', body: body);
      await _accept(res);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _accept(ApiResult res) async {
    final token = res.map['token'];
    final u = res.map['user'];
    if (token is! String || u is! Map<String, dynamic>) {
      throw ApiException('Login ka jawab samajh nahi aaya.');
    }
    await Api.instance.saveToken(token);
    user = AppUser.fromJson(u);
  }

  Future<void> logout() async {
    await Api.instance.saveToken(null);
    user = null;
    notifyListeners();
  }

  Future<void> updateProfile(String name, String phone) async {
    final body = <String, dynamic>{'name': name.trim()};
    body['phone'] = phone.trim();
    final res = await Api.instance.patch('/auth/me', body: body);
    final u = res.map['user'];
    if (u is Map<String, dynamic>) user = AppUser.fromJson(u);
    notifyListeners();
  }
}

class SiteState extends ChangeNotifier {
  SiteConfig config = SiteConfig.defaults();
  bool loaded = false;

  Future<void> load() async {
    try {
      final res = await Api.instance.get('/content/site');
      config = SiteConfig.fromJson(res.map);
    } catch (_) {
      // keep defaults
    }
    loaded = true;
    notifyListeners();
  }
}

class CartState extends ChangeNotifier {
  CartData cart = CartData.empty();
  bool busy = false;
  String? coupon;

  int get count => cart.itemCount;

  Future<void> refresh() async {
    try {
      final res = await Api.instance.get('/cart', query: {'coupon': coupon});
      cart = CartData.fromJson(res.map);
      if (cart.couponError != null) coupon = null;
      notifyListeners();
    } catch (_) {
      // leave the old cart on screen
    }
  }

  Future<void> add(String productId, {String? variantId, int quantity = 1}) async {
    busy = true;
    notifyListeners();
    try {
      final body = <String, dynamic>{'productId': productId, 'quantity': quantity};
      if (variantId != null && variantId.isNotEmpty) body['variantId'] = variantId;
      final res = await Api.instance.post('/cart/items', body: body, query: {'coupon': coupon});
      cart = CartData.fromJson(res.map);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> setQuantity(String itemId, int quantity) async {
    busy = true;
    notifyListeners();
    try {
      final res = quantity <= 0
          ? await Api.instance.delete('/cart/items/$itemId')
          : await Api.instance.patch('/cart/items/$itemId', body: {'quantity': quantity});
      cart = CartData.fromJson(res.map);
      if (coupon != null) await refresh();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> applyCoupon(String code) async {
    final clean = code.trim().toUpperCase();
    busy = true;
    notifyListeners();
    try {
      final res = await Api.instance.get('/cart', query: {'coupon': clean});
      final data = CartData.fromJson(res.map);
      if (data.couponError != null) {
        throw ApiException(data.couponError!);
      }
      coupon = clean;
      cart = data;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> removeCoupon() async {
    coupon = null;
    await refresh();
  }

  /// Called after login/logout so the cart of the new session is loaded.
  Future<void> reset() async {
    coupon = null;
    cart = CartData.empty();
    notifyListeners();
    await refresh();
  }

  void clearLocal() {
    coupon = null;
    cart = CartData.empty();
    notifyListeners();
  }
}

class FavouritesState extends ChangeNotifier {
  final Set<String> slugs = <String>{};
  static const _key = 'adee_favourites';

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        final list = jsonDecode(raw);
        if (list is List) slugs.addAll(list.map((e) => e.toString()));
      } catch (_) {}
    }
    notifyListeners();
  }

  bool has(String slug) => slugs.contains(slug);

  Future<void> toggle(String slug) async {
    if (!slugs.remove(slug)) slugs.add(slug);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(slugs.toList()));
  }
}

String errorText(Object e) {
  if (e is ApiException) return e.message;
  return asString(e, 'Kuch ghalat ho gaya');
}
