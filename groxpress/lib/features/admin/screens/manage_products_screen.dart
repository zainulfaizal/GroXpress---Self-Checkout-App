import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:groxpress/services/api_config.dart';
import 'package:groxpress/services/api_service.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';

class ManageProductsScreen extends StatefulWidget {
  const ManageProductsScreen({super.key});

  @override
  State<ManageProductsScreen> createState() => _ManageProductsScreenState();
}

class _ManageProductsScreenState extends State<ManageProductsScreen> {
  // API service used for product management requests
  final ApiService _api = ApiService();
  final TextEditingController _search = TextEditingController();

  Timer? _debounce;
  Future<List<AdminProduct>>? _future;
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    // Load product list when screen opens
    _future = _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  // Search products by name/barcode/category
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _lastQuery = _search.text.trim();
        _future = _load();
      });
    });
  }

  // Get products from Laravel based on current filter
  Future<List<AdminProduct>> _load() async {
    final q = _search.text.trim();
    final path = q.isEmpty
        ? '/admin/products'
        : '/admin/products?q=${Uri.encodeQueryComponent(q)}';

    final res = await _api.get(path, auth: true);
    final data = res['data'];

    List<AdminProduct> items = const [];
    if (data is List) {
      items = data
          .whereType<Map>()
          .map((m) => AdminProduct.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }

    if (q.isNotEmpty) {
      final keyword = q.toLowerCase();
      items = items.where((p) {
        return p.name.toLowerCase().contains(keyword) ||
            p.barcode.toLowerCase().contains(keyword) ||
            p.category.toLowerCase().contains(keyword);
      }).toList();
    }

    return items;
  }

  // Reload product list after create, update, or status change
  void _refresh() {
    setState(() {
      _lastQuery = _search.text.trim();
      _future = _load();
    });
  }

  // Open bottom sheet for adding or editing product
  Future<void> _openEditor(AdminProduct? p) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProductEditorSheet(product: p),
    );

    if (ok == true) _refresh();
  }

  // Enable or disable product without deleting it
  Future<void> _setProductStatus(AdminProduct product, bool enabled) async {
    final action = enabled ? 'Enable' : 'Disable';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('$action product?'),
        content: Text('$action "${product.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: enabled ? AppColors.primary : AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: Text(action),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      // Use PUT because DELETE only disables. PUT can send is_active true/false.
      await _api.put(
        '/admin/products/${product.id}',
        {'is_active': enabled},
        auth: true,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(enabled ? 'Product enabled' : 'Product disabled'),
        ),
      );
      _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Manage Products'),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
          IconButton(
            onPressed: () => _openEditor(null),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              onSubmitted: (_) => _refresh(),
              decoration: InputDecoration(
                hintText: 'Search products (name / barcode / category)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    _search.clear();
                    _refresh();
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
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
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<AdminProduct>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snap.hasError) {
                  return Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
                    child: _ErrorCard(
                      message: snap.error.toString(),
                      onRetry: _refresh,
                    ),
                  );
                }

                final items = snap.data ?? [];
                if (items.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
                    child: _EmptyCard(searchText: _lastQuery),
                  );
                }

                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final p = items[i];
                    return _ProductCard(
                      product: p,
                      onEdit: () => _openEditor(p),
                      onToggleStatus: () => _setProductStatus(p, !p.isActive),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Product model used only for admin management screen
class AdminProduct {
  final int id;
  final String barcode;
  final String name;
  final String category;
  final String? imageUrl;
  final double price;
  final int stock;
  final bool isActive;

  const AdminProduct({
    required this.id,
    required this.barcode,
    required this.name,
    required this.category,
    required this.imageUrl,
    required this.price,
    required this.stock,
    required this.isActive,
  });

  factory AdminProduct.fromJson(Map<String, dynamic> json) {
    return AdminProduct(
      id: _asInt(json['id']),
      barcode: (json['barcode'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      imageUrl: json['image_url']?.toString(),
      price: _asDouble(json['price']),
      stock: _asInt(json['stock']),
      isActive: json['is_active'] == true ||
          json['is_active'] == 1 ||
          json['is_active']?.toString() == '1' ||
          json['is_active']?.toString().toLowerCase() == 'true',
    );
  }

  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  static double _asDouble(dynamic v) {
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0.0;
  }
}

// Product card shown in admin product list
class _ProductCard extends StatelessWidget {
  final AdminProduct product;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;

  const _ProductCard({
    required this.product,
    required this.onEdit,
    required this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    final statusText = product.isActive ? 'Active' : 'Inactive';
    final statusColor = product.isActive
        ? const Color(0xFF2E7D32)
        : const Color(0xFFE53935);

    final toggleIcon = product.isActive ? Icons.block_outlined : Icons.check_circle_outline;
    final toggleColor = product.isActive ? AppColors.danger : const Color(0xFF2E7D32);
    final toggleBg = product.isActive ? const Color(0xFFFFEBEE) : const Color(0xFFE8F5E9);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          _ImageThumb(url: product.imageUrl, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${product.category} • ${product.barcode}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.subtext,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'RM ${product.price.toStringAsFixed(2)} • Stock: ${product.stock}',
                      style: const TextStyle(
                        color: AppColors.subtext,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 92,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _IconAction(
                  icon: Icons.edit_outlined,
                  color: AppColors.primary,
                  bg: const Color(0xFFE9F7EF),
                  onTap: onEdit,
                ),
                const SizedBox(width: 10),
                _IconAction(
                  icon: toggleIcon,
                  color: toggleColor,
                  bg: toggleBg,
                  onTap: onToggleStatus,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Shows product image thumbnail with fallback icon
class _ImageThumb extends StatelessWidget {
  final String? url;
  final double size;

  const _ImageThumb({
    required this.url,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ApiConfig.resolveImageUrl(url);

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: size,
        height: size,
        color: AppColors.bg,
        child: resolvedUrl.isEmpty
            ? const Icon(Icons.local_offer_outlined, color: AppColors.primary)
            : Image.network(
                resolvedUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.primary,
                ),
              ),
      ),
    );
  }
}

// Small icon button used for edit/status actions
class _IconAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _IconAction({
    required this.icon,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}

// Shown when no products match the filter
class _EmptyCard extends StatelessWidget {
  final String searchText;

  const _EmptyCard({required this.searchText});

  @override
  Widget build(BuildContext context) {
    final text = searchText.isEmpty
        ? 'No products found.'
        : 'No products found for "$searchText".';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.subtext,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// Shown when product API request fails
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
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Failed to load products',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.subtext,
              fontWeight: FontWeight.w600,
            ),
          ),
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Retry',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Bottom sheet form for creating and editing products
class _ProductEditorSheet extends StatefulWidget {
  final AdminProduct? product;

  const _ProductEditorSheet({required this.product});

  @override
  State<_ProductEditorSheet> createState() => _ProductEditorSheetState();
}

class _ProductEditorSheetState extends State<_ProductEditorSheet> {
  final ApiService _api = ApiService();
  final ImagePicker _picker = ImagePicker();

  late final TextEditingController barcode;
  late final TextEditingController name;
  late final TextEditingController category;
  late final TextEditingController imageUrl;
  late final TextEditingController price;
  late final TextEditingController stock;

  bool isActive = true;
  bool loading = false;
  bool uploadingImage = false;
  String? imagePreviewUrl;
  File? selectedImageFile;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    barcode = TextEditingController(text: p?.barcode ?? '');
    name = TextEditingController(text: p?.name ?? '');
    category = TextEditingController(text: p?.category ?? '');
    imageUrl = TextEditingController(text: p?.imageUrl ?? '');
    price = TextEditingController(text: p != null ? p.price.toStringAsFixed(2) : '');
    stock = TextEditingController(text: p != null ? p.stock.toString() : '');
    isActive = p?.isActive ?? true;
    imagePreviewUrl = (p?.imageUrl ?? '').trim().isEmpty ? null : p!.imageUrl!.trim();

    imageUrl.addListener(() {
      if (selectedImageFile != null) return;
      final v = imageUrl.text.trim();
      if (!mounted) return;
      setState(() => imagePreviewUrl = v.isEmpty ? null : v);
    });
  }

  @override
  void dispose() {
    barcode.dispose();
    name.dispose();
    category.dispose();
    imageUrl.dispose();
    price.dispose();
    stock.dispose();
    super.dispose();
  }

  bool _validImageValue(String value) {
    final v = value.trim();
    return v.isEmpty ||
        v.startsWith('/storage/') ||
        v.startsWith('http://') ||
        v.startsWith('https://');
  }

  // Pick product image from device gallery
  Future<void> _pickImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );

      if (picked == null || !mounted) return;
      setState(() {
        selectedImageFile = File(picked.path);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e')),
      );
    }
  }

  // Upload selected image to Laravel storage
  Future<void> _uploadPickedImage() async {
    if (widget.product == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Save the product first before uploading image')),
      );
      return;
    }

    if (selectedImageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick an image first')),
      );
      return;
    }

    setState(() => uploadingImage = true);

    try {
      final res = await _api.uploadProductImage(
        productId: widget.product!.id,
        imageFile: selectedImageFile!,
      );

      final data = res['data'];
      if (data is Map) {
        final newUrl = data['image_url']?.toString();
        if (newUrl != null && newUrl.trim().isNotEmpty) {
          imageUrl.text = newUrl.trim();
          setState(() {
            imagePreviewUrl = newUrl.trim();
            selectedImageFile = null;
          });
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image uploaded successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    } finally {
      if (mounted) setState(() => uploadingImage = false);
    }
  }

  // Save product details to Laravel
  Future<void> save() async {
    final b = barcode.text.trim();
    final n = name.text.trim();
    final c = category.text.trim();
    final img = imageUrl.text.trim();
    final p = double.tryParse(price.text.trim()) ?? -1;
    final s = int.tryParse(stock.text.trim()) ?? -1;

    if (b.isEmpty || n.isEmpty || c.isEmpty || p < 0 || s < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill required fields correctly')),
      );
      return;
    }

    if (!_validImageValue(img)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Image must be empty, /storage/..., http://, or https://'),
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final payload = <String, dynamic>{
        'barcode': b,
        'name': n,
        'category': c,
        'image_url': img.isEmpty ? null : img,
        'price': p,
        'stock': s,
        'is_active': isActive,
      };

      if (widget.product == null) {
        await _api.post('/admin/products', payload, auth: true);
      } else {
        await _api.put('/admin/products/${widget.product!.id}', payload, auth: true);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget _buildPreview() {
    if (selectedImageFile != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          height: 160,
          color: AppColors.bg,
          child: Image.file(selectedImageFile!, fit: BoxFit.cover),
        ),
      );
    }

    final preview = ApiConfig.resolveImageUrl(imagePreviewUrl);
    if (preview.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          height: 160,
          color: AppColors.bg,
          child: Image.network(
            preview,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Center(
              child: Icon(
                Icons.broken_image_outlined,
                size: 40,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: 160,
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(
        child: Icon(
          Icons.image_outlined,
          size: 42,
          color: AppColors.primary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.product != null;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isEditing ? 'Edit Product' : 'Add Product',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context, false),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildPreview(),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Pick Image'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: uploadingImage ? null : _uploadPickedImage,
                        icon: uploadingImage
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.cloud_upload_outlined),
                        label: const Text('Upload'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _Field(controller: barcode, label: 'Barcode'),
                _Field(controller: name, label: 'Product name'),
                _Field(controller: category, label: 'Category'),
                _Field(controller: imageUrl, label: 'Image URL / relative path', requiredField: false),
                Row(
                  children: [
                    Expanded(
                      child: _Field(
                        controller: price,
                        label: 'Price',
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Field(
                        controller: stock,
                        label: 'Stock',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Product Active',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text(
                    isActive
                        ? 'Customer can see and buy this product.'
                        : 'Customer cannot see or buy this product.',
                  ),
                  value: isActive,
                  onChanged: (v) => setState(() => isActive = v),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: loading ? null : save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            isEditing ? 'Save Changes' : 'Create Product',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Reusable text field for product form
class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final bool requiredField;

  const _Field({
    required this.controller,
    required this.label,
    this.keyboardType,
    this.requiredField = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: requiredField ? '$label *' : label,
          filled: true,
          fillColor: AppColors.bg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
          ),
        ),
      ),
    );
  }
}
