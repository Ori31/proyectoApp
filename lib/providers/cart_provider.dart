import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';
import '../models/product.dart';

/// Provider reactivo para el carrito de compras con validación estricta de stock.
class CartProvider extends ChangeNotifier {
  final Map<int, CartItem> _items = {};

  List<CartItem> get items => List.unmodifiable(_items.values);
  bool get isEmpty => _items.isEmpty;

  int get totalUnits =>
      _items.values.fold(0, (sum, item) => sum + item.quantity);

  double get totalAmount =>
      _items.values.fold(0.0, (sum, item) => sum + item.subtotal);

  int quantityFor(int productId) => _items[productId]?.quantity ?? 0;

  /// Agrega una unidad del producto validando que no supere el stock disponible.
  /// Devuelve `null` si tuvo éxito o un mensaje legible si se excede el stock.
  String? addProduct(Product product) {
    final productId = product.productId;
    if (productId == null) {
      return 'El producto no tiene un identificador válido.';
    }
    if (product.stock <= 0) {
      return 'El producto "${product.name}" está agotado.';
    }

    final currentQty = quantityFor(productId);
    if (currentQty + 1 > product.stock) {
      return 'Stock máximo alcanzado (${product.stock}) para "${product.name}".';
    }

    _items[productId] = CartItem(product: product, quantity: currentQty + 1);
    notifyListeners();
    return null;
  }

  /// Incrementa en 1 la cantidad del producto validando el límite de stock.
  String? incrementQuantity(int productId) {
    final existing = _items[productId];
    if (existing == null) return null;

    if (existing.quantity + 1 > existing.product.stock) {
      return 'Solo hay ${existing.product.stock} unidades disponibles de "${existing.product.name}".';
    }

    _items[productId] = existing.copyWith(quantity: existing.quantity + 1);
    notifyListeners();
    return null;
  }

  void decrementQuantity(int productId) {
    final existing = _items[productId];
    if (existing == null) return;

    if (existing.quantity > 1) {
      _items[productId] = existing.copyWith(quantity: existing.quantity - 1);
    } else {
      _items.remove(productId);
    }
    notifyListeners();
  }

  void removeProduct(int productId) {
    if (_items.remove(productId) != null) {
      notifyListeners();
    }
  }

  /// Sincroniza el carrito con el stock y precios más recientes tras recargar el catálogo.
  void syncStockWithCatalog(List<Product> latestProducts) {
    if (_items.isEmpty) return;

    final byId = <int, Product>{
      for (final product in latestProducts)
        if (product.productId != null) product.productId!: product,
    };

    var changed = false;
    final keys = _items.keys.toList();
    for (final productId in keys) {
      final latest = byId[productId];
      if (latest == null || !latest.active || latest.stock <= 0) {
        _items.remove(productId);
        changed = true;
        continue;
      }

      final current = _items[productId]!;
      final clampedQty = current.quantity > latest.stock
          ? latest.stock
          : current.quantity;
      _items[productId] = CartItem(product: latest, quantity: clampedQty);
      changed = true;
    }

    if (changed) {
      notifyListeners();
    }
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}
