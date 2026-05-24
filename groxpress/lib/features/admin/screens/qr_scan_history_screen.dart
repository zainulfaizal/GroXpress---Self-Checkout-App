import 'dart:async';

import 'package:flutter/material.dart';

import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/core/utils/myt_time.dart';
import 'package:groxpress/services/api_service.dart';

class QrScanHistoryScreen extends StatefulWidget {
  const QrScanHistoryScreen({super.key});

  @override
  State<QrScanHistoryScreen> createState() => _QrScanHistoryScreenState();
}

class _QrScanHistoryScreenState extends State<QrScanHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Scan records shown in the history list
  final List<QrScanHistoryItem> _records = [];

  QrScanSummaryToday? _summary;
  Timer? _debounce;

  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _page = 1;

  String _status = 'all';
  String _dateFilter = 'today';
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
    // Load more records when admin scrolls near the bottom
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Detect bottom scrolling for pagination
  void _onScroll() {
    if (!_hasMore || _loading || _loadingMore) return;
    if (!_scrollController.hasClients) return;

    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  // Search scan history by customer, email, or transaction
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      _load(reset: true);
    });
  }

  // Load scan history from Laravel with filters
  Future<void> _load({required bool reset}) async {
    if (_loading) return;

    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _page = 1;
        _records.clear();
        _hasMore = false;
      }
    });

    try {
      final page = await ApiService().qrScanHistory(
        search: _searchController.text,
        status: _status,
        dateFilter: _dateFilter,
        page: _page,
        perPage: 20,
      );

      if (!mounted) return;
      setState(() {
        _summary = page.summaryToday;
        _records.addAll(page.records);
        _hasMore = page.pagination.hasMore;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  // Load next page of scan history
  Future<void> _loadMore() async {
    if (!_hasMore || _loadingMore) return;

    setState(() {
      _loadingMore = true;
      _page += 1;
    });

    try {
      final page = await ApiService().qrScanHistory(
        search: _searchController.text,
        status: _status,
        dateFilter: _dateFilter,
        page: _page,
        perPage: 20,
      );

      if (!mounted) return;
      setState(() {
        _summary = page.summaryToday;
        _records.addAll(page.records);
        _hasMore = page.pagination.hasMore;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _page -= 1;
        _error = e.toString();
      });
    } finally {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  // Filter scan history by status
  void _changeStatus(String value) {
    if (_status == value) return;
    setState(() => _status = value);
    _load(reset: true);
  }

  // Filter scan history by date range
  void _changeDateFilter(String? value) {
    if (value == null || _dateFilter == value) return;
    setState(() => _dateFilter = value);
    _load(reset: true);
  }

  Future<void> _refresh() => _load(reset: true);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('QR Scan History'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryGrid(summary: _summary),
            const SizedBox(height: 14),
            _SearchAndFilters(
              controller: _searchController,
              status: _status,
              dateFilter: _dateFilter,
              onSearchChanged: _onSearchChanged,
              onStatusChanged: _changeStatus,
              onDateFilterChanged: _changeDateFilter,
            ),
            const SizedBox(height: 14),
            if (_error != null) ...[
              _ErrorCard(message: _error!),
              const SizedBox(height: 12),
            ],
            if (_loading && _records.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_records.isEmpty)
              const _EmptyHistory()
            else ...[
              ..._records.map((item) => _HistoryCard(item: item)),
              if (_loadingMore)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_hasMore)
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 24),
                  child: OutlinedButton.icon(
                    onPressed: _loadMore,
                    icon: const Icon(Icons.expand_more_rounded),
                    label: const Text('Load More'),
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.only(top: 8, bottom: 24),
                  child: Center(
                    child: Text(
                      'End of scan history',
                      style: TextStyle(
                        color: AppColors.subtext,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

// Summary cards for today's QR scan results
class _SummaryGrid extends StatelessWidget {
  final QrScanSummaryToday? summary;

  const _SummaryGrid({required this.summary});

  @override
  Widget build(BuildContext context) {
    final s = summary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Today Summary',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _SummaryCard(label: 'Total', value: s?.total ?? 0, icon: Icons.qr_code_scanner_rounded)),
            const SizedBox(width: 10),
            Expanded(child: _SummaryCard(label: 'Valid', value: s?.valid ?? 0, icon: Icons.verified_rounded)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _SummaryCard(label: 'Expired', value: s?.expired ?? 0, icon: Icons.timer_off_rounded)),
            const SizedBox(width: 10),
            Expanded(child: _SummaryCard(label: 'Reused', value: s?.reused ?? 0, icon: Icons.replay_circle_filled_rounded)),
            const SizedBox(width: 10),
            Expanded(child: _SummaryCard(label: 'Invalid', value: s?.invalid ?? 0, icon: Icons.error_rounded)),
          ],
        ),
      ],
    );
  }
}

// One small count card for valid, expired, reused, or invalid scans
class _SummaryCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(height: 8),
          Text(
            value.toString(),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

// Search box and filters for scan history
class _SearchAndFilters extends StatelessWidget {
  final TextEditingController controller;
  final String status;
  final String dateFilter;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onStatusChanged;
  final ValueChanged<String?> onDateFilterChanged;

  const _SearchAndFilters({
    required this.controller,
    required this.status,
    required this.dateFilter,
    required this.onSearchChanged,
    required this.onStatusChanged,
    required this.onDateFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search customer, email, transaction ID, amount, status, staff...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: AppColors.bg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: dateFilter,
            decoration: InputDecoration(
              labelText: 'Date filter',
              filled: true,
              fillColor: AppColors.bg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            items: const [
              DropdownMenuItem(value: 'today', child: Text('Today')),
              DropdownMenuItem(value: 'week', child: Text('Last 7 Days')),
              DropdownMenuItem(value: 'month', child: Text('Last 30 Days')),
              DropdownMenuItem(value: 'all', child: Text('All Time')),
            ],
            onChanged: onDateFilterChanged,
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _StatusChip(label: 'All', value: 'all', selected: status == 'all', onSelected: onStatusChanged),
                _StatusChip(label: 'Valid', value: 'valid', selected: status == 'valid', onSelected: onStatusChanged),
                _StatusChip(label: 'Expired', value: 'expired', selected: status == 'expired', onSelected: onStatusChanged),
                _StatusChip(label: 'Reused', value: 'reused', selected: status == 'reused', onSelected: onStatusChanged),
                _StatusChip(label: 'Invalid', value: 'invalid', selected: status == 'invalid', onSelected: onStatusChanged),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Colored label showing scan result status
class _StatusChip extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final ValueChanged<String> onSelected;

  const _StatusChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(value),
        selectedColor: AppColors.primary.withValues(alpha: 0.16),
        labelStyle: TextStyle(
          fontWeight: FontWeight.w800,
          color: selected ? AppColors.primary : AppColors.text,
        ),
      ),
    );
  }
}

// One scan history record card
class _HistoryCard extends StatelessWidget {
  final QrScanHistoryItem item;

  const _HistoryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(item.status);
    final scannedTime = MytTime.formatFromString(item.scannedTime, fallback: '-');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Transaction #${item.transactionId == 0 ? '-' : item.transactionId}',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.status.toUpperCase(),
                  style: TextStyle(color: statusColor, fontWeight: FontWeight.w900, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.message,
            style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          _InfoRow(label: 'Customer', value: item.customerName),
          _InfoRow(label: 'Email', value: item.customerEmail),
          _InfoRow(label: 'Amount', value: 'RM ${item.amount.toStringAsFixed(2)}'),
          _InfoRow(label: 'Payment', value: item.paymentStatus),
          _InfoRow(label: 'Scanned at', value: scannedTime),
          _InfoRow(label: 'Scanned by', value: item.scannedBy),
        ],
      ),
    );
  }

  static Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'valid':
        return const Color(0xFF2E7D32);
      case 'expired':
        return const Color(0xFFF59E0B);
      case 'reused':
        return const Color(0xFF7C3AED);
      case 'invalid':
        return const Color(0xFFE53935);
      default:
        return AppColors.subtext;
    }
  }
}

// Label and value row inside scan history card
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty || value == '-') return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

// Error card for failed history loading
class _ErrorCard extends StatelessWidget {
  final String message;

  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFCDD2)),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w800),
      ),
    );
  }
}

// Shown when no scan records are found
class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 40),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.history_rounded, color: AppColors.primary, size: 42),
          SizedBox(height: 10),
          Text(
            'No scan history found',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          SizedBox(height: 6),
          Text(
            'Try another date filter, status filter, or search keyword.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
