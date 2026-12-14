import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../config/app_env.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import 'api_client.dart';

/// Excepción lanzada cuando el usuario cierra o cancela Stripe PaymentSheet.
class PaymentCancelledException implements Exception {
  final String message;

  const PaymentCancelledException([
    this.message = 'El pago fue cancelado por el usuario.',
  ]);

  @override
  String toString() => message;
}

/// Servicio que coordina el flujo completo de pago con Stripe (modo Test)
/// y la confirmación transaccional de la orden en Spring Boot.
class CheckoutService {
  final ApiClient _apiClient;

  CheckoutService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  Future<PaymentIntentData> createPaymentIntent(List<CartItem> items) async {
    final payload = {'items': items.map((item) => item.toApiJson()).toList()};
    final data = await _apiClient.post('/payments/create-intent', body: payload);
    return PaymentIntentData.fromJson(data as Map<String, dynamic>);
  }

  Future<void> presentPaymentSheet({
    required String clientSecret,
    String merchantDisplayName = 'Market App',
  }) async {
    if (!AppEnv.isStripeConfigured) {
      throw Exception(
        'Stripe no está configurado. Agrega STRIPE_PUBLISHABLE_KEY (pk_test_...) en el archivo .env.',
      );
    }

    try {
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: merchantDisplayName,
          style: ThemeMode.system,
        ),
      );
      await Stripe.instance.presentPaymentSheet();
    } on StripeException catch (e) {
      if (e.error.code == FailureCode.Canceled) {
        throw const PaymentCancelledException();
      }
      throw Exception(
        e.error.localizedMessage ??
            'No fue posible completar el pago con la tarjeta en Stripe.',
      );
    }
  }

  Future<OrderModel> confirmOrder({
    required String paymentIntentId,
    required List<CartItem> items,
  }) async {
    final payload = {
      'paymentIntentId': paymentIntentId,
      'items': items.map((item) => item.toApiJson()).toList(),
    };
    final data = await _apiClient.post('/orders/confirm', body: payload);
    return OrderModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<OrderModel>> getMyOrders() async {
    final data = await _apiClient.get('/orders/my-orders');
    final list = data as List<dynamic>;
    return list
        .map((item) => OrderModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
