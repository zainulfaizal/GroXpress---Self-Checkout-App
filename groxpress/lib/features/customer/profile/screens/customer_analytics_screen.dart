import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/services/api_service.dart';

class CustomerAnalyticsScreen extends StatefulWidget {
  const CustomerAnalyticsScreen({super.key});

  @override
  State<CustomerAnalyticsScreen> createState() => _CustomerAnalyticsScreenState();
}

class _CustomerAnalyticsScreenState extends State<CustomerAnalyticsScreen> {
  Future<CustomerAnalytics>? _future;

  @override
  void initState() {
    super.initState();

    // Load customer analytics from Laravel
    _future = ApiService().customerAnalytics();
  }

  void _refresh() {
    // Reload latest analytics data
    setState(() {
      _future = ApiService().customerAnalytics();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('My Analytics'),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      // FutureBuilder shows loading, error, or analytics result
      body: FutureBuilder<CustomerAnalytics>(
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
                      title: 'Total Spent',
                      value: 'RM ${data.summary.totalSpent.toStringAsFixed(2)}',
                      icon: Icons.payments_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      title: 'Order Count',
                      value: data.summary.orderCount.toString(),
                      icon: Icons.receipt_long_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _StatCard(
                title: 'Most Used Payment',
                value: data.summary.mostUsedPaymentMethod,
                icon: Icons.account_balance_wallet_outlined,
              ),
              const SizedBox(height: 12),
              _StatCard(
                title: 'Average Order Value',
                value: 'RM ${data.summary.averageOrderValue.toStringAsFixed(2)}',
                icon: Icons.analytics_outlined,
              ),
              const SizedBox(height: 16),

              // Bar chart for spending trend over time
              _SectionCard(
                title: 'Spending Trend (7 days)',
                child: _MiniBarChart(
                  values: data.spendingTrend.map((e) => e.total).toList(),
                  labels: data.spendingTrend.map((e) {
                    if (e.date.length >= 10) return e.date.substring(5);
                    return e.date;
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // Pie chart for categories bought by the customer
              _SectionCard(
                title: 'Purchased Categories',
                child: data.purchasedCategories.isEmpty
                    ? const Text(
                        'No purchased category data yet. Complete a paid order first to see your most purchased categories.',
                      )
                    : _PurchasedCategoryAnalytics(
                        categories: data.purchasedCategories,
                      ),
              ),
              const SizedBox(height: 16),

              // Pie chart for payment methods used
              _SectionCard(
                title: 'Payment Breakdown',
                child: data.paymentBreakdown.isEmpty
                    ? const Text('No payment breakdown yet')
                    : _PaymentAnalytics(payments: data.paymentBreakdown),
              ),
            ],
          );
        },
      ),
    );
  }
}

// Builds purchased category chart data
class _PurchasedCategoryAnalytics extends StatelessWidget {
  final List<PurchasedCategoryMetric> categories;

  const _PurchasedCategoryAnalytics({
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    final chartItems = categories
        .take(6)
        .map(
          (c) => _PieItem(
            label: c.category,
            value: c.totalQty.toDouble(),
          ),
        )
        .where((c) => c.value > 0)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _InfoBox(
          text:
              'Purchased categories are ranked based on the highest purchased quantity. If categories are tied, total spent and recent purchases are used as tie-breakers.',
        ),
        const SizedBox(height: 14),
        if (chartItems.isNotEmpty) ...[
          _SimplePieChart(items: chartItems),
          const SizedBox(height: 14),
        ],
        ...categories.map((c) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              c.category,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            subtitle: Text('Purchased quantity: ${c.totalQty}'),
            trailing: Text(
              'RM ${c.totalSpent.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          );
        }),
      ],
    );
  }
}

// Builds payment method chart data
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
    // Explain if two payment methods have the same highest count
    if (payments.length < 2) return null;

    final selected = payments.first;
    final tiedByCount = payments.where((p) => p.count == selected.count).toList();

    if (tiedByCount.length < 2) return null;

    final highestAmount = tiedByCount.map((p) => p.total).reduce((a, b) => a > b ? a : b);
    final highestAmountMethods = tiedByCount.where((p) => p.total == highestAmount).toList();

    if (selected.total == highestAmount && highestAmountMethods.length == 1) {
      return 'Several payment methods have the same usage count. ${selected.paymentMethod} was selected because it generated the highest total amount among the tied payment methods.';
    }

    return 'Several payment methods have the same usage count. ${selected.paymentMethod} was selected after applying the tie-breaker rules: highest total amount, most recent usage, then alphabetical payment method name.';
  }
}

// Small summary card used at the top of analytics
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
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

// Simple custom bar chart for spending trend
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

// Simple custom pie chart without using extra chart package
class _SimplePieChart extends StatelessWidget {
  final List<_PieItem> items;

  const _SimplePieChart({
    required this.items,
  });

  static const List<Color> _colors = [
    Color(0xFF2563EB),
    Color(0xFFF97316),
    Color(0xFF16A34A),
    Color(0xFF9333EA),
    Color(0xFFE11D48),
    Color(0xFF0891B2),
    Color(0xFFEAB308),
    Color(0xFF4F46E5),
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
            final percent = (item.value / total) * 100;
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

// Draws the pie chart sections on canvas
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
