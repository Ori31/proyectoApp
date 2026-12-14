import '../models/product.dart';

/// Elemento agregado al carrito de compras con su cantidad solicitada.
class CartItem {
  final Product product;
  final int quantity;

  const CartItem({required this.product, required this.quantity});

  double get subtotal => product.price * quantity;

  CartItem copyWith({Product? product, int? quantity}) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }

  /// Formato exacto que esperan `/payments/create-intent` y `/orders/confirm`.
  Map<String, dynamic> toApiJson() {
    return {'productId': product.productId, 'quantity': quantity};
  }
}
