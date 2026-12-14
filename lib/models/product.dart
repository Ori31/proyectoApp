import 'category.dart';

/// Modelo de producto conectado con Spring Boot (`Product` / `ProductRequest`).
class Product {
  final int? productId;
  final String name;
  final String? description;
  final int categoryId;
  final String? barcode;
  final double price;
  final int stock;
  final String? imageUrl;
  final bool active;
  final Category? category;

  const Product({
    this.productId,
    required this.name,
    this.description,
    required this.categoryId,
    this.barcode,
    required this.price,
    required this.stock,
    this.imageUrl,
    this.active = true,
    this.category,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      productId: (json['productId'] as num?)?.toInt(),
      name: (json['name'] ?? '') as String,
      description: json['description'] as String?,
      categoryId: (json['categoryId'] as num).toInt(),
      barcode: json['barcode'] as String?,
      price: (json['price'] as num).toDouble(),
      stock: (json['stock'] as num).toInt(),
      imageUrl: json['imageUrl'] as String?,
      active: (json['active'] as bool?) ?? true,
      category: json['category'] is Map<String, dynamic>
          ? Category.fromJson(json['category'] as Map<String, dynamic>)
          : null,
    );
  }

  /// Convierte el producto al formato exacto que espera `ProductRequest` en Spring Boot.
  Map<String, dynamic> toRequestJson() {
    return {
      'name': name,
      'description': description,
      'categoryId': categoryId,
      'barcode': barcode,
      'price': price,
      'stock': stock,
      'imageUrl': imageUrl,
      'active': active,
    };
  }
}
