import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';
import 'login_screen.dart';
import 'orders_screen.dart';
import 'product_form_screen.dart';

/// Pantalla principal del catálogo de productos con filtro por categorías,
/// carrito con validación de stock, historial de órdenes, cierre de sesión y CRUD.
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      if (authProvider.currentUser == null) {
        authProvider.syncCurrentSession();
      }
      _reloadCatalog();
    });
  }

  Future<void> _reloadCatalog() async {
    final productProvider = context.read<ProductProvider>();
    final cartProvider = context.read<CartProvider>();
    await productProvider.loadInitialData();
    if (!mounted) return;
    if (productProvider.errorMessage == null) {
      cartProvider.syncStockWithCatalog(productProvider.products);
    }
  }

  Future<void> _openProductForm({Product? product}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)),
    );

    if (saved == true && mounted) {
      final productProvider = context.read<ProductProvider>();
      context.read<CartProvider>().syncStockWithCatalog(
        productProvider.products,
      );
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              product == null
                  ? 'Producto creado correctamente.'
                  : 'Producto actualizado correctamente.',
            ),
          ),
        );
    }
  }

  void _addToCart(Product product) {
    final cartProvider = context.read<CartProvider>();
    final warning = cartProvider.addProduct(product);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(warning ?? '"${product.name}" agregado al carrito.'),
          backgroundColor: warning != null
              ? Theme.of(context).colorScheme.error
              : null,
          action: warning == null
              ? SnackBarAction(
                  label: 'Ver carrito',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CartScreen()),
                    );
                  },
                )
              : null,
        ),
      );
  }

  Future<void> _confirmDelete(Product product) async {
    if (product.productId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text(
          '¿Deseas eliminar "${product.name}"? Si ya tiene órdenes previas se desactivará del catálogo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final provider = context.read<ProductProvider>();
    final ok = await provider.deleteProduct(product.productId!);
    if (!mounted) return;

    if (ok) {
      context.read<CartProvider>().removeProduct(product.productId!);
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Producto eliminado.'
                : (provider.errorMessage ?? 'No se pudo eliminar el producto.'),
          ),
        ),
      );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Seguro que deseas salir de tu cuenta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    context.read<CartProvider>().clear();
    context.read<ProductProvider>().clear();
    await context.read<AuthProvider>().logout();
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final productProvider = context.watch<ProductProvider>();
    final cartUnits = context.watch<CartProvider>().totalUnits;
    final userLabel =
        authProvider.currentUser?.name ?? authProvider.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Catálogo'),
            if (userLabel.isNotEmpty)
              Text(userLabel, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Mis órdenes',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OrdersScreen()),
              );
            },
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          IconButton(
            tooltip: 'Carrito de compras',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
            },
            icon: Badge(
              isLabelVisible: cartUnits > 0,
              label: Text('$cartUnits'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductForm(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo producto'),
      ),
      body: Column(
        children: [
          if (productProvider.categories.isNotEmpty)
            _CategoryFilterBar(productProvider: productProvider),
          Expanded(child: _buildBody(productProvider)),
        ],
      ),
    );
  }

  Widget _buildBody(ProductProvider productProvider) {
    if (productProvider.isLoading && productProvider.products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (productProvider.errorMessage != null &&
        productProvider.products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text(
                productProvider.errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _reloadCatalog,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    final items = productProvider.filteredProducts;
    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _reloadCatalog,
        child: ListView(
          children: const [
            SizedBox(height: 140),
            Center(
              child: Text('No hay productos registrados en esta categoría.'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _reloadCatalog,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        itemCount: items.length,
        itemBuilder: (_, index) {
          final product = items[index];
          return ProductCard(
            product: product,
            onEdit: () => _openProductForm(product: product),
            onDelete: () => _confirmDelete(product),
            onAddToCart: () => _addToCart(product),
          );
        },
      ),
    );
  }
}

class _CategoryFilterBar extends StatelessWidget {
  final ProductProvider productProvider;

  const _CategoryFilterBar({required this.productProvider});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Todas'),
              selected: productProvider.selectedCategoryId == null,
              onSelected: (_) => productProvider.selectCategory(null),
            ),
          ),
          ...productProvider.categories.map(
            (cat) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(cat.category),
                selected: productProvider.selectedCategoryId == cat.categoryId,
                onSelected: (_) =>
                    productProvider.selectCategory(cat.categoryId),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
