// lib/features/customer/home/models/product.dart
// Product model used by Home, Cart, Favourites, and Scan screens
class Product {
  final int id;
  final String name;
  final String barcode;
  final String? category;
  final String? imageUrl;
  final double price;
  final int stock;
  final bool isActive;

  const Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.category,
    required this.imageUrl,
    required this.price,
    required this.stock,
    required this.isActive,
  });

  // Convert product JSON from Laravel into a Dart object
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: _asInt(json['id']),
      name: (json['name'] ?? '').toString(),
      barcode: (json['barcode'] ?? '').toString(),
      category: json['category']?.toString(),
      imageUrl: json['image_url']?.toString(),
      price: _asDouble(json['price']),
      stock: _asInt(json['stock']),
      isActive: _asBool(json['is_active']),
    );
  }

  // Safely convert different backend values into int
  static int _asInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  // Safely convert backend values into double
  static double _asDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  // Safely convert backend active status into bool
  static bool _asBool(dynamic v) {
    if (v == null) return false;
    if (v is bool) return v;
    if (v is int) return v == 1;
    final s = v.toString().toLowerCase().trim();
    return s == '1' || s == 'true' || s == 'yes';
  }
}