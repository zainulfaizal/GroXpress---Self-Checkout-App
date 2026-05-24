import 'package:flutter/material.dart';
import 'package:groxpress/services/api_service.dart';
import '../../../../core/theme/app_colors.dart';
import 'ticket_chat_screen.dart';

class MyTicketsScreen extends StatefulWidget {
  const MyTicketsScreen({super.key});

  @override
  State<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends State<MyTicketsScreen> {
  final ApiService _api = ApiService();
  Future<List<CustomerTicket>>? _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<CustomerTicket>> _load() async {
    final res = await _api.get('/support/tickets', auth: true);
    final data = res['data'];

    if (data is List) {
      return data
          .whereType<Map>()
          .map((m) => CustomerTicket.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }

    return const [];
  }

  void _refresh() {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('My Tickets'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<CustomerTicket>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
              child: _ErrorCard(
                message: snap.error.toString(),
                onRetry: _refresh,
              ),
            );
          }

          final items = snap.data ?? [];
          if (items.isEmpty) {
            return Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
              child: const _EmptyCard(),
            );
          }

          return ListView.separated(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final t = items[i];
              return _TicketCard(
                ticket: t,
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TicketChatScreen(
                        ticketId: t.id,
                        title: t.issueType,
                        isStaffView: false,
                      ),
                    ),
                  );
                  _refresh();
                },
              );
            },
          );
        },
      ),
    );
  }
}

class CustomerTicket {
  final int id;
  final String issueType;
  final String description;
  final String status;
  final String createdAt;
  final String? assignedName;

  const CustomerTicket({
    required this.id,
    required this.issueType,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.assignedName,
  });

  factory CustomerTicket.fromJson(Map<String, dynamic> json) {
    final assigned = json['assigned_to'];
    final a = assigned is Map ? Map<String, dynamic>.from(assigned) : <String, dynamic>{};

    return CustomerTicket(
      id: _asInt(json['id']),
      issueType: (json['issue_type'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? 'open').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      assignedName: a['name']?.toString(),
    );
  }

  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}

class _TicketCard extends StatelessWidget {
  final CustomerTicket ticket;
  final VoidCallback onTap;

  const _TicketCard({
    required this.ticket,
    required this.onTap,
  });

  String get statusLabel {
    final s = ticket.status.trim().toLowerCase();
    if (s == 'in_progress') return 'In Progress';
    if (s == 'resolved') return 'Resolved';
    return 'Open';
  }

  Color _statusColor() {
    switch (statusLabel) {
      case 'Open':
        return const Color(0xFFE53935);
      case 'In Progress':
        return const Color(0xFFFB8C00);
      default:
        return const Color(0xFF2E7D32);
    }
  }

  Color _statusBg() {
    switch (statusLabel) {
      case 'Open':
        return const Color(0xFFFFEBEE);
      case 'In Progress':
        return const Color(0xFFFFF3E0);
      default:
        return const Color(0xFFE8F5E9);
    }
  }

  String _timeText(String raw) {
    if (raw.trim().isEmpty) return '';
    return raw.replaceAll('T', ' ').split('.').first;
  }

  @override
  Widget build(BuildContext context) {
    final assigned = ticket.assignedName == null || ticket.assignedName!.trim().isEmpty
        ? 'Unassigned'
        : 'Assigned: ${ticket.assignedName}';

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('#${ticket.id}', style: const TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ticket.issueType,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900),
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
                    statusLabel,
                    style: TextStyle(
                      color: _statusColor(),
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              assigned,
              style: const TextStyle(
                color: AppColors.subtext,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              ticket.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _timeText(ticket.createdAt),
                    style: const TextStyle(
                      color: AppColors.subtext,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.subtext),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Icon(Icons.support_agent_outlined, size: 52, color: AppColors.subtext),
          SizedBox(height: 10),
          Text(
            'No tickets yet',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          SizedBox(height: 6),
          Text(
            'Create a support ticket from Help Center.',
            style: TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorCard({
    required this.message,
    required this.onRetry,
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
          const Text('Failed to load tickets', style: TextStyle(fontWeight: FontWeight.w900)),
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