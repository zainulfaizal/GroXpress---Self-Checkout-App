import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/core/utils/myt_time.dart';
import 'package:groxpress/services/api_service.dart';
import 'package:groxpress/services/auth_storage.dart';

import 'qr_scan_history_screen.dart';

class VerifyQrScreen extends StatefulWidget {
  const VerifyQrScreen({super.key});

  @override
  State<VerifyQrScreen> createState() => _VerifyQrScreenState();
}

class _VerifyQrScreenState extends State<VerifyQrScreen> {
  // Camera scanner used to read receipt QR code
  final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );

  bool _checkingRole = true;
  bool _isAllowed = false;
  bool _scanLocked = false;
  bool _loading = false;
  bool _torchOn = false;

  String _lastMessage = '';

  // Recent scan history shown below the scanner
  Future<QrScanHistoryPage>? _recentFuture;

  @override
  void initState() {
    super.initState();
    // Check admin role before allowing QR verification
    _checkRole();
  }

  // Only admin/staff/manager can verify exit QR
  Future<void> _checkRole() async {
    final role = (await AuthStorage.role())?.trim().toLowerCase() ?? '';
    final allowed = role == 'admin' || role == 'staff' || role == 'manager';

    if (!mounted) return;
    setState(() {
      _checkingRole = false;
      _isAllowed = allowed;
      if (allowed) {
        _recentFuture = ApiService().qrScanHistory(
          dateFilter: 'all',
          status: 'all',
          page: 1,
          perPage: 10,
        );
      }
    });
  }

  // Reload latest scan history after a scan
  void _refreshRecent() {
    if (!_isAllowed) return;
    setState(() {
      _recentFuture = ApiService().qrScanHistory(
        dateFilter: 'all',
        status: 'all',
        page: 1,
        perPage: 10,
      );
    });
  }

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  // Turn phone flashlight on or off
  Future<void> _toggleTorch() async {
    try {
      await _scanner.toggleTorch();
      if (!mounted) return;
      setState(() => _torchOn = !_torchOn);
    } catch (_) {}
  }

  // Open full QR scan history page
  Future<void> _openHistory() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const QrScanHistoryScreen()),
    );
    _refreshRecent();
  }

  // Send scanned QR token to Laravel for verification
  Future<void> _handleScan(String raw) async {
    final qrToken = raw.trim();
    if (qrToken.isEmpty) return;
    if (_scanLocked || _loading) return;

    setState(() {
      _scanLocked = true;
      _loading = true;
      _lastMessage = '';
    });

    Map<String, dynamic> res = <String, dynamic>{};
    bool ok = false;
    String msg = '';

    try {
      // Laravel checks token validity, expiry, and reuse status
      res = await ApiService().verifyQr(qrToken: qrToken);
      final status = (res['status'] ?? res['data']?['status'] ?? '').toString().toLowerCase();
      ok = status == 'valid' || res['success'] == true;
      msg = (res['message'] ?? (ok ? 'Valid transaction' : 'Invalid transaction')).toString();
    } catch (e) {
      ok = false;
      msg = e.toString();
      res = {'error': msg};
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _scanLocked = false;
          _lastMessage = msg;
        });
      }
    }

    if (!mounted) return;

    _refreshRecent();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ResultSheet(
        valid: ok,
        message: msg,
        raw: res,
        onScanAgain: () => Navigator.pop(context),
      ),
    );

    unawaited(Future<void>.delayed(const Duration(milliseconds: 450)));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    if (_checkingRole) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_isAllowed) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F1412),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0F1412),
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text('Verify Exit QR'),
          centerTitle: true,
        ),
        body: Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + bottomInset),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Access denied',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                ),
                SizedBox(height: 8),
                Text(
                  'Only Admin / Staff / Manager can verify Exit QR.',
                  style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F1412),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1412),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Verify Exit QR'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Scan history',
            onPressed: _openHistory,
            icon: const Icon(Icons.history_rounded, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Toggle torch',
            onPressed: _toggleTorch,
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: Colors.white,
            ),
          ),
          IconButton(
            tooltip: 'Switch camera',
            onPressed: () async {
              try {
                await _scanner.switchCamera();
              } catch (_) {}
            },
            icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + bottomInset),
          children: [
            const Text(
              'Scan the customer Exit QR on their Order Details screen.',
              style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 390,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _scanner,
                      onDetect: (capture) {
                        if (_scanLocked || _loading) return;
                        final barcodes = capture.barcodes;
                        if (barcodes.isEmpty) return;
                        final raw = (barcodes.first.rawValue ?? '').trim();
                        if (raw.isEmpty) return;
                        _handleScan(raw);
                      },
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.45),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.45),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: _loading ? Colors.amberAccent : AppColors.primary,
                            width: 2.2,
                          ),
                        ),
                      ),
                    ),
                    if (_loading)
                      Align(
                        alignment: Alignment.center,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Verifying...',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Protected endpoint: POST /api/verify-qr (Authorization: Bearer token)',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontWeight: FontWeight.w600),
            ),
            if (_lastMessage.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                _lastMessage,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.70), fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 16),
            _RecentHistoryPanel(
              future: _recentFuture,
              onRefresh: _refreshRecent,
              onViewAll: _openHistory,
            ),
          ],
        ),
      ),
    );
  }
}

// Panel showing latest QR verification attempts
class _RecentHistoryPanel extends StatelessWidget {
  final Future<QrScanHistoryPage>? future;
  final VoidCallback onRefresh;
  final VoidCallback onViewAll;

  const _RecentHistoryPanel({
    required this.future,
    required this.onRefresh,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Latest 10 Scan History',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FutureBuilder<QrScanHistoryPage>(
            future: future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (snap.hasError) {
                return Text(
                  snap.error.toString(),
                  style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700),
                );
              }

              final records = snap.data?.records ?? const <QrScanHistoryItem>[];
              if (records.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No scan history yet.',
                    style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                  ),
                );
              }

              return Column(
                children: records.take(10).map((item) => _RecentHistoryTile(item: item)).toList(),
              );
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: onViewAll,
              icon: const Icon(Icons.manage_search_rounded),
              label: const Text('View All Scan History', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
}

// One recent QR scan row
class _RecentHistoryTile extends StatelessWidget {
  final QrScanHistoryItem item;

  const _RecentHistoryTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(item.status);
    final scannedTime = MytTime.formatFromString(item.scannedTime, fallback: '-');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.customerName == '-' ? 'Transaction #${item.transactionId}' : item.customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                ),
                Text(
                  '${item.status.toUpperCase()} • $scannedTime',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            'RM ${item.amount.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  static Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'valid':
        return const Color(0xFF66BB6A);
      case 'expired':
        return const Color(0xFFFFB74D);
      case 'reused':
        return const Color(0xFFB388FF);
      case 'invalid':
        return const Color(0xFFEF5350);
      default:
        return Colors.white54;
    }
  }
}

// Bottom sheet showing whether QR scan is valid or rejected
class _ResultSheet extends StatelessWidget {
  final bool valid;
  final String message;
  final Map<String, dynamic> raw;
  final VoidCallback onScanAgain;

  const _ResultSheet({
    required this.valid,
    required this.message,
    required this.raw,
    required this.onScanAgain,
  });

  @override
  Widget build(BuildContext context) {
    final color = valid ? const Color(0xFF2E7D32) : const Color(0xFFE53935);
    final data = raw['data'];
    final map = data is Map ? Map<String, dynamic>.from(data) : const <String, dynamic>{};

    final txId = map['transaction_id']?.toString();
    final customerName = map['customer_name']?.toString();
    final customerEmail = map['customer_email']?.toString();
    final total = map['total_amount']?.toString();
    final issuedAt = MytTime.formatFromString(map['issued_at']?.toString(), fallback: '-');

    final hasInfo = (txId != null && txId.isNotEmpty) || (customerName != null && customerName.isNotEmpty);

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF121815),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(valid ? Icons.verified_rounded : Icons.error_rounded, color: color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      valid ? 'Valid – Allow Exit' : 'Invalid – Block Exit',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                ),
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                ),
              ),
              if (hasInfo) ...[
                const SizedBox(height: 12),
                const Text(
                  'Transaction Info',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                _kv('Transaction ID', txId),
                _kv('Customer', customerName),
                _kv('Email', customerEmail),
                _kv('Total', total != null ? 'RM $total' : null),
                _kv('Issued at', issuedAt),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: onScanAgain,
                  child: const Text('Scan Again', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _kv(String k, String? v) {
    if (v == null || v.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              k,
              style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
