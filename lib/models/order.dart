/// Respuesta del servidor al crear un PaymentIntent en Stripe (modo Test).
class PaymentIntentData {
  final String clientSecret;
  final String paymentIntentId;
  final double totalAmount;
  final int amountInCents;
  final String currency;

  const PaymentIntentData({
    required this.clientSecret,
    required this.paymentIntentId,
    required this.totalAmount,
    required this.amountInCents,
    required this.currency,
  });

  factory PaymentIntentData.fromJson(Map<String, dynamic> json) {
    return PaymentIntentData(
      clientSecret: (json['clientSecret'] ?? '') as String,
      paymentIntentId: (json['paymentIntentId'] ?? '') as String,
      totalAmount: (json['totalAmount'] as num).toDouble(),
      amountInCents: (json['amountInCents'] as num).toInt(),
      currency: (json['currency'] ?? 'mxn') as String,
    );
  }
}

/// Detalle de producto dentro de una orden registrada en PostgreSQL.
class OrderItemModel {
  final int productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  const OrderItemModel({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      productId: (json['productId'] as num).toInt(),
      productName: (json['productName'] ?? '') as String,
      quantity: (json['quantity'] as num).toInt(),
      unitPrice: (json['unitPrice'] as num).toDouble(),
      subtotal: (json['subtotal'] as num).toDouble(),
    );
  }
}

/// Orden de compra confirmada tras el pago exitoso en Stripe.
class OrderModel {
  final int orderId;
  final double total;
  final String status;
  final String stripePaymentIntentId;
  final DateTime? createdAt;
  final List<OrderItemModel> items;

  const OrderModel({
    required this.orderId,
    required this.total,
    required this.status,
    required this.stripePaymentIntentId,
    required this.createdAt,
    required this.items,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    return OrderModel(
      orderId: (json['orderId'] as num).toInt(),
      total: (json['total'] as num).toDouble(),
      status: (json['status'] ?? '') as String,
      stripePaymentIntentId: (json['stripePaymentIntentId'] ?? '') as String,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      items: rawItems
          .map((item) => OrderItemModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
