// lib/features/customer/favourites/services/favourites_api.dart
import '../../../../services/api_service.dart';
import '../../home/models/product.dart';

// Handles favourite product API requests
class FavouritesApi {
  final ApiService _api;
  FavouritesApi({ApiService? api}) : _api = api ?? ApiService();

  // Get all favourite products for the logged-in customer
  Future<List<Product>> list() async {
    final res = await _api.get('/favourites', auth: true);
    final dynamic data = res['data'];

    if (data is List) {
      return data
          .whereType<Map>()
          .map((m) => Product.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }
    return const [];
  }

  // Get only favourite product IDs for quick checking
  Future<Set<int>> favouriteIds() async {
    final items = await list();
    return items.map((e) => e.id).toSet();
  }

  // Add or remove a product from favourites.
  // Returns true if now favourited, false if removed.
  Future<bool> toggleByProductId(int productId) async {
    final res = await _api.post('/favourites/toggle', {'product_id': productId}, auth: true);
    return (res['favourited'] == true);
  }
}