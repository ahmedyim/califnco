import 'package:flutter/foundation.dart';

import '../data/models/product.dart';

class CartItem {
  CartItem(this.product, {required this.unitPrice, this.quantity = 1});

  final Product product;

  /// Price per unit when the item was added: retail for customers, wholesale for dealers.
  final int unitPrice;

  int quantity;

  int get lineTotal => unitPrice * quantity;
}

class CartService extends ChangeNotifier {
  CartService._();

  static final CartService instance = CartService._();

  /// Set by the app shell. True for dealers: wholesale prices and bulk discount.
  bool dealerMode = false;

  static const int bulkThreshold = 10;
  static const double bulkDiscountRate = 0.05;

  final Map<String, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList();

  int get count => _items.values.fold(0, (sum, i) => sum + i.quantity);

  int get subtotal => _items.values.fold(0, (sum, i) => sum + i.lineTotal);

  bool get bulkDiscountApplies => dealerMode && count >= bulkThreshold;

  int get discount =>
      bulkDiscountApplies ? (subtotal * bulkDiscountRate).round() : 0;

  int get total => subtotal - discount;

  int quantityOf(String productId) => _items[productId]?.quantity ?? 0;

  void add(Product product) {
    final existing = _items[product.id];
    if (existing != null) {
      existing.quantity++;
    } else {
      _items[product.id] = CartItem(
        product,
        unitPrice: dealerMode ? product.wholesalePrice : product.price,
      );
    }
    notifyListeners();
  }

  /// Setting quantity to 0 or less removes the item.
  void setQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      _items.remove(productId);
    } else {
      _items[productId]?.quantity = quantity;
    }
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
