import 'package:flutter/foundation.dart' hide Category;

import '../models/category.dart';
import '../models/product.dart';
import '../services/api_client.dart';
import '../services/product_service.dart';

/// Provider para gestionar el catálogo, categorías y operaciones CRUD de productos.
class ProductProvider extends ChangeNotifier {
  final ProductService _productService;

  List<Product> _products = [];
  List<Category> _categories = [];
  int? _selectedCategoryId;
  bool _isLoading = false;
  String? _errorMessage;

  ProductProvider({ProductService? productService})
    : _productService = productService ?? ProductService();

  List<Product> get products => List.unmodifiable(_products);
  List<Category> get categories => List.unmodifiable(_categories);
  int? get selectedCategoryId => _selectedCategoryId;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<Product> get filteredProducts {
    if (_selectedCategoryId == null) {
      return _products;
    }
    return _products
        .where((p) => p.categoryId == _selectedCategoryId)
        .toList();
  }

  Future<void> loadInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _productService.getCategories(),
        _productService.getProducts(),
      ]);
      _categories = results[0] as List<Category>;
      _products = results[1] as List<Product>;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'No se pudo cargar el catálogo de productos.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshProducts() async {
    try {
      _products = await _productService.getProducts();
      _errorMessage = null;
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
    }
  }

  void selectCategory(int? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  Future<bool> createProduct(Product product) async {
    _errorMessage = null;
    try {
      final created = await _productService.createProduct(product);
      _products = [created, ..._products];
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo crear el producto.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProduct(int productId, Product product) async {
    _errorMessage = null;
    try {
      final updated = await _productService.updateProduct(productId, product);
      _products = _products
          .map((item) => item.productId == productId ? updated : item)
          .toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo actualizar el producto.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProduct(int productId) async {
    _errorMessage = null;
    try {
      await _productService.deleteProduct(productId);
      _products = _products
          .where((item) => item.productId != productId)
          .toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el producto.';
      notifyListeners();
      return false;
    }
  }

  void clear() {
    _products = [];
    _categories = [];
    _selectedCategoryId = null;
    _errorMessage = null;
    notifyListeners();
  }
}
