import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:groxpress/core/theme/app_colors.dart';

// Shows the QR token that staff will scan at the exit
class ExitQrScreen extends StatelessWidget {
  final String qrToken;

  const ExitQrScreen({
    super.key,
    required this.qrToken,
  });

  @override
  Widget build(BuildContext context) {
    // Use backend QR token, or fallback text if token is missing
    final token = qrToken.trim().isEmpty ? 'QR_TOKEN_MISSING' : qrToken.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Exit QR'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Show token text for backup/manual checking
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Show this QR at the exit gate',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  SizedBox(height: 6),
                  Text(
                    'Staff will scan to verify your payment.',
                    style: TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // QR image generated from the token
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(18),
              ),
              child: QrImageView(
                data: token,
                size: 240,
              ),
            ),

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.bg,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                token,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.subtext),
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                // Return to first screen after customer finishes
                onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
                child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}