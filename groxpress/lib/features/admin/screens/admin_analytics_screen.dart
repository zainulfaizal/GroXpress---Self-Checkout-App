import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/services/api_service.dart';

class AdminAnalyticsScreen extends StatefulWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  State<AdminAnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends State<AdminAnalyticsScreen> {
  // Analytics data loaded from Laravel
  Future<AdminAnalytics>? _future;

  @override
  void initState() {
    super.initState();
    // Load analytics when screen opens
    _future = ApiService().adminAnalytics();
  }

  // Reload analytics data
  void _refresh() {
    setState(() {
      _future = ApiService().adminAnalytics();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Admin Analytics'),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<AdminAnalytics>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  snap.error.toString(),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final data = snap.data;
          if (data == null) {
            return const Center(child: Text('No analytics data'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
  children: [
    Expanded(
      child: _StatCard(
        title: 'Total Revenue (All Time)',
        value: 'RM ${data.summary.totalRevenue.toStringAsFixed(2)}',
        icon: Icons.payments_outlined,
      ),
    ),
    const SizedBox(width: 12),
    Expanded(
      child: _StatCard(
        title: 'Total Orders (All Time)',
        value: data.summary.totalOrders.toString(),
        icon: Icons.receipt_long_outlined,
      ),
    ),
  ],
),
const SizedBox(height: 12),

_StatCard(
  title: 'Average Order Value (All Time)',
  value: 'RM ${data.summary.averageOrderValue.toStringAsFixed(2)}',
  icon: Icons.analytics_outlined,
),
const SizedBox(height: 12),

Row(
  children: [
    Expanded(
      child: _StatCard(
        title: 'Weekly AOV',
        value: 'RM ${data.summary.weeklyAverageOrderValue.toStringAsFixed(2)}',
        icon: Icons.calendar_view_week_outlined,
      ),
    ),
    const SizedBox(width: 12),
    Expanded(
      child: _StatCard(
        title: 'Monthly AOV',
        value: 'RM ${data.summary.monthlyAverageOrderValue.toStringAsFixed(2)}',
        icon: Icons.calendar_month_outlined,
      ),
    ),
  ],
),
const SizedBox(height: 16),

              _SectionCard(
                title: 'Revenue Trend (7 days)',
                child: _MiniBarChart(
                  values: data.revenueTrend.map((e) => e.revenue).toList(),
                  labels: data.revenueTrend.map((e) {
                    if (e.date.length >= 10) {
                      return e.date.substring(5);
                    }
                    return e.date;
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              _SectionCard(
                title: 'Top Products',
                child: data.topProducts.isEmpty
                    ? const Text('No sales data yet')
                    : _TopProductsAnalytics(products: data.topProducts),
              ),
              const SizedBox(height: 16),

              _SectionCard(
                title: 'Payment Breakdown',
                child: data.paymentBreakdown.isEmpty
                    ? const Text('No payment data yet')
                    : _PaymentAnalytics(payments: data.paymentBreakdown),
              ),
              const SizedBox(height: 16),

              _SectionCard(
                title: 'Low Stock Alerts',
                child: Column(
                  children: data.lowStockProducts.isEmpty
                      ? [const Text('No low stock alerts')]
                      : data.lowStockProducts.map((p) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              p.name,
                              style: const TextStyle(fontWeight: FontWeight.w900),
                            ),
                            subtitle: Text('${p.category} • ${p.barcode}'),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEBEE),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Stock ${p.stock}',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              _SectionCard(
                title: 'Support Ticket Summary',
                child: Column(
                  children: [
                    _SupportRow(label: 'Open', value: data.supportSummary.open),
                    _SupportRow(label: 'In Progress', value: data.supportSummary.inProgress),
                    _SupportRow(label: 'Resolved', value: data.supportSummary.resolved),
                    _SupportRow(label: 'Total', value: data.supportSummary.total),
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

// Shows most purchased products and explains tie situation
class _TopProductsAnalytics extends StatelessWidget {
  final List<TopProductMetric> products;

  const _TopProductsAnalytics({
    required this.products,
  });

  @override
  Widget build(BuildContext context) {
    final chartItems = products
        .take(6)
        .map(
          (p) => _PieItem(
            label: p.name,
            value: p.totalQty.toDouble(),
          ),
        )
        .where((p) => p.value > 0)
        .toList();

    final tieNote = _productTieNote(products);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _InfoBox(
          text:
              'Top product is chosen based on highest quantity sold. If products are tied, revenue and recent sales are used as tie-breakers.',
        ),
        const SizedBox(height: 14),
        if (chartItems.isNotEmpty) ...[
          _SimplePieChart(items: chartItems),
          const SizedBox(height: 14),
        ],
        ...products.map((p) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              p.name,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            subtitle: Text('${p.category} • Sold: ${p.totalQty} • Stock: ${p.stock}'),
            trailing: Text(
              'RM ${p.totalRevenue.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          );
        }),
        if (tieNote != null) ...[
          const SizedBox(height: 10),
          _TieNote(text: tieNote),
        ],
      ],
    );
  }

  String? _productTieNote(List<TopProductMetric> products) {
    if (products.length < 2) return null;

    final selected = products.first;
    final tiedByQty = products.where((p) => p.totalQty == selected.totalQty).toList();

    if (tiedByQty.length < 2) return null;

    final highestRevenue = tiedByQty
        .map((p) => p.totalRevenue)
        .reduce((a, b) => a > b ? a : b);

    final highestRevenueProducts =
        tiedByQty.where((p) => p.totalRevenue == highestRevenue).toList();

    if (selected.totalRevenue == highestRevenue && highestRevenueProducts.length == 1) {
      return 'Several products have the same sold quantity. ${selected.name} was selected because it generated the highest revenue among the tied products.';
    }

    return 'Several products have the same sold quantity. ${selected.name} was selected after applying the tie-breaker rules: highest revenue, most recent sale, then alphabetical product name.';
  }
}

// Shows payment method usage from completed orders
class _PaymentAnalytics extends StatelessWidget {
  final List<PaymentBreakdownItem> payments;

  const _PaymentAnalytics({
    required this.payments,
  });

  @override
  Widget build(BuildContext context) {
    final chartItems = payments
        .take(6)
        .map(
          (p) => _PieItem(
            label: p.paymentMethod,
            value: p.count.toDouble(),
          ),
        )
        .where((p) => p.value > 0)
        .toList();

    final tieNote = _paymentTieNote(payments);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _InfoBox(
          text:
              'Top payment method is chosen based on highest usage count. If payment methods are tied, total amount paid and recent usage are used as tie-breakers.',
        ),
        const SizedBox(height: 14),
        if (chartItems.isNotEmpty) ...[
          _SimplePieChart(items: chartItems),
          const SizedBox(height: 14),
        ],
        ...payments.map((p) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              p.paymentMethod,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            subtitle: Text('${p.count} order(s)'),
            trailing: Text(
              'RM ${p.total.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          );
        }),
        if (tieNote != null) ...[
          const SizedBox(height: 10),
          _TieNote(text: tieNote),
        ],
      ],
    );
  }

  String? _paymentTieNote(List<PaymentBreakdownItem> payments) {
    if (payments.length < 2) return null;

    final selected = payments.first;
    final tiedByCount =
        payments.where((p) => p.count == selected.count).toList();

    if (tiedByCount.length < 2) return null;

    final highestAmount =
        tiedByCount.map((p) => p.total).reduce((a, b) => a > b ? a : b);

    final highestAmountMethods =
        tiedByCount.where((p) => p.total == highestAmount).toList();

    if (selected.total == highestAmount && highestAmountMethods.length == 1) {
      return 'Several payment methods have the same usage count. ${selected.paymentMethod} was selected because it generated the highest total amount among the tied payment methods.';
    }

    return 'Several payment methods have the same usage count. ${selected.paymentMethod} was selected after applying the tie-breaker rules: highest total amount, most recent usage, then alphabetical payment method name.';
  }
}

// Reusable analytics summary card
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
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
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.subtext,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Reusable white card for each analytics section
class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.child,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

// Support ticket row used in analytics summary
class _SupportRow extends StatelessWidget {
  final String label;
  final int value;

  const _SupportRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          const Spacer(),
          Text(value.toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

// Simple bar chart without external chart package
class _MiniBarChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;

  const _MiniBarChart({
    required this.values,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    final maxValue = values.isEmpty ? 1.0 : values.reduce((a, b) => a > b ? a : b);
    final safeMax = maxValue <= 0 ? 1.0 : maxValue;

    return SizedBox(
      height: 180,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(values.length, (i) {
          final h = (values[i] / safeMax) * 110;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    values[i].toStringAsFixed(0),
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: h < 8 ? 8 : h,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    i < labels.length ? labels[i] : '',
                    style: const TextStyle(fontSize: 10, color: AppColors.subtext),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// Small explanation box for panel-friendly notes
class _InfoBox extends StatelessWidget {
  final String text;

  const _InfoBox({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF7F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCFEBDD)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      ),
    );
  }
}

// Note shown when two analytics values have the same count
class _TieNote extends StatelessWidget {
  final String text;

  const _TieNote({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFE0A3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: Color(0xFFB36B00)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF704500),
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PieItem {
  final String label;
  final double value;

  const _PieItem({
    required this.label,
    required this.value,
  });
}

// Simple pie chart for payment/product distribution
class _SimplePieChart extends StatelessWidget {
  final List<_PieItem> items;

  const _SimplePieChart({
    required this.items,
  });

  static const List<Color> _colors = [
    Color(0xFF2563EB), // blue
    Color(0xFFF97316), // orange
    Color(0xFF16A34A), // green
    Color(0xFF9333EA), // purple
    Color(0xFFE11D48), // rose
    Color(0xFF0891B2), // cyan
    Color(0xFFEAB308), // yellow
    Color(0xFF4F46E5), // indigo
  ];

  @override
  Widget build(BuildContext context) {
    final total = items.fold<double>(0, (sum, item) => sum + item.value);

    if (items.isEmpty || total <= 0) {
      return const Text('No chart data available');
    }

    return Column(
      children: [
        SizedBox(
          height: 190,
          child: Center(
            child: CustomPaint(
              size: const Size(170, 170),
              painter: _PieChartPainter(
                items: items,
                colors: _colors,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Column(
          children: List.generate(items.length, (index) {
            final item = items[index];
            final percent = total <= 0 ? 0 : (item.value / total) * 100;
            final color = _colors[index % _colors.length];

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    '${percent.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      color: AppColors.subtext,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

// Custom painter draws the pie chart sections
class _PieChartPainter extends CustomPainter {
  final List<_PieItem> items;
  final List<Color> colors;

  const _PieChartPainter({
    required this.items,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = items.fold<double>(0, (sum, item) => sum + item.value);
    if (total <= 0) return;

    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    double startAngle = -math.pi / 2;

    for (int i = 0; i < items.length; i++) {
      final sweepAngle = (items[i].value / total) * math.pi * 2;
      paint.color = colors[i % colors.length];
      canvas.drawArc(rect, startAngle, sweepAngle, true, paint);
      startAngle += sweepAngle;
    }

    final centerPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white
      ..isAntiAlias = true;

    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.26,
      centerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) {
    return oldDelegate.items != items || oldDelegate.colors != colors;
  }
}