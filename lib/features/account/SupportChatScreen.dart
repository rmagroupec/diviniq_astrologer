// lib/features/account/SupportChatScreen.dart
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────
// ── Zero logic changes ────────────────────────────────────────────────────────

import 'dart:convert';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

// ─── Models ───────────────────────────────────────────────────────────────────

class SupportTicket {
  final String id;
  final String ticketNo;
  final String category;
  final String subject;
  final String message;
  final String status;
  final String adminReply;
  final String createdAt;

  const SupportTicket({
    required this.id,
    required this.ticketNo,
    required this.category,
    required this.subject,
    required this.message,
    required this.status,
    required this.adminReply,
    required this.createdAt,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> j) => SupportTicket(
        id        : j['id']?.toString()          ?? '',
        ticketNo  : j['ticket_no']?.toString()   ?? '',
        category  : j['category']?.toString()    ?? 'Other',
        subject   : j['subject']?.toString()     ?? '',
        message   : j['message']?.toString()     ?? '',
        status    : j['status']?.toString()      ?? 'Open',
        adminReply: j['admin_reply']?.toString() ?? '',
        createdAt : j['created_at']?.toString()  ?? '',
      );
}

class SupportMessage {
  final String id;
  final String senderType;
  final String message;
  final String createdAt;

  const SupportMessage({
    required this.id,
    required this.senderType,
    required this.message,
    required this.createdAt,
  });

  factory SupportMessage.fromJson(Map<String, dynamic> j) => SupportMessage(
        id        : j['id']?.toString()          ?? '',
        senderType: j['sender_type']?.toString() ?? 'admin',
        message   : j['message']?.toString()     ?? '',
        createdAt : j['created_at']?.toString()  ?? '',
      );

  bool get isAstrologer => senderType == 'astrologer';
}

// ─── Service ──────────────────────────────────────────────────────────────────

class _SupportService {
  static const String _base = 'https://admin.astrogurujii.com/';
  final _storage = const FlutterSecureStorage();

  Future<Map<String, String>> _headers() async {
    final token = await _storage.read(key: 'auth_token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> _post(String endpoint, Map<String, dynamic> body) async {
    final response = await http
        .post(Uri.parse('$_base$endpoint'), headers: await _headers(), body: jsonEncode(body))
        .timeout(const Duration(seconds: 30));
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<SupportTicket>> fetchTickets() async {
    final data = await _post('astrologer_api/support_ticket_list', {});
    if (data['result'] == true) {
      return (data['data'] as List? ?? []).map((e) => SupportTicket.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception(data['message'] ?? 'Failed to load tickets');
  }

  Future<SupportTicket> createTicket({required String subject, required String message, String category = 'Other'}) async {
    final data = await _post('astrologer_api/support_ticket_create', {'subject': subject, 'message': message, 'category': category});
    if (data['result'] == true) {
      return SupportTicket.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception(data['message'] ?? 'Failed to create ticket');
  }

  Future<({SupportTicket ticket, List<SupportMessage> messages})> fetchMessages(String ticketId) async {
    final data = await _post('astrologer_api/support_ticket_messages', {'ticket_id': ticketId});
    if (data['result'] == true) {
      final inner = data['data'] as Map<String, dynamic>;
      return (
        ticket  : SupportTicket.fromJson(inner['ticket'] as Map<String, dynamic>),
        messages: (inner['messages'] as List? ?? []).map((e) => SupportMessage.fromJson(e as Map<String, dynamic>)).toList(),
      );
    }
    throw Exception(data['message'] ?? 'Failed to load messages');
  }

  Future<void> sendReply(String ticketId, String message) async {
    final data = await _post('astrologer_api/support_ticket_reply', {'ticket_id': ticketId, 'message': message});
    if (data['result'] != true) {
      throw Exception(data['message'] ?? 'Send failed');
    }
  }
}

// ─── SupportChatScreen ────────────────────────────────────────────────────────

class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({super.key});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _service = _SupportService();

  List<SupportTicket> _tickets = [];
  bool    _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final tickets = await _service.fetchTickets();
      if (!mounted) return;
      setState(() { _tickets = tickets; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error   = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _showCreateSheet() {
    final c           = context.colors;
    final subjectCtrl = TextEditingController();
    final messageCtrl = TextEditingController();

    showModalBottomSheet(
      context           : context,
      isScrollControlled: true,
      backgroundColor   : Colors.transparent,
      builder           : (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheet) {
            bool sending = false;

            Future<void> submit() async {
              final subject = subjectCtrl.text.trim();
              final message = messageCtrl.text.trim();
              if (subject.isEmpty || message.isEmpty) return;
              setSheet(() => sending = true);
              try {
                await _service.createTicket(subject: subject, message: message);
                if (!mounted) return;
                Navigator.of(sheetCtx).pop();
                _load();
              } catch (e) {
                setSheet(() => sending = false);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content        : Text(e.toString().replaceFirst('Exception: ', '')),
                  backgroundColor: AppTheme.divinMagenta,
                  behavior       : SnackBarBehavior.floating,
                  margin         : const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ));
              }
            }

            return Container(
              decoration: BoxDecoration(
                color       : c.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize      : MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(width: 40, height: 4, decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2))),
                  ),
                  SizedBox(height: FigmaSize.h(16)),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.divinPurple, Color(0xFF5B2569)]),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange])),
                          child: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: 12),
                        const Text('New Support Ticket', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
                      ],
                    ),
                  ),
                  SizedBox(height: FigmaSize.h(18)),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(color: c.toggleBg, borderRadius: BorderRadius.circular(14)),
                    child: TextField(
                      controller     : subjectCtrl,
                      textInputAction: TextInputAction.next,
                      style          : TextStyle(color: c.text),
                      decoration: InputDecoration(
                        hintText : 'Subject',
                        hintStyle: TextStyle(color: c.subText),
                        border   : InputBorder.none,
                        isDense  : true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  SizedBox(height: FigmaSize.h(14)),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: c.toggleBg, borderRadius: BorderRadius.circular(14)),
                    child: TextField(
                      controller     : messageCtrl,
                      maxLines       : 4,
                      textInputAction: TextInputAction.done,
                      style          : TextStyle(color: c.text),
                      decoration: InputDecoration(
                        hintText : 'Describe your issue...',
                        hintStyle: TextStyle(color: c.subText),
                        border   : InputBorder.none,
                        isDense  : true,
                      ),
                    ),
                  ),
                  SizedBox(height: FigmaSize.h(22)),

                  SizedBox(
                    width : double.infinity,
                    height: 52,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: sending ? null : const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                        color: sending ? c.toggleBg : null,
                        boxShadow: sending ? null : [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))],
                      ),
                      child: ElevatedButton(
                        onPressed: sending ? null : submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: sending
                            ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: c.subText))
                            : const Text('Submit', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        elevation: 0,
        title: const Text('Support Chat', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppTheme.divinPurple,
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.divinPurple, Color(0xFF5B2569)]),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(child: _buildList(c)),
          Padding(
            padding: EdgeInsets.all(FigmaSize.w(16)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Data shown for last 3 days only', style: TextStyle(color: c.subText, fontSize: FigmaSize.w(12.5))),
                SizedBox(height: FigmaSize.h(14)),
                SizedBox(
                  width : double.infinity,
                  height: 52,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                      boxShadow: [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _showCreateSheet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.add_comment_rounded, size: 20),
                      label: const Text('Create New Chat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(AppColors c) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: AppTheme.divinPurple));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 72, height: 72, decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.divinMagenta.withOpacity(0.10)),
              child: Icon(Icons.error_outline_rounded, color: AppTheme.divinMagenta, size: 32)),
            SizedBox(height: FigmaSize.h(14)),
            Text(_error!, style: TextStyle(color: c.text, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
            SizedBox(height: FigmaSize.h(14)),
            TextButton.icon(
              onPressed: _load,
              icon : Icon(Icons.refresh_rounded, color: AppTheme.divinPurple),
              label: Text('Retry', style: TextStyle(color: AppTheme.divinPurple, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
    }
    if (_tickets.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.16)])),
              child: Icon(Icons.support_agent_rounded, size: 34, color: AppTheme.divinPurple),
            ),
            SizedBox(height: FigmaSize.h(16)),
            Text('No tickets in the last 3 days', style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 14)),
            SizedBox(height: FigmaSize.h(4)),
            Text('Tap "Create New Chat" to raise one', style: TextStyle(color: c.subText, fontSize: 12.5)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      color    : AppTheme.divinPurple,
      child    : ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(14), vertical: FigmaSize.h(10)),
        itemCount  : _tickets.length,
        itemBuilder: (_, i) {
          final t = _tickets[i];
          return GestureDetector(
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => TicketDetailScreen(ticket: t)));
              _load();
            },
            child: TicketTile(
              ticketNo: t.ticketNo,
              message : t.message,
              dateTime: t.createdAt,
              status  : t.status,
              isOpen  : t.status == 'Open',
            ),
          );
        },
      ),
    );
  }
}

// ─── TicketTile ───────────────────────────────────────────────────────────────

class TicketTile extends StatelessWidget {
  final String ticketNo;
  final String message;
  final String dateTime;
  final String status;
  final bool   isOpen;

  const TicketTile({
    super.key,
    required this.ticketNo,
    required this.message,
    required this.dateTime,
    required this.status,
    required this.isOpen,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      margin: EdgeInsets.only(bottom: FigmaSize.h(12)),
      padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(15), vertical: FigmaSize.h(14)),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border),
        boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: c.toggleBg, borderRadius: BorderRadius.circular(8)),
                child: Text('#$ticketNo', style: TextStyle(fontSize: FigmaSize.w(11), fontWeight: FontWeight.w700, color: AppTheme.divinPurple)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: isOpen ? [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)] : [AppTheme.divinMagenta, AppTheme.divinPurple]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(status, style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          SizedBox(height: FigmaSize.h(10)),
          Text(message, style: TextStyle(fontSize: FigmaSize.w(14), fontWeight: FontWeight.w600, color: c.text)),
          SizedBox(height: FigmaSize.h(8)),
          Text(dateTime, style: TextStyle(color: c.subText, fontSize: FigmaSize.w(11.5))),
        ],
      ),
    );
  }
}

// ─── TicketDetailScreen ───────────────────────────────────────────────────────

class TicketDetailScreen extends StatefulWidget {
  final SupportTicket ticket;
  const TicketDetailScreen({super.key, required this.ticket});

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  final _service    = _SupportService();
  final _msgCtrl    = TextEditingController();
  final _scrollCtrl = ScrollController();

  List<SupportMessage> _messages = [];
  late SupportTicket   _ticket;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _ticket = widget.ticket;
    _loadMessages();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final result = await _service.fetchMessages(_ticket.id);
      if (!mounted) return;
      setState(() {
        _ticket   = result.ticket;
        _messages = result.messages;
        _loading  = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _service.sendReply(_ticket.id, text);
      _msgCtrl.clear();
      await _loadMessages();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content        : Text(e.toString().replaceFirst('Exception: ', '')),
        backgroundColor: AppTheme.divinMagenta,
        behavior       : SnackBarBehavior.floating,
        margin         : const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c        = context.colors;
    final isClosed = _ticket.status == 'Closed';

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.divinPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.divinPurple, Color(0xFF5B2569)]),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_ticket.ticketNo, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
            Text(_ticket.subject, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14, top: 8, bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: isClosed ? [AppTheme.divinMagenta, AppTheme.divinPurple] : [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(_ticket.status, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessages(c)),
          isClosed ? _closedBanner(c) : _inputBar(c),
        ],
      ),
    );
  }

  Widget _buildMessages(AppColors c) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: AppTheme.divinPurple));
    }
    if (_messages.isEmpty) {
      return Center(child: Text('No messages yet', style: TextStyle(color: c.subText)));
    }
    return ListView.builder(
      controller : _scrollCtrl,
      padding    : const EdgeInsets.all(14),
      itemCount  : _messages.length,
      itemBuilder: (_, i) => _MessageBubble(_messages[i]),
    );
  }

  Widget _inputBar(AppColors c) {
    return Container(
      color  : c.surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 14),
      child  : Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(color: c.toggleBg, borderRadius: BorderRadius.circular(24)),
              child: TextField(
                controller     : _msgCtrl,
                textInputAction: TextInputAction.send,
                onSubmitted    : (_) => _send(),
                style          : TextStyle(color: c.text),
                decoration: InputDecoration(
                  hintText      : 'Type a message…',
                  hintStyle     : TextStyle(color: c.subText),
                  border        : InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
              boxShadow: [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))],
            ),
            child: _sending
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                  )
                : IconButton(icon: const Icon(Icons.send_rounded, color: Colors.white), onPressed: _send),
          ),
        ],
      ),
    );
  }

  Widget _closedBanner(AppColors c) {
    return Container(
      width  : double.infinity,
      padding: EdgeInsets.all(FigmaSize.w(13)),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppTheme.divinOrange.withOpacity(0.14), AppTheme.divinGolden.withOpacity(0.10)]),
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_rounded, size: 15, color: AppTheme.divinOrange),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'This ticket is closed. Create a new ticket to get support.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.text, fontSize: FigmaSize.w(12.5), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Message bubble ───────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final SupportMessage msg;
  const _MessageBubble(this.msg);

  @override
  Widget build(BuildContext context) {
    final c    = context.colors;
    final isMe = msg.isAstrologer;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child    : Container(
        margin: EdgeInsets.only(
          top   : FigmaSize.h(4),
          bottom: FigmaSize.h(4),
          left  : isMe ? FigmaSize.w(48) : 0,
          right : isMe ? 0 : FigmaSize.w(48),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: isMe ? const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)]) : null,
          color: isMe ? null : c.toggleBg,
          borderRadius: BorderRadius.only(
            topLeft    : const Radius.circular(16),
            topRight   : const Radius.circular(16),
            bottomLeft : Radius.circular(isMe ? 16 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 16),
          ),
          boxShadow: isMe ? [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 3))] : null,
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(isMe ? 'You' : 'Support', style: TextStyle(fontSize: FigmaSize.w(10.5), fontWeight: FontWeight.w700, color: isMe ? Colors.white.withOpacity(0.75) : c.subText)),
            SizedBox(height: FigmaSize.h(4)),
            Text(msg.message, style: TextStyle(fontSize: FigmaSize.w(14), color: isMe ? Colors.white : c.text)),
            SizedBox(height: FigmaSize.h(4)),
            Text(msg.createdAt, style: TextStyle(fontSize: FigmaSize.w(10), color: isMe ? Colors.white.withOpacity(0.6) : c.subText)),
          ],
        ),
      ),
    );
  }
}