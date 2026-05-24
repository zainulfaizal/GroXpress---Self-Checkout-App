import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/myt_time.dart';
import '../../../../services/api_service.dart';
import 'order_details_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _search = TextEditingController();

  bool _loading = true;
  String _query = '';
  List<TransactionSummary> _orders = const [];

  @override
  void initState() {
    super.initState();

    // Load customer's order history when screen opens
    _load();
  }

  Future<void> _load() async {
    // Request order list from Laravel
    setState(() => _loading = true);
    try {
      final list = await _api.myOrders(page: 1);
      if (!mounted) return;
      setState(() {
        _orders = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load orders: $e')),
      );
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<TransactionSummary> get _filtered {
    // Filter orders by order ID, payment method, or status
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _orders;
    return _orders.where((o) {
      final id = o.id.toString();
      final method = o.paymentMethod.toLowerCase();
      final status = o.paymentStatus.toLowerCase();
      return id.contains(q) || method.contains(q) || status.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order History'),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            // Search field for filtering order history
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search by transaction id / method / status',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text('Your Purchases', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 10),
          // Show loading, empty state, or order cards
          if (_loading) ...[
            const _LoadingList(),
          ] else if (items.isEmpty) ...[
            const _EmptyOrders(),
          ] else ...[
            ...items.map((o) => _OrderCard(
                  order: o,
                  dateText: MytTime.formatDateTime(o.createdAt),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrderDetailsScreen(transactionId: o.id),
                      ),
                    );
                  },
                )),
          ],
        ],
      ),
    );
  }
}

// Card that shows one order summary
class _OrderCard extends StatelessWidget {
  final TransactionSummary order;
  final String dateText;
  final VoidCallback onTap;

  const _OrderCard({
    required this.order,
    required this.dateText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.receipt_long, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Transaction #${order.id}', style: const TextStyle(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(
                    '$dateText • ${order.paymentMethod}',
                    style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('RM ${order.totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(
                  order.paymentStatus.toUpperCase(),
                  style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, color: AppColors.subtext),
          ],
        ),
      ),
    );
  }
}

// Placeholder list while orders are loading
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
            height: 84,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }
}

// Message shown when user has no orders
class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(Icons.receipt_long, size: 64, color: AppColors.subtext),
          SizedBox(height: 12),
          Text('No orders yet', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          SizedBox(height: 6),
          Text('Complete a checkout to see your order history.', style: TextStyle(color: AppColors.subtext)),
        ],
      ),
    );
  }
}