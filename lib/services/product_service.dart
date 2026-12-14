import '../models/category.dart';
import '../models/product.dart';
import 'api_client.dart';

/// Servicio para consumir el CRUD de productos y categorías en Spring Boot.
class ProductService {
  final ApiClient _apiClient;

  ProductService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<Product>> getProducts() async {
    final data = await _apiClient.get('/products');
    final list = data as List<dynamic>;
    return list
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<Category>> getCategories() async {
    final data = await _apiClient.get('/categories');
    final list = data as List<dynamic>;
    return list
        .map((item) => Category.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Product> createProduct(Product product) async {
    final data = await _apiClient.post(
      '/products',
      body: product.toRequestJson(),
    );
    return Product.fromJson(data as Map<String, dynamic>);
  }

  Future<Product> updateProduct(int productId, Product product) async {
    final data = await _apiClient.put(
      '/products/$productId',
      body: product.toRequestJson(),
    );
    return Product.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteProduct(int productId) {
    return _apiClient.delete('/products/$productId');
  }
}
