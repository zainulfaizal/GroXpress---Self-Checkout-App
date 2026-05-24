import 'package:flutter/material.dart';
import 'package:groxpress/services/api_service.dart';
import 'package:groxpress/services/auth_storage.dart';
import '../../../../core/theme/app_colors.dart';

class TicketChatScreen extends StatefulWidget {
  final int ticketId;
  final String? title;
  final bool isStaffView;

  const TicketChatScreen({
    super.key,
    required this.ticketId,
    this.title,
    this.isStaffView = false,
  });

  @override
  State<TicketChatScreen> createState() => _TicketChatScreenState();
}

class _TicketChatScreenState extends State<TicketChatScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _message = TextEditingController();

  bool _loading = true;
  bool _sending = false;

  String _ticketStatus = 'open';
  String _issueType = '';
  String _description = '';
  String? _assignedName;

  int? _myUserId;
  List<TicketMessage> _messages = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    try {
      final myId = await AuthStorage.userId();
      final res = await _api.get('/support/tickets/${widget.ticketId}/messages', auth: true);

      final msgs = res['data'];
      final ticket = res['ticket'];
      final assigned = res['assigned_to'];

      final parsedMessages = (msgs is List)
          ? msgs
              .whereType<Map>()
              .map((m) => TicketMessage.fromJson(Map<String, dynamic>.from(m)))
              .toList()
          : <TicketMessage>[];

      if (!mounted) return;

      setState(() {
        _myUserId = myId;
        _messages = parsedMessages;
        _ticketStatus = (ticket is Map ? (ticket['status'] ?? 'open') : 'open').toString();
        _issueType = (ticket is Map ? (ticket['issue_type'] ?? widget.title ?? '') : (widget.title ?? '')).toString();
        _description = (ticket is Map ? (ticket['description'] ?? '') : '').toString();
        _assignedName = assigned is Map ? assigned['name']?.toString() : null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load chat: $e')),
      );
    }
  }

  Future<void> _send() async {
    final text = _message.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);

    try {
      await _api.post(
        '/support/tickets/${widget.ticketId}/messages',
        {'message': text},
        auth: true,
      );

      _message.clear();
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String get _statusLabel {
    final s = _ticketStatus.trim().toLowerCase();
    if (s == 'in_progress') return 'In Progress';
    if (s == 'resolved') return 'Resolved';
    return 'Open';
  }

  Color _statusColor() {
    switch (_statusLabel) {
      case 'Open':
        return const Color(0xFFE53935);
      case 'In Progress':
        return const Color(0xFFFB8C00);
      default:
        return const Color(0xFF2E7D32);
    }
  }

  Color _statusBg() {
    switch (_statusLabel) {
      case 'Open':
        return const Color(0xFFFFEBEE);
      case 'In Progress':
        return const Color(0xFFFFF3E0);
      default:
        return const Color(0xFFE8F5E9);
    }
  }

  String _fmtTime(String raw) {
    if (raw.trim().isEmpty) return '';
    return raw.replaceAll('T', ' ').split('.').first;
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.title?.trim().isNotEmpty == true) ? widget.title!.trim() : 'Ticket #${widget.ticketId}';

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(title),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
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
                        _issueType.isEmpty ? 'Ticket #${widget.ticketId}' : _issueType,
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
                        _statusLabel,
                        style: TextStyle(
                          color: _statusColor(),
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_description.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _description,
                    style: const TextStyle(
                      color: AppColors.subtext,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if ((_assignedName ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Assigned to: $_assignedName',
                    style: const TextStyle(
                      color: AppColors.subtext,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? const _EmptyMessages()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        itemCount: _messages.length,
                        itemBuilder: (_, i) {
                          final m = _messages[i];
                          final mine = _myUserId != null && m.senderUserId == _myUserId;
                          return _MessageBubble(
                            message: m,
                            mine: mine,
                            timeText: _fmtTime(m.createdAt),
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _message,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Type your message...',
                        filled: true,
                        fillColor: AppColors.bg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _sending ? null : _send,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TicketMessage {
  final int id;
  final int ticketId;
  final int senderUserId;
  final String message;
  final String createdAt;
  final String? senderName;

  const TicketMessage({
    required this.id,
    required this.ticketId,
    required this.senderUserId,
    required this.message,
    required this.createdAt,
    required this.senderName,
  });

  factory TicketMessage.fromJson(Map<String, dynamic> json) {
    final sender = json['sender'];
    final s = sender is Map ? Map<String, dynamic>.from(sender) : <String, dynamic>{};

    return TicketMessage(
      id: _asInt(json['id']),
      ticketId: _asInt(json['ticket_id']),
      senderUserId: _asInt(json['sender_user_id']),
      message: (json['message'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      senderName: s['name']?.toString(),
    );
  }

  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}

class _MessageBubble extends StatelessWidget {
  final TicketMessage message;
  final bool mine;
  final String timeText;

  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.timeText,
  });

  @override
  Widget build(BuildContext context) {
    final bg = mine ? AppColors.primary : Colors.white;
    final fg = mine ? Colors.white : AppColors.text;
    final meta = mine ? Colors.white70 : AppColors.subtext;
    final align = mine ? CrossAxisAlignment.end : CrossAxisAlignment.start;

    return Column(
      crossAxisAlignment: align,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: mine ? null : Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: align,
            children: [
              if ((message.senderName ?? '').trim().isNotEmpty) ...[
                Text(
                  message.senderName!,
                  style: TextStyle(
                    color: meta,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                message.message,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                timeText,
                style: TextStyle(
                  color: meta,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyMessages extends StatelessWidget {
  const _EmptyMessages();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline_rounded, size: 56, color: AppColors.subtext),
            SizedBox(height: 12),
            Text(
              'No messages yet',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            SizedBox(height: 6),
            Text(
              'Start the conversation below.',
              style: TextStyle(color: AppColors.subtext, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}