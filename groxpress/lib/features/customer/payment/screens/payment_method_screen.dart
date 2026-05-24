import 'package:flutter/material.dart';

import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/services/api_service.dart';
import 'package:groxpress/features/customer/cart/services/cart_store.dart';

import 'payment_success_screen.dart';

// Screen for selecting payment method and starting checkout

/// PaymentMethodScreen lets the customer select a payment method before checkout.
/// - This project uses a simulated payment flow, not a real payment gateway.
/// - The selected payment method is sent to Laravel during checkout.
/// - A copy of the cart items is kept before clearing the cart, so the receipt page can display purchased items.
class PaymentMethodScreen extends StatefulWidget {
  final double totalAmount;

  const PaymentMethodScreen({
    super.key,
    required this.totalAmount,
  });

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  final ApiService _api = ApiService();

  String _group = 'ewallet'; // 'ewallet' | 'fpx'
  String? _selectedMethod; // e.g. 'Touch n Go eWallet' / 'Maybank2u'
  bool _loading = false;

  // E-wallet options
  final List<_PayOption> _ewallets = const [
    _PayOption("Touch 'n Go eWallet", Icons.account_balance_wallet_rounded),
    _PayOption('Boost', Icons.flash_on_rounded),
    _PayOption('GrabPay', Icons.local_taxi_rounded),
    _PayOption('ShopeePay', Icons.shopping_bag_rounded),
  ];

  // FPX banks (popular Malaysia)
  final List<_PayOption> _banks = const [
    _PayOption('Maybank2u', Icons.account_balance_rounded),
    _PayOption('CIMB Clicks', Icons.account_balance_rounded),
    _PayOption('RHB Now', Icons.account_balance_rounded),
    _PayOption('Public Bank PBe', Icons.account_balance_rounded),
    _PayOption('Hong Leong Connect', Icons.account_balance_rounded),
    _PayOption('AmBank', Icons.account_balance_rounded),
    _PayOption('Bank Islam', Icons.account_balance_rounded),
    _PayOption('Bank Rakyat', Icons.account_balance_rounded),
    _PayOption('UOB', Icons.account_balance_rounded),
    _PayOption('HSBC', Icons.account_balance_rounded),
  ];

  @override
  void initState() {
    super.initState();
    // Set default payment method
    _selectedMethod = _ewallets.first.label; // default
  }

  // Convert Laravel amount value into double
  double? _asDouble(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  // Send cart and selected payment method to Laravel
  Future<void> _payNow() async {
    if (_loading) return;

    // Get current cart items
    final cartState = CartStore.instance.value;
    // Keep a copy of the cart items before clearing the cart.
    // This copy is used to display the purchased item list in the digital receipt.
    final receiptItems = List<CartItem>.from(cartState.items);

    if (cartState.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your cart is empty')),
      );
      return;
    }

    // Make sure user selected a payment method
    final method = _selectedMethod;
    if (method == null || method.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a payment method')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      // Laravel creates transaction, receipt, and QR token
      final res = await _api.checkout(
        paymentMethod: method,
        items: cartState.items,
      );

      if (!mounted) return;

      final transactionId = (res['transaction_id'] ?? '').toString();
      final qrToken = (res['qr_token'] ?? '').toString();
      final total = _asDouble(res['total_amount']) ?? cartState.total;

      // Clear cart after successful checkout
      // Clear cart only after Laravel confirms checkout is successful.
      CartStore.instance.clear();

      // Go to success screen with transaction and QR details
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentSuccessScreen(
            transactionId: transactionId,
            totalAmount: total,
            qrToken: qrToken,
            items: receiptItems,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show either e-wallet list or FPX bank list
    final options = (_group == 'ewallet') ? _ewallets : _banks;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Payment'),
        centerTitle: true,
      ),
      body: ValueListenableBuilder<CartState>(
        valueListenable: CartStore.instance,
        builder: (context, cart, _) {
          final total = cart.total;
          final totalText = 'RM ${total.toStringAsFixed(2)}';

          final itemCount = cart.items.fold<int>(0, (sum, it) => sum + it.qty);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Show checkout total before payment
              _SummaryCard(itemCount: itemCount, totalText: totalText),
              const SizedBox(height: 12),

              // Switch between e-wallet and online banking
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SegmentBtn(
                        active: _group == 'ewallet',
                        text: 'E-Wallet',
                        icon: Icons.account_balance_wallet_rounded,
                        onTap: () => setState(() {
                          _group = 'ewallet';
                          _selectedMethod = _ewallets.first.label;
                        }),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _SegmentBtn(
                        active: _group == 'fpx',
                        text: 'Online Banking (FPX)',
                        icon: Icons.account_balance_rounded,
                        onTap: () => setState(() {
                          _group = 'fpx';
                          _selectedMethod = _banks.first.label;
                        }),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _group == 'ewallet' ? 'Select E-Wallet' : 'Select FPX Bank',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    const SizedBox(height: 10),
                    // Display selectable payment options
                    ...options.map((opt) {
                      final selected = _selectedMethod == opt.label;
                      return _OptionTile(
                        label: opt.label,
                        icon: opt.icon,
                        selected: selected,
                        onTap: () => setState(() => _selectedMethod = opt.label),
                      );
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lock_outline, color: AppColors.primary),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Demo-safe: no real payment gateway. This simulates a successful payment and creates a transaction in the database.',
                        style: TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading ? null : _payNow,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text('Pay $totalText', style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// Small model for payment option name and icon
class _PayOption {
  final String label;
  final IconData icon;
  const _PayOption(this.label, this.icon);
}

// Shows item count and total amount
class _SummaryCard extends StatelessWidget {
  final int itemCount;
  final String totalText;

  const _SummaryCard({
    required this.itemCount,
    required this.totalText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.22)),
            ),
            child: const Icon(Icons.payments_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Checkout Summary',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(
                  '$itemCount item(s) • Total $totalText',
                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Button used to switch payment category
class _SegmentBtn extends StatelessWidget {
  final bool active;
  final String text;
  final IconData icon;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.active,
    required this.text,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFE9F7EF) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: active ? AppColors.primary : AppColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: active ? AppColors.primary : AppColors.subtext),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: active ? AppColors.primary : AppColors.subtext,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// One selectable payment method row
class _OptionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE9F7EF) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? AppColors.primary : AppColors.subtext),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: selected ? AppColors.primary : Colors.black87,
                ),
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppColors.primary : AppColors.subtext,
            ),
          ],
        ),
      ),
    );
  }
}