import 'package:flutter/material.dart';

import 'package:groxpress/core/layout/gx_shell_spacing.dart';
import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/features/customer/cart/services/cart_store.dart';
import 'package:groxpress/features/customer/payment/screens/payment_method_screen.dart';
import 'package:groxpress/services/api_config.dart';

/// Shows the customer's cart page.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Adds safe space above the bottom navigation bar.
    final bottomPad = GxShellSpacing.bottomReserved(context);

    return Scaffold(
      // Sets the screen background color.
      backgroundColor: AppColors.bg,

      // Shows the cart title and clear button.
      appBar: AppBar(
        title: const Text('Cart'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Clear cart',

            // Clears all items from the cart.
            onPressed: () => CartStore.instance.clear(),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),

      // Rebuilds the cart when cart data changes.
      body: ValueListenableBuilder<CartState>(
        valueListenable: CartStore.instance,
        builder: (context, state, child) {
          // Gets all cart items.
          final items = state.items;

          // Calculates total cart price.
          final subtotal = state.total;

          return Column(
            children: [
              Expanded(
                // Shows empty cart message if no item exists.
                child: items.isEmpty
                    ? const _EmptyCart()
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),

                        // Number of items in the cart.
                        itemCount: items.length,

                        // Adds space between cart items.
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),

                        // Builds each cart item card.
                        itemBuilder: (context, index) {
                          final item = items[index];

                          return _CartItemCard(
                            name: item.name,
                            barcode: item.barcode,
                            price: item.price,
                            qty: item.qty,
                            imageUrl: item.imageUrl,

                            // Decreases item quantity.
                            onMinus: () =>
                                CartStore.instance.decrement(item.productId),

                            // Increases item quantity.
                            onPlus: () =>
                                CartStore.instance.increment(item.productId),

                            // Removes item from cart.
                            onRemove: () =>
                                CartStore.instance.remove(item.productId),
                          );
                        },
                      ),
              ),

              // Shows total price and checkout button.
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomPad),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 18,
                      color: Colors.black.withValues(alpha: 0.06),
                      offset: const Offset(0, -6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Shows subtotal amount.
                    _TotalRow(label: 'Subtotal', value: subtotal),

                    const SizedBox(height: 6),

                    // Shows tax amount.
                    const _TotalRow(label: 'Tax (0%)', value: 0),

                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 10),

                    // Shows final total amount.
                    _TotalRow(label: 'Total', value: subtotal, isTotal: true),

                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),

                        // Disables checkout if cart is empty.
                        onPressed: items.isEmpty
                            ? null
                            : () {
                                // Goes to payment method screen.
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PaymentMethodScreen(
                                      totalAmount: subtotal,
                                    ),
                                  ),
                                );
                              },

                        child: const Text(
                          'Proceed to Checkout',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Shows message when cart has no items.
class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),

        // Displays empty cart icon and text.
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Empty cart icon box.
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.shopping_cart_outlined,
                size: 40,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(height: 12),

            // Empty cart title.
            const Text(
              'Your cart is empty',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),

            const SizedBox(height: 6),

            // Empty cart instruction.
            const Text(
              'Add products from Home or Scan.',
              style: TextStyle(
                color: AppColors.subtext,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Displays one product inside the cart.
class _CartItemCard extends StatelessWidget {
  final String name;
  final String barcode;
  final double price;
  final int qty;
  final String? imageUrl;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onRemove;

  const _CartItemCard({
    required this.name,
    required this.barcode,
    required this.price,
    required this.qty,
    required this.imageUrl,
    required this.onMinus,
    required this.onPlus,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      // Adds spacing inside the card.
      padding: const EdgeInsets.all(14),

      // Styles the cart item card.
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),

      child: Row(
        children: [
          // Shows product image.
          _CartProductImage(imageUrl: imageUrl),

          const SizedBox(width: 12),

          // Shows product details.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Shows product name.
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 4),

                // Shows product barcode.
                Text(
                  barcode,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.subtext,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 6),

                // Shows product price.
                Text(
                  'RM ${price.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // Shows quantity buttons and remove button.
          Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Minus quantity button.
                  _QtyBtn(icon: Icons.remove, onTap: onMinus),

                  // Shows current quantity.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      qty.toString(),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),

                  // Plus quantity button.
                  _QtyBtn(icon: Icons.add, onTap: onPlus),
                ],
              ),

              const SizedBox(height: 6),

              // Removes product from cart.
              TextButton(
                onPressed: onRemove,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Remove',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shows product image inside the cart.
class _CartProductImage extends StatelessWidget {
  final String? imageUrl;

  const _CartProductImage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    // Converts relative image path into full image URL.
    final resolvedUrl = ApiConfig.resolveImageUrl(imageUrl);

    return Container(
      width: 56,
      height: 56,

      // Styles the image container.
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),

      clipBehavior: Clip.antiAlias,

      // Shows default icon if image is empty.
      child: resolvedUrl.isEmpty
          ? const Icon(Icons.local_offer_outlined, color: AppColors.primary)
          : Padding(
              padding: const EdgeInsets.all(5),

              // Loads product image from network.
              child: Image.network(
                resolvedUrl,
                fit: BoxFit.contain,

                // Shows default icon if image fails to load.
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.local_offer_outlined,
                    color: AppColors.primary,
                  );
                },
              ),
            ),
    );
  }
}

/// Reusable quantity button.
class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _QtyBtn({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      // Runs quantity action when tapped.
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),

      child: Container(
        width: 34,
        height: 34,

        // Styles the quantity button.
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),

        // Shows plus or minus icon.
        child: Icon(icon, size: 18, color: AppColors.primary),
      ),
    );
  }
}

/// Shows price row such as subtotal, tax, and total.
class _TotalRow extends StatelessWidget {
  final String label;
  final double value;
  final bool isTotal;

  const _TotalRow({
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    // Makes total row bigger and bolder.
    final style = TextStyle(
      fontWeight: isTotal ? FontWeight.w900 : FontWeight.w700,
      fontSize: isTotal ? 16 : 13,
      color: isTotal ? AppColors.text : AppColors.subtext,
    );

    return Row(
      children: [
        // Shows price label.
        Text(label, style: style),

        const Spacer(),

        // Shows price value.
        Text('RM ${value.toStringAsFixed(2)}', style: style),
      ],
    );
  }
}