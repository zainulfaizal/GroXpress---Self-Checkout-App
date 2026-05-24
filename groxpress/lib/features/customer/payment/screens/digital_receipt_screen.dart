import 'package:flutter/material.dart';

import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/services/api_config.dart';
import 'package:groxpress/services/api_service.dart' show CartItem;
import 'exit_qr_screen.dart';


/// DigitalReceiptScreen displays the transaction receipt after checkout.
/// The receipt shows:
/// - transaction ID
/// - purchased item list
/// - quantity
/// - unit price
/// - subtotal
/// - total amount
/// - button to generate exit QR
class DigitalReceiptScreen extends StatelessWidget {
  final String transactionId;
  final double totalAmount;
  final String qrToken;
  /// Item list received from PaymentSuccessScreen.
  /// These are the exact products bought in the checkout session.
  final List<CartItem> items;

  const DigitalReceiptScreen({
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
      appBar: AppBar(
        title: const Text('Digital Receipt'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Transaction ID',
                  style: TextStyle(
                    color: AppColors.subtext,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  transactionId.isEmpty ? '-' : transactionId,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Total: RM ${totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppColors.subtext,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Items',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'No item details available for this receipt.',
                style: TextStyle(
                  color: AppColors.subtext,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            )
          else
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ReceiptItemCard(item: item),
              ),
            ),
          const SizedBox(height: 4),
          const Divider(height: 1),
          const SizedBox(height: 12),
          _TotalLine(label: 'Total', value: totalAmount, bold: true),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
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
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ExitQrScreen(qrToken: qrToken),
                  ),
                );
              },
              icon: const Icon(Icons.qr_code),
              label: const Text(
                'Generate Exit QR',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptItemCard extends StatelessWidget {
  final CartItem item;

  const _ReceiptItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final subtotal = item.price * item.qty;
    final imageUrl = ApiConfig.resolveImageUrl(item.imageUrl);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl.isEmpty
                ? const Icon(Icons.shopping_bag_outlined, color: AppColors.primary)
                : Padding(
                    padding: const EdgeInsets.all(5),
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.shopping_bag_outlined,
                          color: AppColors.primary,
                        );
                      },
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.barcode,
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
                  '${item.qty} × RM ${item.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppColors.subtext,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'RM ${subtotal.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _TotalLine extends StatelessWidget {
  final String label;
  final double value;
  final bool bold;

  const _TotalLine({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
      fontSize: bold ? 16 : 13,
      color: bold ? AppColors.text : AppColors.subtext,
    );

    return Row(
      children: [
        Text(label, style: style),
        const Spacer(),
        Text('RM ${value.toStringAsFixed(2)}', style: style),
      ],
    );
  }
}
