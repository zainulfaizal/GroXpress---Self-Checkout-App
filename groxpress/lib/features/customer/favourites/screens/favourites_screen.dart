import 'package:flutter/material.dart';

import '../../../../core/layout/gx_shell_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../services/api_config.dart';
import '../../cart/services/cart_store.dart';
import '../../home/models/product.dart';
import '../services/favourites_api.dart';

// Shows products saved by the customer as favourites
class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FavouritesApi _api = FavouritesApi();

  List<Product> _all = const [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();

    // Load favourite products when screen opens
    _load();
  }

  Future<void> _load() async {
    // Get saved favourite products from Laravel
    setState(() => _loading = true);

    try {
      final items = await _api.list();

      if (!mounted) return;

      setState(() {
        _all = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load favourites: $e')),
      );
    }
  }

  // Filter favourites locally by name, category, or barcode
  List<Product> get _filtered {
    final q = _query.trim().toLowerCase();

    if (q.isEmpty) return _all;

    return _all.where((p) {
      final name = p.name.toLowerCase();
      final cat = (p.category ?? '').toLowerCase();
      final bc = p.barcode.toLowerCase();

      return name.contains(q) || cat.contains(q) || bc.contains(q);
    }).toList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggle(Product p) async {
    try {
      // Toggle favourite status in Laravel
      final nowFav = await _api.toggleByProductId(p.id);

      if (!mounted) return;

      if (!nowFav) {
        // Remove item from this screen when unfavourited
        setState(() {
          _all = _all.where((x) => x.id != p.id).toList();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Removed from favourites: ${p.name}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added to favourites: ${p.name}')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update favourite: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = GxShellSpacing.bottomReserved(context);
    final items = _filtered;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Favourites'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
        children: [
          TextField(
            // Search only inside the loaded favourite list
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search favourites...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    ),
              filled: true,
              fillColor: Colors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.6,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Saved Items',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),

          if (_loading) ...[
            const _LoadingFavGrid(),
          ] else if (items.isEmpty) ...[
            const _EmptyFav(),
          ] else ...[
            GridView.builder(
              // Display favourite products as a simple grid
              itemCount: items.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.82,
              ),
              itemBuilder: (context, index) {
                final p = items[index];

                return _FavCard(
                  product: p,
                  onToggleFav: () => _toggle(p),
                  onAddToCart: () {
                    // Customer can add favourite item directly to cart
                    CartStore.instance.addProduct(p);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${p.name} added to cart')),
                    );
                  },
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

// Card for one favourite product
class _FavCard extends StatelessWidget {
  final Product product;
  final VoidCallback onToggleFav;
  final VoidCallback onAddToCart;

  const _FavCard({
    required this.product,
    required this.onToggleFav,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: double.infinity,
                  margin: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: _ProductImage(imageUrl: product.imageUrl),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.88),
                    shape: const CircleBorder(),
                    child: IconButton(
                      onPressed: onToggleFav,
                      icon: const Icon(
                        Icons.favorite,
                        color: Colors.redAccent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.category ?? 'General',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.subtext,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  product.barcode,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.subtext,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'RM ${product.price.toStringAsFixed(2)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: onAddToCart,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Displays favourite product image safely
class _ProductImage extends StatelessWidget {
  final String? imageUrl;

  const _ProductImage({
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    // Convert Laravel image path into full image URL
    final resolvedUrl = ApiConfig.resolveImageUrl(imageUrl);

    if (resolvedUrl.isEmpty) {
      return const Center(
        child: Icon(
          Icons.shopping_bag,
          color: AppColors.primary,
          size: 44,
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(8),
      child: Image.network(
        resolvedUrl,
        fit: BoxFit.contain,
        alignment: Alignment.center,
        filterQuality: FilterQuality.medium,
        errorBuilder: (context, error, stackTrace) {
          return const Center(
            child: Icon(
              Icons.shopping_bag,
              color: AppColors.primary,
              size: 44,
            ),
          );
        },
      ),
    );
  }
}

// Placeholder grid while favourites are loading
class _LoadingFavGrid extends StatelessWidget {
  const _LoadingFavGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      itemCount: 6,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.82,
      ),
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(18),
          ),
        );
      },
    );
  }
}

// Empty state when user has no favourites
class _EmptyFav extends StatelessWidget {
  const _EmptyFav();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.favorite_border,
            size: 64,
            color: AppColors.subtext,
          ),
          SizedBox(height: 12),
          Text(
            'No favourites found',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Add favourites from Products/Home screen.',
            style: TextStyle(color: AppColors.subtext),
          ),
        ],
      ),
    );
  }
}