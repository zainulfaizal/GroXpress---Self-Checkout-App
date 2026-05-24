import 'package:flutter/material.dart';
import 'package:groxpress/services/api_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/myt_time.dart';

import 'manage_products_screen.dart';
import 'support_tickets_screen.dart';
import 'verify_qr_screen.dart';
import 'admin_analytics_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // Dashboard data loaded from Laravel
  Future<Map<String, dynamic>>? _future;

  @override
  void initState() {
    super.initState();
    // Load dashboard summary when screen opens
    _future = _load();
  }

  // Get admin dashboard summary from Laravel
  Future<Map<String, dynamic>> _load() async {
    final res = await ApiService().get('/admin/dashboard', auth: true);
    if (res['data'] is Map) return Map<String, dynamic>.from(res['data']);
    return res;
  }

  // Reload dashboard data after pull refresh or retry
  void _refresh() {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
              child: _ErrorCard(
                message: snap.error.toString(),
                onRetry: _refresh,
              ),
            );
          }

          final data = snap.data ?? {};
          final metrics = (data['metrics'] is Map)
              ? Map<String, dynamic>.from(data['metrics'])
              : <String, dynamic>{};
          final tickets = (data['tickets'] is Map)
              ? Map<String, dynamic>.from(data['tickets'])
              : <String, dynamic>{};

          final totalProducts = (metrics['total_products'] ?? 0).toString();
          final txToday = (metrics['transactions_today'] ?? 0).toString();
          final revenueToday = (metrics['revenue_today'] ?? 0).toString();
          final pendingVerify = (metrics['pending_verifications'] ?? 0).toString();

          final open = (tickets['open'] ?? 0).toString();
          final inProg = (tickets['in_progress'] ?? 0).toString();
          final resolved = (tickets['resolved'] ?? 0).toString();

          final recentList = (tickets['recent'] is List)
              ? (tickets['recent'] as List)
              : const [];

          return ListView(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
            children: [
              Container(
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
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.analytics_outlined, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'View business insights, sales trends, top products, low stock alerts, and support analytics.',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AdminAnalyticsScreen()),
                        );
                      },
                      child: const Text(
                        'Open',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      title: 'Total Products',
                      value: totalProducts,
                      icon: Icons.inventory_2_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      title: 'Transactions Today',
                      value: txToday,
                      icon: Icons.receipt_long_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      title: 'Revenue Today',
                      value: 'RM $revenueToday',
                      icon: Icons.payments_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      title: 'Pending Verifications',
                      value: pendingVerify,
                      icon: Icons.verified_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _ActionCard(
                      title: 'Analytics',
                      subtitle: 'Revenue, products, stock',
                      icon: Icons.bar_chart_rounded,
                      tint: const Color(0xFFEAF3FF),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AdminAnalyticsScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionCard(
                      title: 'Manage Products',
                      subtitle: 'Edit price & stock',
                      icon: Icons.inventory_2_outlined,
                      tint: const Color(0xFFE9F7EF),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ManageProductsScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _ActionCard(
                      title: 'Verify Exit QR',
                      subtitle: 'Scan customer QR',
                      icon: Icons.qr_code_scanner,
                      tint: const Color(0xFFEAF3FF),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const VerifyQrScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionCard(
                      title: 'Support Tickets',
                      subtitle: 'View & resolve',
                      icon: Icons.support_agent_outlined,
                      tint: const Color(0xFFFFF4E6),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SupportTicketsScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Support Tickets',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SupportTicketsScreen()),
                      );
                    },
                    child: const Text(
                      'View All',
                      style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _TicketStat(label: 'Open', value: open)),
                        const SizedBox(width: 10),
                        Expanded(child: _TicketStat(label: 'In Progress', value: inProg)),
                        const SizedBox(width: 10),
                        Expanded(child: _TicketStat(label: 'Resolved', value: resolved)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    if (recentList.isEmpty)
                      const Text(
                        'No recent tickets.',
                        style: TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700),
                      )
                    else
                      ...recentList.take(3).map((e) {
                        final m = (e is Map) ? Map<String, dynamic>.from(e) : <String, dynamic>{};
                        final id = m['id']?.toString() ?? '-';
                        final title = (m['issue_type'] ?? 'Ticket').toString();
                        final status = (m['status'] ?? 'open').toString();
                        final time = MytTime.formatFromString(m['created_at']?.toString(), fallback: '-');
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _RecentTicketRow(
                            id: '#$id',
                            title: title,
                            status: _statusLabel(status),
                            time: time,
                          ),
                        );
                      }).toList(),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _statusLabel(String raw) {
    final s = raw.trim().toLowerCase();
    if (s == 'in_progress') return 'In Progress';
    if (s == 'resolved') return 'Resolved';
    return 'Open';
  }
}

// Error card shown when dashboard API fails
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
        children: [
          const Text('Failed to load dashboard', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(message, style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w600)),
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
}

// Small summary card for revenue, orders, products, and tickets
class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Shortcut card to open important admin functions
class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w600, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.subtext),
          ],
        ),
      ),
    );
  }
}

// Shows support ticket count by status
class _TicketStat extends StatelessWidget {
  final String label;
  final String value;

  const _TicketStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700, fontSize: 12)),
        ],
      ),
    );
  }
}

// Shows latest support tickets on the dashboard
class _RecentTicketRow extends StatelessWidget {
  final String id;
  final String title;
  final String status;
  final String time;

  const _RecentTicketRow({
    required this.id,
    required this.title,
    required this.status,
    required this.time,
  });

  Color _statusColor() {
    switch (status) {
      case 'Open':
        return const Color(0xFFE53935);
      case 'In Progress':
        return const Color(0xFFFB8C00);
      default:
        return const Color(0xFF2E7D32);
    }
  }

  Color _statusBg() {
    switch (status) {
      case 'Open':
        return const Color(0xFFFFEBEE);
      case 'In Progress':
        return const Color(0xFFFFF3E0);
      default:
        return const Color(0xFFE8F5E9);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$id  •  $title', style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(time, style: const TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w600, fontSize: 12)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _statusBg(),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            status,
            style: TextStyle(
              color: _statusColor(),
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}