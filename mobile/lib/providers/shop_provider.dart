import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';
import '../services/api_service.dart';

class CartQuote {
  final int subtotal, discount, delivery;
  const CartQuote(this.subtotal, this.discount, this.delivery);
  int get total => subtotal - discount + delivery;
  static CartQuote calculate(
    int subtotal, {
    String coupon = '',
    bool express = false,
  }) {
    final discount = coupon == 'WELCOME10' && subtotal >= 50000
        ? (subtotal * .1).round().clamp(0, 15000)
        : 0;
    return CartQuote(
      subtotal,
      discount,
      express ? 10000 : (subtotal >= 100000 || subtotal == 0 ? 0 : 6000),
    );
  }
}

class ShopProvider extends ChangeNotifier {
  final SharedPreferences prefs;
  final ApiService api;
  Map<String, int> cart = {};
  Set<String> wishlist = {};
  List<String> recent = [];
  String coupon = '';
  String _scope = 'guest';
  bool _signedIn = false;
  String? syncError;
  ShopProvider(this.prefs, this.api);
  int get count => cart.values.fold(0, (a, b) => a + b);
  void setUser(String? id) {
    final next = id?.toString() ?? 'guest';
    if (next == _scope && cart.isNotEmpty) return;
    _scope = next;
    _signedIn = id != null;
    coupon = '';
    try {
      cart = Map<String, int>.from(
        jsonDecode(prefs.getString('cart_$_scope') ?? '{}'),
      );
      wishlist = (prefs.getStringList('wishlist_$_scope') ?? []).toSet();
      recent = prefs.getStringList('recent_$_scope') ?? [];
    } catch (_) {
      cart = {};
      wishlist = {};
      recent = [];
    }
    notifyListeners();
    if (_signedIn) {
      syncWishlist();
    }
  }

  Future<void> syncWishlist() async {
    final scope = _scope;
    try {
      final values = await api.request('wishlist/') as List;
      if (scope != _scope) return;
      wishlist = values.cast<String>().toSet();
      syncError = null;
      _persist();
      notifyListeners();
    } catch (e) {
      if (scope != _scope) return;
      syncError = e.toString();
      notifyListeners();
    }
  }

  void _persist() {
    prefs.setString('cart_$_scope', jsonEncode(cart));
    prefs.setStringList('wishlist_$_scope', wishlist.toList());
    prefs.setStringList('recent_$_scope', recent);
  }

  void add(Product p, [int quantity = 1]) {
    if (p.stock <= 0) throw const ApiException('This product is out of stock.');
    final next = (cart[p.id] ?? 0) + quantity;
    if (next > p.stock || next > 99) {
      throw const ApiException('The requested quantity is unavailable.');
    }
    cart[p.id] = next;
    _persist();
    notifyListeners();
  }

  void quantity(Product p, int value) {
    if (value < 1) {
      cart.remove(p.id);
    } else {
      if (value > p.stock || value > 99) {
        throw const ApiException('Maximum available quantity reached.');
      }
      cart[p.id] = value;
    }
    _persist();
    notifyListeners();
  }

  Future<void> toggleWish(String id) async {
    final exists = wishlist.contains(id);
    if (_signedIn) {
      await api.request(
        'wishlist/',
        method: exists ? 'DELETE' : 'POST',
        body: {'product_id': id},
      );
    }
    if (exists) {
      wishlist.remove(id);
    } else {
      wishlist.add(id);
    }
    _persist();
    notifyListeners();
  }

  void viewed(String id) {
    recent.remove(id);
    recent.insert(0, id);
    recent = recent.take(10).toList();
    _persist();
    Future.microtask(notifyListeners);
  }

  CartQuote quote(List<Product> products, {bool express = false}) =>
      CartQuote.calculate(
        products.fold(0, (sum, p) => sum + p.salePrice * (cart[p.id] ?? 0)),
        coupon: coupon,
        express: express,
      );
  void applyCoupon(String value, List<Product> products) {
    value = value.trim().toUpperCase();
    if (value.isNotEmpty && value != 'WELCOME10') {
      throw const ApiException('Try WELCOME10 for 10% off your first order.');
    }
    if (value.isNotEmpty && quote(products).subtotal < 50000) {
      throw const ApiException('Spend at least ৳500 to use this coupon.');
    }
    coupon = value;
    notifyListeners();
  }

  void clearCart() {
    cart = {};
    coupon = '';
    _persist();
    notifyListeners();
  }

  void remove(String id) {
    cart.remove(id);
    _persist();
    notifyListeners();
  }
}
