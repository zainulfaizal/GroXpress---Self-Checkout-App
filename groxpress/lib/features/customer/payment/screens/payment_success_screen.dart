import 'package:flutter/material.dart';

import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/services/api_service.dart' show CartItem;
import 'digital_receipt_screen.dart';


/// PaymentSuccessScreen confirms that checkout was completed.
/// The transaction data and purchased items are passed to DigitalReceiptScreen.
/// This prevents the receipt screen from losing item details after the cart is cleared.
class PaymentSuccessScreen extends StatelessWidget {
  final String transactionId;
  final double totalAmount;
  final String qrToken;
  /// Purchased items copied from cart before checkout.
  final List<CartItem> items;

  const PaymentSuccessScreen({
    super.key,
    required this.transactionId,
    required this.totalAmount,
    required this.qrToken,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 56,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Payment Successful',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your purchase is complete.\nYou can view your digital receipt now.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.subtext,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Total Paid',
                        style: TextStyle(
                          color: AppColors.subtext,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      'RM ${totalAmount.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.receipt_long_outlined, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${items.fold<int>(0, (sum, item) => sum + item.qty)} item(s) purchased',
                        style: const TextStyle(
                          color: AppColors.subtext,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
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
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DigitalReceiptScreen(
                          transactionId: transactionId,
                          totalAmount: totalAmount,
                          qrToken: qrToken,
                          items: items,
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    'View Digital Receipt',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Back',
                  style: TextStyle(color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
