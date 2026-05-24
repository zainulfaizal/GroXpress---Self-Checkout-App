import 'package:flutter/material.dart';
import 'package:groxpress/services/api_service.dart';
import 'package:groxpress/services/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/myt_time.dart';
import '../../customer/support/screens/ticket_chat_screen.dart';

class SupportTicketsScreen extends StatefulWidget {
  const SupportTicketsScreen({super.key});

  @override
  State<SupportTicketsScreen> createState() => _SupportTicketsScreenState();
}

class _SupportTicketsScreenState extends State<SupportTicketsScreen>
    with SingleTickerProviderStateMixin {
  final _search = TextEditingController();
  late final TabController _tabs;

  // Support tickets loaded from Laravel
  Future<List<SupportTicket>>? _future;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);

    _tabs.addListener(() {
      if (_tabs.indexIsChanging) return;
      _refresh();
    });

    // Load tickets when screen opens
    _future = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _tabs.dispose();
    super.dispose();
  }

  String? _statusParam() {
    if (_tabs.index == 1) return 'open';
    if (_tabs.index == 2) return 'in_progress';
    return null;
  }

  // Get support tickets based on search and selected tab
  Future<List<SupportTicket>> _load() async {
    final q = _search.text.trim();
    final status = _statusParam();

    final params = <String, String>{};
    if (q.isNotEmpty) params['q'] = q;
    if (status != null) params['status'] = status;

    final path = params.isEmpty
        ? '/admin/support/tickets'
        : '/admin/support/tickets?${Uri(queryParameters: params).query}';

    final res = await ApiService().get(path, auth: true);

    final d = res['data'];
    if (d is Map && d['data'] is List) {
      return (d['data'] as List)
          .whereType<Map>()
          .map((m) => SupportTicket.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }

    if (d is List) {
      return d
          .whereType<Map>()
          .map((m) => SupportTicket.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }

    return const [];
  }

  // Reload ticket list after update
  void _refresh() {
    setState(() {
      _future = _load();
    });
  }

  // Assign selected support ticket to current admin
  Future<void> _assignToMe(SupportTicket t) async {
    final myId = await AuthStorage.userId();
    if (myId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Missing user id. Login again.')),
      );
      return;
    }

    try {
      await ApiService().patch(
        '/admin/support/tickets/${t.id}/assign',
        {'assigned_to_user_id': myId},
        auth: true,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Assigned ticket #${t.id}')),
      );
      _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  // Change ticket status such as open, in progress, or resolved
  Future<void> _changeStatus(SupportTicket t) async {
    final next = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _StatusPicker(current: t.status),
    );

    if (next == null) return;

    try {
      await ApiService().patch(
        '/admin/support/tickets/${t.id}/status',
        {'status': next},
        auth: true,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status updated')),
      );
      _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  // Open the latest customer message in a simple dialog
  Future<void> _openChat(SupportTicket t) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TicketChatScreen(
          ticketId: t.id,
          title: t.issueType,
          isStaffView: true,
        ),
      ),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Support Tickets'),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  onSubmitted: (_) => _refresh(),
                  decoration: InputDecoration(
                    hintText: 'Search by ticket ID / issue / description...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      onPressed: () {
                        _search.clear();
                        _refresh();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: TabBar(
                    controller: _tabs,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.subtext,
                    indicatorColor: AppColors.primary,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w900),
                    tabs: const [
                      Tab(text: 'All'),
                      Tab(text: 'Open'),
                      Tab(text: 'In Progress'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<SupportTicket>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
                    child: _ErrorCard(message: snap.error.toString(), onRetry: _refresh),
                  );
                }

                final items = snap.data ?? [];
                if (items.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
                    child: const _EmptyCard(),
                  );
                }

                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final t = items[i];
                    return _TicketCard(
                      ticket: t,
                      onAssign: () => _assignToMe(t),
                      onChangeStatus: () => _changeStatus(t),
                      onOpenChat: () => _openChat(t),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Support ticket model used by admin support screen
class SupportTicket {
  final int id;
  final String issueType;
  final String description;
  final String status;
  final String createdAt;
  final String? customerName;
  final String? customerEmail;
  final String? assignedName;

  const SupportTicket({
    required this.id,
    required this.issueType,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.customerName,
    required this.customerEmail,
    required this.assignedName,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final assigned = json['assigned_to'];
    final u = user is Map ? Map<String, dynamic>.from(user) : <String, dynamic>{};
    final a = assigned is Map ? Map<String, dynamic>.from(assigned) : <String, dynamic>{};

    return SupportTicket(
      id: _asInt(json['id']),
      issueType: (json['issue_type'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? 'open').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      customerName: u['name']?.toString(),
      customerEmail: u['email']?.toString(),
      assignedName: a['name']?.toString(),
    );
  }

  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}

// One support ticket card in the list
class _TicketCard extends StatelessWidget {
  final SupportTicket ticket;
  final VoidCallback onAssign;
  final VoidCallback onChangeStatus;
  final VoidCallback onOpenChat;

  const _TicketCard({
    required this.ticket,
    required this.onAssign,
    required this.onChangeStatus,
    required this.onOpenChat,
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

  @override
  Widget build(BuildContext context) {
    final who = ticket.customerName ?? 'Customer';
    final assigned = ticket.assignedName == null
        ? 'Unassigned'
        : 'Assigned: ${ticket.assignedName}';
    final time = MytTime.formatFromString(ticket.createdAt, fallback: '-');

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
            '$who  •  $assigned',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                time,
                style: const TextStyle(
                  color: AppColors.subtext,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              OutlinedButton.icon(
                onPressed: onOpenChat,
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: const Text('Open Chat'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  textStyle: const TextStyle(fontWeight: FontWeight.w900),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              TextButton(
                onPressed: onChangeStatus,
                child: const Text(
                  'Change Status',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onAssign,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                label: const Text('Assign'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  textStyle: const TextStyle(fontWeight: FontWeight.w900),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Bottom sheet option for changing ticket status
class _StatusPicker extends StatelessWidget {
  final String current;
  const _StatusPicker({required this.current});

  @override
  Widget build(BuildContext context) {
    final cur = current.trim().toLowerCase();

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Update Status', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 12),
              _item(context, 'open', 'Open', selected: cur == 'open'),
              _item(context, 'in_progress', 'In Progress', selected: cur == 'in_progress'),
              _item(context, 'resolved', 'Resolved', selected: cur == 'resolved'),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, String value, String label, {required bool selected}) {
    return ListTile(
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
      trailing: selected ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
      onTap: () => Navigator.pop(context, value),
    );
  }
}

// Shown when there are no support tickets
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
      child: const Text(
        'No tickets found.',
        style: TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700),
      ),
    );
  }
}

// Shown when ticket API request fails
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