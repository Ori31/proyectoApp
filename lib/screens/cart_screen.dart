import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';
import '../services/api_client.dart';
import '../services/checkout_service.dart';
import '../widgets/cart_item_tile.dart';
import 'orders_screen.dart';

/// Pantalla del carrito de compras con ajuste de cantidades, validación de stock
/// y pago completo con Stripe PaymentSheet (modo Test).
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final CheckoutService _checkoutService = CheckoutService();

  bool _isProcessing = false;
  String? _statusMessage;

  Future<void> _onCheckout() async {
    final cartProvider = context.read<CartProvider>();
    final productProvider = context.read<ProductProvider>();
    final itemsSnapshot = cartProvider.items.toList();

    if (itemsSnapshot.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _statusMessage = 'Validando stock y creando PaymentIntent en servidor...';
    });

    try {
      // 1. Crear PaymentIntent en Spring Boot (el total se calcula en el servidor)
      final paymentIntent = await _checkoutService.createPaymentIntent(
        itemsSnapshot,
      );

      if (!mounted) return;
      setState(() {
        _statusMessage = 'Abriendo pasarela Stripe (modo Test)...';
      });

      // 2. Presentar Stripe PaymentSheet en el dispositivo móvil
      await _checkoutService.presentPaymentSheet(
        clientSecret: paymentIntent.clientSecret,
      );

      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Confirmando orden y descontando stock en PostgreSQL...';
      });

      // 3. Confirmar orden en Spring Boot (@Transactional + descuento real de stock)
      final order = await _checkoutService.confirmOrder(
        paymentIntentId: paymentIntent.paymentIntentId,
        items: itemsSnapshot,
      );

      if (!mounted) return;
      cartProvider.clear();
      await productProvider.refreshProducts();

      if (!mounted) return;
      await _showOrderConfirmedDialog(order);
    } on PaymentCancelledException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } on ApiException catch (e) {
      if (!mounted) return;
      _showError(e.message);
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });
      }
    }
  }

  Future<void> _showOrderConfirmedDialog(OrderModel order) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.check_circle_outline,
          color: Colors.green,
          size: 48,
        ),
        title: const Text('¡Compra confirmada!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Orden #${order.orderId} registrada y pagada.'),
            const SizedBox(height: 8),
            Text('Total: \$${order.total.toStringAsFixed(2)}'),
            Text('Estado: ${order.status}'),
            const SizedBox(height: 6),
            Text(
              'Referencia Stripe:\n${order.stripePaymentIntentId}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Seguir comprando'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const OrdersScreen()),
              );
            },
            child: const Text('Ver mis órdenes'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final items = cartProvider.items;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Carrito de compras'),
        actions: [
          if (items.isNotEmpty && !_isProcessing)
            IconButton(
              tooltip: 'Vaciar carrito',
              onPressed: () => cartProvider.clear(),
              icon: const Icon(Icons.remove_shopping_cart_outlined),
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: 64,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    const Text('Tu carrito está vacío.'),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Explorar catálogo'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: items.length,
                    itemBuilder: (_, index) {
                      final item = items[index];
                      final productId = item.product.productId!;
                      return CartItemTile(
                        item: item,
                        onIncrement: () {
                          final warning = cartProvider.incrementQuantity(
                            productId,
                          );
                          if (warning != null) {
                            _showError(warning);
                          }
                        },
                        onDecrement: () =>
                            cartProvider.decrementQuantity(productId),
                        onRemove: () => cartProvider.removeProduct(productId),
                      );
                    },
                  ),
                ),
                _CheckoutFooter(
                  cartProvider: cartProvider,
                  isProcessing: _isProcessing,
                  statusMessage: _statusMessage,
                  onCheckout: _onCheckout,
                ),
              ],
            ),
    );
  }
}

class _CheckoutFooter extends StatelessWidget {
  final CartProvider cartProvider;
  final bool isProcessing;
  final String? statusMessage;
  final VoidCallback onCheckout;

  const _CheckoutFooter({
    required this.cartProvider,
    required this.isProcessing,
    required this.statusMessage,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Tarjeta prueba Stripe: 4242 4242 4242 4242 · Fecha futura · CVC cualquiera',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total (${cartProvider.totalUnits} artículos):',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '\$${cartProvider.totalAmount.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
            if (statusMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                statusMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: isProcessing ? null : onCheckout,
                icon: isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.credit_card_rounded),
                label: Text(
                  isProcessing
                      ? 'Procesando pago...'
                      : 'Pagar con Stripe (Modo Test)',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
