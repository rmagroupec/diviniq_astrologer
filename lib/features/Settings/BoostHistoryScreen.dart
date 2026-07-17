// lib/features/Settings/BoostHistoryScreen.dart
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────
// ── Zero logic changes ────────────────────────────────────────────────────────

import 'dart:convert';

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:flutter/material.dart';

// ── Model ─────────────────────────────────────────────────────────────────────

class BoostHistoryItem {
  final String id;
  final String astrologerName;
  final String boostId;
  final String status;      // 'Complete' | 'Active' | 'Pending'
  final String startTime;   // raw ISO / formatted from server
  final String endTime;
  final String serviceType; // 'chat' | 'audio' | 'video'
  final String creationTime;

  const BoostHistoryItem({
    required this.id,
    required this.astrologerName,
    required this.boostId,
    required this.status,
    required this.startTime,
    required this.endTime,
    required this.serviceType,
    required this.creationTime,
  });

  factory BoostHistoryItem.fromJson(Map<String, dynamic> j) =>
      BoostHistoryItem(
        id            : j['_id']?.toString()          ?? j['id']?.toString() ?? '',
        astrologerName: j['astrologer_name']?.toString() ?? 'Astrologer',
        boostId       : j['boost_id']?.toString()     ?? j['_id']?.toString() ?? '',
        status        : j['status']?.toString()        ?? 'Complete',
        startTime     : j['start_time']?.toString()    ?? '',
        endTime       : j['end_time']?.toString()      ?? '',
        serviceType   : j['service_type']?.toString()  ?? j['call_type']?.toString() ?? 'chat',
        creationTime  : j['Created_date']?.toString()  ?? j['created_at']?.toString() ?? '',
      );

  /// Duration string: "02:40 PM - 03:10 PM"
  String get durationLabel {
    final s = _fmtTime(startTime);
    final e = _fmtTime(endTime);
    if (s.isEmpty && e.isEmpty) return '—';
    if (e.isEmpty) return s;
    return '$s - $e';
  }

  /// Creation label: "24 Jun 26, 02:40 PM"
  String get creationLabel => _fmtFull(creationTime);

  static String _fmtTime(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      final h  = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final am = dt.hour >= 12 ? 'PM' : 'AM';
      final m  = dt.minute.toString().padLeft(2, '0');
      return '${h.toString().padLeft(2, '0')}:$m $am';
    } catch (_) {
      return raw;
    }
  }

  static String _fmtFull(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      const mo = ['Jan','Feb','Mar','Apr','May','Jun',
                  'Jul','Aug','Sep','Oct','Nov','Dec'];
      final h  = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final am = dt.hour >= 12 ? 'PM' : 'AM';
      final m  = dt.minute.toString().padLeft(2, '0');
      return '${dt.day} ${mo[dt.month - 1]} ${dt.year % 100}, '
             '${h.toString().padLeft(2, '0')}:$m $am';
    } catch (_) {
      return raw;
    }
  }
}

// ── Screen ────────────────────────────────────────────────────────────────────

class BoostHistoryScreen extends StatefulWidget {
  const BoostHistoryScreen({super.key});

  @override
  State<BoostHistoryScreen> createState() => _BoostHistoryScreenState();
}

class _BoostHistoryScreenState extends State<BoostHistoryScreen> {
  bool                  _loading = true;
  String?               _error;
  List<BoostHistoryItem> _items  = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res  = await ApiClient().post(
        'astrologer_api/boost_history',
        {},
        isAuthRequired: true,
      );
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final list = (body['data'] ?? body['results'] ?? []) as List<dynamic>;
      setState(() {
        _items   = list.map((e) => BoostHistoryItem.fromJson(e)).toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error   = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Boost History', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppTheme.divinPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
            ),
          ),
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.divinPurple))
          : _error != null
              ? _ErrorState(error: _error!, onRetry: _fetch)
              : _items.isEmpty
                  ? _EmptyState(c: c)
                  : RefreshIndicator(
                      onRefresh: _fetch,
                      color    : AppTheme.divinPurple,
                      child    : ListView.builder(
                        padding    : EdgeInsets.symmetric(
                          vertical  : FigmaSize.h(12),
                          horizontal: FigmaSize.w(14),
                        ),
                        itemCount  : _items.length,
                        itemBuilder: (_, i) =>
                            _BoostCard(item: _items[i], c: c),
                      ),
                    ),
    );
  }
}

// ── Boost card ─────────────────────────────────────────────────────────────────

class _BoostCard extends StatelessWidget {
  final BoostHistoryItem item;
  final AppColors        c;

  const _BoostCard({required this.item, required this.c});

  List<Color> get _statusGradient {
    switch (item.status.toLowerCase()) {
      case 'complete': return [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)];
      case 'active'  : return [AppTheme.divinGolden, AppTheme.divinOrange];
      default        : return [Colors.grey.shade500, Colors.grey.shade600];
    }
  }

  IconData get _statusIcon {
    switch (item.status.toLowerCase()) {
      case 'complete': return Icons.check_circle_rounded;
      case 'active'  : return Icons.bolt_rounded;
      default        : return Icons.hourglass_top_rounded;
    }
  }

  IconData get _serviceIcon {
    switch (item.serviceType.toLowerCase()) {
      case 'audio': return Icons.call_rounded;
      case 'video': return Icons.videocam_rounded;
      default     : return Icons.chat_bubble_rounded;
    }
  }

  List<Color> get _serviceGradient {
    switch (item.serviceType.toLowerCase()) {
      case 'audio': return [AppTheme.divinMagenta, AppTheme.divinPurple];
      case 'video': return [AppTheme.divinOrange, AppTheme.divinGolden];
      default     : return [AppTheme.divinPurple, const Color(0xFF5B2569)];
    }
  }

  String get _serviceLabel => item.serviceType.toUpperCase();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin    : EdgeInsets.only(bottom: FigmaSize.h(12)),
      decoration: BoxDecoration(
        color       : c.surface,
        border      : Border.all(color: c.border),
        borderRadius: BorderRadius.circular(FigmaSize.w(18)),
        boxShadow   : [
          BoxShadow(
            color     : AppTheme.divinPurple.withOpacity(0.05),
            blurRadius: 12,
            offset    : const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ── Header: gradient icon badge + name + status pill ──
          Padding(
            padding: EdgeInsets.fromLTRB(FigmaSize.w(14), FigmaSize.h(14), FigmaSize.w(14), FigmaSize.h(10)),
            child: Row(
              children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: _serviceGradient),
                  ),
                  child: Icon(_serviceIcon, color: Colors.white, size: 19),
                ),
                SizedBox(width: FigmaSize.w(11)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.astrologerName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize  : FigmaSize.w(15),
                          fontWeight: FontWeight.w800,
                          color     : c.text,
                        ),
                      ),
                      SizedBox(height: FigmaSize.h(2)),
                      Text(
                        'Boost ID: ${item.boostId}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize  : FigmaSize.w(11),
                          fontWeight: FontWeight.w500,
                          color     : c.subText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(9), vertical: FigmaSize.h(4)),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: _statusGradient),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: _statusGradient.last.withOpacity(0.30), blurRadius: 6, offset: const Offset(0, 2)),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_statusIcon, size: 11, color: Colors.white),
                      SizedBox(width: FigmaSize.w(3)),
                      Text(
                        item.status,
                        style: TextStyle(fontSize: FigmaSize.w(10.5), fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(color: c.divider, height: 1),

          // ── Details ──
          Padding(
            padding: EdgeInsets.fromLTRB(FigmaSize.w(14), FigmaSize.h(12), FigmaSize.w(14), FigmaSize.h(14)),
            child: Column(
              children: [
                _detailRow(icon: Icons.schedule_rounded, label: 'Duration', value: item.durationLabel, c: c),
                SizedBox(height: FigmaSize.h(9)),
                _detailRow(
                  icon : _serviceIcon,
                  label: 'Service Type',
                  value: _serviceLabel,
                  c    : c,
                  valueColor: _serviceGradient.last,
                ),
                SizedBox(height: FigmaSize.h(9)),
                _detailRow(icon: Icons.event_note_rounded, label: 'Created', value: item.creationLabel, c: c),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow({
    required IconData icon,
    required String   label,
    required String   value,
    required AppColors c,
    Color?             valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: FigmaSize.w(14), color: AppTheme.divinPurple.withOpacity(0.7)),
        SizedBox(width: FigmaSize.w(8)),
        SizedBox(
          width: FigmaSize.w(90),
          child: Text(
            label,
            style: TextStyle(fontSize: FigmaSize.w(12), fontWeight: FontWeight.w500, color: c.subText),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize  : FigmaSize.w(12.5),
              fontWeight: valueColor != null ? FontWeight.w700 : FontWeight.w600,
              color     : valueColor ?? c.text,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Empty & error states ──────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final AppColors c;
  const _EmptyState({required this.c});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.16)],
                ),
              ),
              child: Icon(Icons.rocket_launch_rounded, size: 34, color: AppTheme.divinPurple),
            ),
            SizedBox(height: FigmaSize.h(16)),
            Text('No boost history yet',
                style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: FigmaSize.w(14))),
            SizedBox(height: FigmaSize.h(4)),
            Text('Boosted sessions will appear here',
                style: TextStyle(color: c.subText, fontSize: FigmaSize.w(12.5))),
          ],
        ),
      );
}

class _ErrorState extends StatelessWidget {
  final String        error;
  final VoidCallback  onRetry;
  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.divinMagenta.withOpacity(0.10)),
                child: Icon(Icons.error_outline_rounded, color: AppTheme.divinMagenta, size: 32),
              ),
              SizedBox(height: FigmaSize.h(14)),
              Text(error,
                  style    : TextStyle(color: AppTheme.divinMagenta, fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center),
              SizedBox(height: FigmaSize.h(16)),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon : const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.divinPurple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
              ),
            ],
          ),
        ),
      );
}