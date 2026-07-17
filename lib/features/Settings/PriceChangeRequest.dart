// lib/features/Settings/PriceChangeRequest.dart
//
// FULLY CONNECTED to real APIs:
//  - price_increase_eligibility  → loads current rates + busy minutes
//  - submit_price_increase       → submits request with validation
//  - chat_call_request_list      → history tab
// DivinIQ theme + premium visual pass — zero logic changes.

import 'dart:convert';

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/model/PriceIncreaseRequestModel.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:astrologer_app/service/apiService.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';

// ── Eligibility model ─────────────────────────────────────────────────────────
class _EligibilityData {
  final int    perMinChat;
  final int    perMinVoice;
  final int    perMinVideo;
  final double busyMinutes;
  final double requiredMinutes;
  final double remainingMinutes;
  final bool   isEligible;
  final List<Map<String, dynamic>> pendingRequests;

  const _EligibilityData({
    required this.perMinChat,
    required this.perMinVoice,
    required this.perMinVideo,
    required this.busyMinutes,
    required this.requiredMinutes,
    required this.remainingMinutes,
    required this.isEligible,
    required this.pendingRequests,
  });

  factory _EligibilityData.fromJson(Map<String, dynamic> j) => _EligibilityData(
    perMinChat      : _i(j['per_min_chat']),
    perMinVoice     : _i(j['per_min_voice_call']),
    perMinVideo     : _i(j['per_min_video_call']),
    busyMinutes     : _d(j['busy_minutes_30_days']),
    requiredMinutes : _d(j['required_minutes']),
    remainingMinutes: _d(j['remaining_minutes']),
    isEligible      : j['is_eligible'] == true,
    pendingRequests : (j['pending_requests'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList(),
  );

  static int    _i(dynamic v) => int.tryParse(v?.toString()    ?? '0') ?? 0;
  static double _d(dynamic v) => double.tryParse(v?.toString() ?? '0') ?? 0.0;

  double get progressPercent =>
      (busyMinutes / requiredMinutes).clamp(0.0, 1.0);
}

// ─────────────────────────────────────────────────────────────────────────────
class Pricechangerequest extends StatefulWidget {
  const Pricechangerequest({super.key});

  @override
  State<Pricechangerequest> createState() => _PricechangerequestState();
}

class _PricechangerequestState extends State<Pricechangerequest> {
  bool               _isLoading   = true;
  _EligibilityData?  _eligibility;
  List<ChatCallRequest>? _history;
  String?            _error;

  String _selectedType = 'chat';

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiClient().post('astrologer_api/price_increase_eligibility', {}, isAuthRequired: true),
        ApiService().PriceIncreaseRequestList(),
      ]);

      final eligRes = results[0] as dynamic;
      final histRes = results[1] as ChatCallResponse;

      if (!mounted) return;

      final eligJson = jsonDecode(eligRes.body) as Map<String, dynamic>;
      setState(() {
        if (eligJson['result'] == true) {
          _eligibility = _EligibilityData.fromJson(eligJson['data'] as Map<String, dynamic>);
        }
        _history    = histRes.chatCallRequest ?? [];
        _isLoading  = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error     = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _submitRequest(String type, int price) async {
    try {
      final res = await ApiClient().post(
        'astrologer_api/submit_price_increase',
        {'type': type, 'price': price},
        isAuthRequired: true,
      );
      if (!mounted) return;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final ok   = json['result'] == true;
      _showSnack(
        json['message']?.toString() ?? (ok ? 'Request submitted!' : 'Failed to submit'),
        error: !ok,
      );
      if (ok) _loadAll();
    } catch (e) {
      if (mounted) _showSnack('Network error. Please try again.', error: true);
    }
  }

  void _showSnack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content        : Text(msg),
      backgroundColor: error ? AppTheme.divinMagenta : const Color(0xFF2E9E5B),
      behavior       : SnackBarBehavior.floating,
      shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  void _showPriceDialog(String type, int currentRate) {
    final c      = context.colors;
    final ctrl   = TextEditingController(text: (currentRate + 5).toString());
    bool  loading = false;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                ),
                child: const Icon(Icons.trending_up_rounded, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Request ${type[0].toUpperCase()}${type.substring(1)} Price Increase',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c.text),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current: ₹$currentRate/min', style: TextStyle(color: c.subText, fontSize: 13)),
              const SizedBox(height: 12),
              TextFormField(
                controller  : ctrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style       : TextStyle(color: c.text),
                decoration  : InputDecoration(
                  labelText: 'New price (₹/min)',
                  filled: true,
                  fillColor: c.toggleBg,
                  border   : OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                    borderSide  : BorderSide(color: AppTheme.divinGolden, width: 1.8),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: c.subText, fontWeight: FontWeight.w600)),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: loading ? null : const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                color: loading ? c.toggleBg : null,
              ),
              child: ElevatedButton(
                onPressed: loading
                    ? null
                    : () async {
                        final price = int.tryParse(ctrl.text.trim()) ?? 0;
                        if (price <= currentRate) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('New price must be higher than current rate')),
                          );
                          return;
                        }
                        setDialog(() => loading = true);
                        Navigator.pop(ctx);
                        await _submitRequest(type, price);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: loading
                    ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.subText))
                    : const Text('Submit', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c      = context.colors;
    final isDark = context.isDark;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Price Increase', style: TextStyle(fontWeight: FontWeight.w800)),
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
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAll),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: AppTheme.divinPurple))
          : _error != null
              ? _buildError(c)
              : DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      // ── Tab bar — gradient pill ─────────────────────────
                      Container(
                        margin: EdgeInsets.symmetric(horizontal: FigmaSize.w(16), vertical: FigmaSize.h(10)),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: c.toggleBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: TabBar(
                          dividerColor : Colors.transparent,
                          indicatorSize: TabBarIndicatorSize.tab,
                          indicator: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            gradient: const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)]),
                            boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
                          ),
                          labelColor          : Colors.white,
                          unselectedLabelColor: c.subText,
                          labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                          unselectedLabelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                          tabs: const [
                            Tab(text: 'Increase Price'),
                            Tab(text: 'History'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildIncreasePriceTab(c, isDark),
                            _buildHistoryTab(c, isDark),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildError(AppColors c) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.divinMagenta.withOpacity(0.10)),
            child: Icon(Icons.wifi_off_rounded, color: AppTheme.divinMagenta, size: 32),
          ),
          const SizedBox(height: 14),
          Text(_error!, style: TextStyle(color: c.text, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadAll,
            icon : const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.divinPurple,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
          ),
        ],
      ),
    ),
  );

  // ── Increase Price Tab ────────────────────────────────────────────────────
  Widget _buildIncreasePriceTab(AppColors c, bool isDark) {
    final e = _eligibility;
    if (e == null) {
      return Center(child: Text('No data available', style: TextStyle(color: c.subText)));
    }

    final rates = [
      (type: 'chat',  label: 'Chat',       rate: e.perMinChat,  icon: Icons.chat_bubble_rounded, colors: [AppTheme.divinPurple, const Color(0xFF5B2569)]),
      (type: 'audio', label: 'Voice Call', rate: e.perMinVoice, icon: Icons.phone_rounded, colors: [AppTheme.divinMagenta, AppTheme.divinPurple]),
      (type: 'video', label: 'Video Call', rate: e.perMinVideo, icon: Icons.videocam_rounded, colors: [AppTheme.divinOrange, AppTheme.divinGolden]),
    ];

    return RefreshIndicator(
      onRefresh: _loadAll,
      color    : AppTheme.divinPurple,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: FigmaSize.h(6)),

            ...rates.map((r) => _rateCard(r.type, r.label, r.rate, r.icon, r.colors, e, c, isDark)),

            SizedBox(height: FigmaSize.h(20)),

            _progressCard(e, c, isDark),

            SizedBox(height: FigmaSize.h(24)),

            Row(
              children: [
                Container(
                  width: 4, height: 16,
                  decoration: BoxDecoration(color: AppTheme.divinPurple, borderRadius: BorderRadius.circular(2)),
                ),
                SizedBox(width: FigmaSize.w(8)),
                Text('Terms & Conditions', style: TextStyle(fontSize: FigmaSize.w(14.5), color: c.text, fontWeight: FontWeight.w800)),
              ],
            ),
            SizedBox(height: FigmaSize.h(12)),
            _tcCard(c, isDark),

            SizedBox(height: FigmaSize.h(32)),
          ],
        ),
      ),
    );
  }

  // ── Rate card with Increase Price button ──────────────────────────────────
  Widget _rateCard(
    String     type,
    String     label,
    int        rate,
    IconData   icon,
    List<Color> colors,
    _EligibilityData e,
    AppColors  c,
    bool       isDark,
  ) {
    final hasPending = e.pendingRequests.any((r) => r['type']?.toString() == type);

    return Container(
      margin : EdgeInsets.only(bottom: FigmaSize.h(12)),
      padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(16), vertical: FigmaSize.h(14)),
      decoration: BoxDecoration(
        color       : c.surface,
        border      : Border.all(color: c.border),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width : 34, height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: colors),
                ),
                child: Icon(icon, size: 16, color: Colors.white),
              ),
              SizedBox(width: FigmaSize.w(10)),
              Text(label, style: TextStyle(fontSize: FigmaSize.w(13), color: c.text, fontWeight: FontWeight.w700)),
            ],
          ),
          SizedBox(height: FigmaSize.h(12)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('₹ $rate/min', style: TextStyle(fontSize: FigmaSize.w(22), fontWeight: FontWeight.w900, color: c.text)),
              hasPending
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppTheme.divinOrange, AppTheme.divinGolden]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('Pending', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                    )
                  : GestureDetector(
                      onTap: e.isEligible ? () => _showPriceDialog(type, rate) : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                        decoration: BoxDecoration(
                          gradient: e.isEligible ? const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]) : null,
                          color       : e.isEligible ? null : c.toggleBg,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: e.isEligible
                              ? [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.35), blurRadius: 8, offset: const Offset(0, 3))]
                              : null,
                        ),
                        child: Text(
                          'Increase Price',
                          style: TextStyle(
                            color     : e.isEligible ? Colors.white : c.subText,
                            fontSize  : 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Progress card ─────────────────────────────────────────────────────────
  Widget _progressCard(_EligibilityData e, AppColors c, bool isDark) {
    final pct     = (e.progressPercent * 100).toStringAsFixed(0);
    final busy    = e.busyMinutes.toStringAsFixed(0);
    final required= e.requiredMinutes.toStringAsFixed(0);
    final remain  = e.remainingMinutes.toStringAsFixed(0);
    final green   = const Color(0xFF2E9E5B);

    return Container(
      padding   : EdgeInsets.all(FigmaSize.w(16)),
      decoration: BoxDecoration(
        color       : c.surface,
        borderRadius: BorderRadius.circular(18),
        border      : Border.all(color: c.border),
        boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (e.isEligible ? green : AppTheme.divinOrange).withOpacity(0.12),
                ),
                child: Icon(
                  e.isEligible ? Icons.check_circle_rounded : Icons.timer_outlined,
                  color: e.isEligible ? green : AppTheme.divinOrange,
                  size : 16,
                ),
              ),
              SizedBox(width: FigmaSize.w(10)),
              Expanded(
                child: Text(
                  e.isEligible ? 'You are eligible for a price increase! 🎉' : 'You need $remain more minutes to be eligible.',
                  style: TextStyle(fontSize: FigmaSize.w(13), color: e.isEligible ? green : c.text, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          SizedBox(height: FigmaSize.h(14)),

          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value          : e.progressPercent,
              minHeight      : 10,
              backgroundColor: c.toggleBg,
              valueColor     : AlwaysStoppedAnimation<Color>(e.isEligible ? green : AppTheme.divinGolden),
            ),
          ),

          SizedBox(height: FigmaSize.h(10)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$busy / $required mins  ($pct%)', style: TextStyle(fontSize: FigmaSize.w(12), color: c.subText, fontWeight: FontWeight.w600)),
              Text('Last 30 days', style: TextStyle(fontSize: FigmaSize.w(11), color: c.subText)),
            ],
          ),

          SizedBox(height: FigmaSize.h(16)),

          Row(children: [
            _tabItem('My Busy Time',  c, isDark, topLeft : true),
            _tabItem('Required Time', c, isDark),
            _tabItem('Status',        c, isDark, topRight: true),
          ]),
          Row(children: [
            _tabItem('$busy min', c, isDark, isHeader: false),
            _tabItem('$required min', c, isDark, isHeader: false),
            _tabItem(
              e.isEligible ? 'Eligible ✅' : 'Not yet',
              c, isDark,
              isHeader: false,
              valueColor: e.isEligible ? green : AppTheme.divinOrange,
            ),
          ]),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: e.isEligible
                    ? [green.withOpacity(0.10), green.withOpacity(0.04)]
                    : [AppTheme.divinGolden.withOpacity(0.14), AppTheme.divinOrange.withOpacity(0.06)],
              ),
              border      : Border.all(color: c.border),
              borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12)),
            ),
            child: Center(
              child: Text(
                e.isEligible
                    ? 'Congratulations! Tap "Increase Price" to submit a request.'
                    : 'Only $remain mins more to be eligible for price increase.',
                style: TextStyle(color: e.isEligible ? green : c.text, fontSize: 12, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── T&C card ──────────────────────────────────────────────────────────────
  Widget _tcCard(AppColors c, bool isDark) {
    final terms = [
      'The astrologer must have completed at least 500 minutes of consultation in the last 30 days to be eligible for a price increase.',
      'Only one price increase request per service type (chat / audio / video) can be pending at a time.',
      'Price increase requests are subject to admin approval and may take 2-5 business days.',
    ];

    return Container(
      padding   : EdgeInsets.all(FigmaSize.w(14)),
      decoration: BoxDecoration(
        color       : c.surface,
        borderRadius: BorderRadius.circular(16),
        border      : Border.all(color: c.border),
      ),
      child: Column(
        children: terms.asMap().entries.map((e) => Padding(
          padding: EdgeInsets.only(bottom: e.key < terms.length - 1 ? 12 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width : 22, height: 22,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple]),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text('${e.key + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
              ),
              SizedBox(width: FigmaSize.w(10)),
              Expanded(
                child: Text(e.value, style: TextStyle(fontSize: FigmaSize.w(12), color: c.subText, height: 1.5)),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }

  // ── History Tab ───────────────────────────────────────────────────────────
  Widget _buildHistoryTab(AppColors c, bool isDark) {
    if (_history == null || _history!.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.16)]),
              ),
              child: Icon(Icons.history_rounded, size: 34, color: AppTheme.divinPurple),
            ),
            const SizedBox(height: 16),
            Text('No requests yet', style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 14)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      color    : AppTheme.divinPurple,
      child    : ListView.builder(
        padding  : EdgeInsets.all(FigmaSize.w(16)),
        itemCount: _history!.length,
        itemBuilder: (context, index) {
          final item = _history![index];
          final status = item.status?.toLowerCase() ?? '';
          final statusGradient = status == 'approved'
              ? [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)]
              : status == 'rejected'
                  ? [AppTheme.divinMagenta, AppTheme.divinPurple]
                  : [AppTheme.divinOrange, AppTheme.divinGolden];
          final statusIcon = status == 'approved'
              ? Icons.check_circle_rounded
              : status == 'rejected'
                  ? Icons.cancel_rounded
                  : Icons.hourglass_top_rounded;

          return Container(
            margin : EdgeInsets.only(bottom: FigmaSize.h(12)),
            padding: EdgeInsets.all(FigmaSize.w(14)),
            decoration: BoxDecoration(
              color       : c.surface,
              borderRadius: BorderRadius.circular(16),
              border      : Border.all(color: c.border),
              boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text((item.type ?? '').toString().toUpperCase(),
                            style: TextStyle(fontSize: FigmaSize.w(13), fontWeight: FontWeight.w800, color: c.text)),
                        SizedBox(width: FigmaSize.w(6)),
                        Icon(Icons.arrow_forward_rounded, size: 14, color: AppTheme.divinPurple),
                        SizedBox(width: FigmaSize.w(6)),
                        Text('₹ ${item.price}', style: TextStyle(fontSize: FigmaSize.w(13), fontWeight: FontWeight.w800, color: AppTheme.divinPurple)),
                      ]),
                      SizedBox(height: FigmaSize.h(6)),
                      Text(item.createdAt ?? '', style: TextStyle(fontSize: FigmaSize.w(11), color: c.subText)),
                      if ((item.adminComment ?? '').isNotEmpty) ...[
                        SizedBox(height: FigmaSize.h(4)),
                        Text('Admin: ${item.adminComment}', style: TextStyle(fontSize: FigmaSize.w(11), color: c.subText, fontStyle: FontStyle.italic)),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: statusGradient),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 13, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(item.status?.toString() ?? '', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Table cell ────────────────────────────────────────────────────────────
  Widget _tabItem(
    String    title,
    AppColors c,
    bool      isDark, {
    bool   topLeft   = false,
    bool   topRight  = false,
    bool   isHeader  = true,
    Color? valueColor,
  }) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: FigmaSize.h(10)),
        decoration: BoxDecoration(
          color : isHeader ? AppTheme.divinPurple.withOpacity(0.06) : c.surface,
          border: Border.all(color: c.border),
          borderRadius: topLeft
              ? const BorderRadius.only(topLeft : Radius.circular(12))
              : topRight
                  ? const BorderRadius.only(topRight: Radius.circular(12))
                  : null,
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontSize  : FigmaSize.w(11),
              fontWeight: isHeader ? FontWeight.w700 : FontWeight.w600,
              color     : valueColor ?? c.text,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}