import 'package:flutter/foundation.dart';

import 'package:groxpress/features/customer/home/models/product.dart';
import 'package:groxpress/services/api_service.dart' show CartItem;

/// In-memory cart state.
/// This stores products selected by the customer before checkout.
class CartStore extends ValueNotifier<CartState> {
  CartStore._() : super(const CartState(items: []));

  static final CartStore instance = CartStore._();

  /// Adds product into cart.
  /// If the product already exists, only the quantity is increased.
  void addProduct(Product p) {
    final current = List<CartItem>.from(value.items);
    final idx = current.indexWhere((x) => x.productId == p.id);

    if (idx >= 0) {
      final existing = current[idx];
      current[idx] = CartItem(
        productId: existing.productId,
        name: existing.name,
        barcode: existing.barcode,
        price: existing.price,
        qty: existing.qty + 1,
        imageUrl: existing.imageUrl,
      );
    } else {
      current.add(
        CartItem(
          productId: p.id,
          name: p.name,
          barcode: p.barcode,
          price: p.price,
          qty: 1,
          imageUrl: p.imageUrl,
        ),
      );
    }

    value = CartState(items: current);
  }

  /// Increases quantity of a selected cart item.
  void increment(int productId) {
    final current = List<CartItem>.from(value.items);
    final idx = current.indexWhere((x) => x.productId == productId);
    if (idx < 0) return;

    final existing = current[idx];
    current[idx] = CartItem(
      productId: existing.productId,
      name: existing.name,
      barcode: existing.barcode,
      price: existing.price,
      qty: existing.qty + 1,
      imageUrl: existing.imageUrl,
    );

    value = CartState(items: current);
  }

  /// Decreases quantity.
  /// If quantity reaches zero, the product is removed from cart.
  void decrement(int productId) {
    final current = List<CartItem>.from(value.items);
    final idx = current.indexWhere((x) => x.productId == productId);
    if (idx < 0) return;

    final existing = current[idx];
    final nextQty = existing.qty - 1;

    if (nextQty <= 0) {
      current.removeAt(idx);
    } else {
      current[idx] = CartItem(
        productId: existing.productId,
        name: existing.name,
        barcode: existing.barcode,
        price: existing.price,
        qty: nextQty,
        imageUrl: existing.imageUrl,
      );
    }

    value = CartState(items: current);
  }

  /// Removes one product from cart completely.
  void remove(int productId) {
    final current = List<CartItem>.from(value.items);
    current.removeWhere((x) => x.productId == productId);
    value = CartState(items: current);
  }

  /// Clears all items from the cart.
  /// Used after checkout is completed.
  void clear() {
    value = const CartState(items: []);
  }
}


/// CartState holds the current list of cart items.
/// This is separated from CartStore so the UI can easily read:
/// - items
/// - subtotal / total
/// - whether the cart is empty
class CartState {
  final List<CartItem> items;

  const CartState({
    required this.items,
  });

  double get total {
    double sum = 0.0;
    for (final i in items) {
      sum += (i.price * i.qty);
    }
    return sum;
  }
}
