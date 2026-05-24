import 'package:flutter/material.dart';
import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/services/api_config.dart';

import '../models/product.dart';
import '../services/products_api.dart';
import '../../cart/services/cart_store.dart';
import '../../favourites/services/favourites_api.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // API helpers for products and favourites
  final ProductsApi _api = ProductsApi();
  final FavouritesApi _favApi = FavouritesApi();
  final TextEditingController _search = TextEditingController();

  // Product categories used by the horizontal filter
  static const List<String> _categories = <String>[
    'All',
    'Beverages',
    'Snacks',
    'Dairy',
    'Frozen',
    'Bakery',
    'Fruits',
    'Vegetables',
    'Household',
    'Personal Care',
    'Others',
  ];
  String _selectedCategory = 'All';

  Future<List<Product>>? _future;
  Set<int> _favIds = <int>{};

  @override
  void initState() {
    super.initState();

    // Load products and favourite status when Home opens
    _future = _api.fetchProducts(category: _selectedCategory);
    _loadFavIds();
  }

  Future<void> _loadFavIds() async {
  try {
    // Get favourite product IDs for heart icon display
    final ids = await _favApi.favouriteIds();
    if (!mounted) return;
    setState(() {
      _favIds = ids;
    });
  } catch (_) {
    // Keep the home page usable even if favourites fail to load.
  }
}

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload({String? query}) {
    // Reload products based on search text and category
    setState(() {
      _future = _api.fetchProducts(
        query: query ?? _search.text,
        category: _selectedCategory,
      );
    });
  }

  void _setCategory(String cat) {
    // Change category and request filtered products from Laravel
    setState(() {
      _selectedCategory = cat;
      _future = _api.fetchProducts(
        query: _search.text,
        category: _selectedCategory,
      );
    });
  }

  Future<void> _toggleFav(Product p) async {
    final wasFav = _favIds.contains(p.id);

    // Update UI first so the app feels faster

    setState(() {
      if (wasFav) {
        _favIds.remove(p.id);
      } else {
        _favIds.add(p.id);
      }
    });

    try {
      // Save favourite change to Laravel
      final nowFav = await _favApi.toggleByProductId(p.id);

      if (!mounted) return;

      setState(() {
        if (nowFav) {
          _favIds.add(p.id);
        } else {
          _favIds.remove(p.id);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nowFav ? 'Added to favourites: ${p.name}' : 'Removed from favourites: ${p.name}',
          ),
          duration: const Duration(milliseconds: 900),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      // Revert UI if backend update fails

      setState(() {
        if (wasFav) {
          _favIds.add(p.id);
        } else {
          _favIds.remove(p.id);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update favourite: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.bg,

      appBar: AppBar(
      title: const Text('GroXpress'),
      centerTitle: true,
    ),

      body: ListView(
        // Extra bottom padding prevents content from hiding behind bottom navigation
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset + 88),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.22)),
                  ),
                  child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Shop faster with self-checkout.\nSearch by name/category and add to cart.',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, height: 1.25),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Search products using backend query
          TextField(
            controller: _search,
            onSubmitted: (v) => _reload(query: v),
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _search.clear();
                  _reload(query: '');
                },
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Filter products by category from backend
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final cat = _categories[i];
                final selected = cat == _selectedCategory;

                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => _setCategory(cat),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        color: selected ? Colors.white : AppColors.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 14),

          const Text('Products', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 10),

          FutureBuilder<List<Product>>(
            // Display loading, error, empty, or product list based on API result
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) return const _LoadingList();
              if (snap.hasError) {
                return _ErrorCard(
                  message: snap.error.toString(),
                  onRetry: () => _reload(query: _search.text),
                );
              }

              final items = snap.data ?? [];
              if (items.isEmpty) return _EmptyCard(onRefresh: () => _reload(query: _search.text));

              return Column(
                children: items
                    .map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ProductCard(
                            product: p,
                            isFavourited: _favIds.contains(p.id),
                            onToggleFav: () => _toggleFav(p),
                          ),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

// Card used to display one product on the Home page
class _ProductCard extends StatelessWidget {
  final Product product;
  final bool isFavourited;
  final VoidCallback onToggleFav;

  const _ProductCard({
    required this.product,
    required this.isFavourited,
    required this.onToggleFav,
  });

  @override
  Widget build(BuildContext context) {
    final stockText = product.stock > 0 ? 'Stock: ${product.stock}' : 'Out of stock';
    final stockColor = product.stock > 0 ? AppColors.subtext : AppColors.danger;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _ProductThumb(imageUrl: product.imageUrl),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                      ),
                    ),
                    IconButton(
                      onPressed: onToggleFav,
                      icon: Icon(
                        isFavourited ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: isFavourited ? Colors.redAccent : AppColors.subtext,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${product.category ?? 'General'}  •  ${product.barcode}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'RM ${product.price.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      stockText,
                      style: TextStyle(color: stockColor, fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          InkWell(
            // Add product into local cart store
            borderRadius: BorderRadius.circular(14),
            onTap: product.stock <= 0
                ? null
                : () {
                    CartStore.instance.addProduct(product);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Added to cart: ${product.name}')),
                    );
                  },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFE9F7EF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text('Add', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
}

// Displays product image using the URL resolved by ApiConfig
class _ProductThumb extends StatelessWidget {
  final String? imageUrl;

  const _ProductThumb({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    // Convert relative image path into full backend URL
    final resolvedUrl = ApiConfig.resolveImageUrl(imageUrl);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFFE9F7EF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: resolvedUrl.isEmpty
            ? const Icon(
                Icons.shopping_bag_outlined,
                color: AppColors.primary,
              )
            : Image.network(
                resolvedUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.primary,
                ),
              ),
      ),
    );
  }
}

// Simple placeholder shown while products are loading
class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        5,
        (i) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            height: 86,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
          ),
        ),
      ),
    );
  }
}

// Error card shown when product API request fails
class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Failed to load products', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(message, style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          )
        ],
      ),
    );
  }
}

// Empty state shown when no products match the search/filter
class _EmptyCard extends StatelessWidget {
  final VoidCallback onRefresh;
  const _EmptyCard({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('No products found', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text(
            'Try searching a different keyword or change category.',
            style: TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onRefresh,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Refresh', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
}