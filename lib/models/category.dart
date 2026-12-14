/// Modelo de categoría devuelto por `GET /categories` de Spring Boot.
class Category {
  final int categoryId;
  final String category;
  final bool active;

  const Category({
    required this.categoryId,
    required this.category,
    this.active = true,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      categoryId: (json['categoryId'] as num).toInt(),
      category: (json['category'] ?? '') as String,
      active: (json['active'] as bool?) ?? true,
    );
  }
}
