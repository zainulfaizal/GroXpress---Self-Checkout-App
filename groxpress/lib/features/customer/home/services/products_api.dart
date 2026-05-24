// lib/features/customer/home/services/products_api.dart
import '../../../../services/api_service.dart';
import '../models/product.dart';

// Handles product-related API requests
class ProductsApi {
  final ApiService _api;

  ProductsApi({ApiService? api}) : _api = api ?? ApiService();

  // Load products from Laravel with optional search and category filter
  Future<List<Product>> fetchProducts({String? query, String? category}) async {
    final q = (query ?? '').trim();
    final c = (category ?? '').trim();

    // Only add query parameters when needed
    final params = <String, String>{};
    if (q.isNotEmpty) params['q'] = q;
    if (c.isNotEmpty && c.toLowerCase() != 'all') params['category'] = c;

    final path = params.isEmpty
        ? '/products'
        : '/products?${Uri(queryParameters: params).query}';

    // Send GET request to Laravel products endpoint
    final res = await _api.get(path);

    final data = res['data'];

    if (data is List) {
      return data
          .whereType<Map>()
          .map((m) => Product.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }

    if (data is Map) {
      return [Product.fromJson(Map<String, dynamic>.from(data))];
    }

    return const [];
  }

  // Find a single product using barcode scan result
  Future<Product?> findByBarcode(String barcode) async {
    final b = barcode.trim();
    if (b.isEmpty) return null;

    final res = await _api.get('/products/barcode/$b');

    final dynamic data = res.containsKey('data') ? res['data'] : res;

    if (data is Map) {
      return Product.fromJson(Map<String, dynamic>.from(data));
    }

    if (data is List && data.isNotEmpty && data.first is Map) {
      return Product.fromJson(Map<String, dynamic>.from(data.first as Map));
    }

    return null;
  }
}