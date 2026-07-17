// lib/features/HomeScreen.dart
// ── Full feature set (Emergency, Auto Boost, Progress, CEO, Training Videos) ──
// ── DivinIQ theme + premium visual pass, PopScope exit confirmation ──────────

import 'dart:convert';
import 'package:astrologer_app/features/Settings/AboutBoostScreen.dart';
import 'package:astrologer_app/features/Settings/BoostHistoryScreen.dart';
import 'package:astrologer_app/features/account/WalletScreen.dart';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/core/widgets/CustomSwitchButton.dart';
import 'package:astrologer_app/core/widgets/homeIconGrid.dart';
import 'package:astrologer_app/features/Settings/FeedbackCeoScreen.dart';
import 'package:astrologer_app/features/Settings/TrainingVideos.dart' show TrainingVideo, TrainingVideosScreen;
import 'package:astrologer_app/features/DivinIQSupportScreen.dart';
import 'package:astrologer_app/model/PerformanceModel.dart';
import 'package:astrologer_app/model/astrologerProfileModel.dart';
import 'package:astrologer_app/features/Settings/PerformanceDashboardScreen.dart';
import 'package:astrologer_app/features/account/AstrologerSideDrawer.dart';
import 'package:astrologer_app/features/Settings/ImmprtantNoticeScreen.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:astrologer_app/service/apiService.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Astrologer? _astro;
  bool        _loading = true;

  bool _chatOn = false, _voiceOn = false, _videoOn = false;
  bool _chatToggling = false, _voiceToggling = false, _videoToggling = false;
  String _chatSub = 'Offline', _voiceSub = 'Offline', _videoSub = 'Offline';

  bool _emgChat = false, _emgCall = false;
  bool _emgChatSaving = false, _emgCallSaving = false;

  bool _boostChat = false, _boostCall = false;
  bool _boostChatSaving = false, _boostCallSaving = false;

  PerfData _perf = PerfData.empty();

  String _fmtISO(String? iso) {
    if (iso == null || iso.isEmpty) return 'Offline';
    try {
      return DateFormat('dd MMM, hh:mm a').format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadPerformance();
  }

  Future<void> _loadProfile() async {
    try {
      final res = await ApiService().get_astrologer_profile();
      if (!mounted) return;
      final a = res.results.isNotEmpty ? res.results[0] : null;
      setState(() {
        _astro   = a;
        _loading = false;
        _chatOn  = a?.isChatOnline  ?? false;
        _voiceOn = a?.isVoiceOnline ?? false;
        _videoOn = a?.isVideoOnline ?? false;
        _chatSub  = _chatOn  ? 'Online' : _fmtISO(a?.nextOnlineChat);
        _voiceSub = _voiceOn ? 'Online' : _fmtISO(a?.nextOnlineCall);
        _videoSub = _videoOn ? 'Online' : _fmtISO(a?.nextOnlineVideo);
        _emgChat = a?.isEmergencyChat ?? false;
        _emgCall = a?.isEmergencyCall ?? false;
        _boostChat = a?.autoBoostChat ?? false;
        _boostCall = a?.autoBoostCall ?? false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
      debugPrint('HomeScreen _loadProfile: $e');
    }
  }

  Future<void> _loadPerformance() async {
    try {
      final res  = await ApiClient().post('astrologer_api/today_performance', {}, isAuthRequired: true);
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      if (!mounted) return;
      final ok   = json['result'] == true || json['status'] == true;
      final data = json['data'] as Map<String, dynamic>?;
      if (ok && data != null) setState(() => _perf = PerfData.fromJson(data));
    } catch (e) {
      debugPrint('HomeScreen _loadPerformance: $e');
    }
  }

  Future<bool> _setOnline(String type, bool on) async {
    final field = type == 'chat' ? 'is_chat_online' : type == 'voice' ? 'is_voice_online' : 'is_video_online';
    try {
      final res = await ApiClient().post('astrologer_api/profile_status_update', {field: on ? 'on' : 'off'}, isAuthRequired: true);
      return (jsonDecode(res.body) as Map<String, dynamic>)['status'] == true;
    } catch (e) {
      debugPrint('_setOnline error: $e');
      return false;
    }
  }

  Future<bool> _turnOffServices(List<String> types) async {
    final Map<String, String> body = {};
    for (final t in types) {
      body[t == 'chat' ? 'is_chat_online' : t == 'voice' ? 'is_voice_online' : 'is_video_online'] = 'off';
    }
    try {
      final res = await ApiClient().post('astrologer_api/profile_status_update', body, isAuthRequired: true);
      return (jsonDecode(res.body) as Map<String, dynamic>)['status'] == true;
    } catch (e) {
      debugPrint('_turnOffServices error: $e');
      return false;
    }
  }

  Future<bool> _setEmergency(String type, bool on) async {
    final field = type == 'chat' ? 'is_emergency_chat' : 'is_emergency_call';
    try {
      final res = await ApiClient().post('astrologer_api/profile_status_update', {field: on ? 'on' : 'off'}, isAuthRequired: true);
      return (jsonDecode(res.body) as Map<String, dynamic>)['status'] == true;
    } catch (e) {
      debugPrint('_setEmergency error: $e');
      return false;
    }
  }

  Future<bool> _setAutoBoost(String type, bool on) async {
    final field = type == 'chat' ? 'auto_boost_chat' : 'auto_boost_call';
    try {
      final res = await ApiClient().post('astrologer_api/profile_status_update', {field: on ? 'on' : 'off'}, isAuthRequired: true);
      return (jsonDecode(res.body) as Map<String, dynamic>)['status'] == true;
    } catch (e) {
      debugPrint('_setAutoBoost error: $e');
      return false;
    }
  }

  void _confirm({required String title, required String msg, required VoidCallback onYes, required VoidCallback onNo}) {
    final c = context.colors;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple]),
                ),
                child: const Icon(Icons.help_outline_rounded, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 16),
              Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.text), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(msg, style: TextStyle(fontSize: 13, color: c.subText), textAlign: TextAlign.center),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () { Navigator.pop(context); onNo(); },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: c.border),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('Cancel', style: TextStyle(color: c.subText, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                      ),
                      child: ElevatedButton(
                        onPressed: () { Navigator.pop(context); onYes(); },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('Yes', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppTheme.divinMagenta : const Color(0xFF2E9E5B),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  void _showExitConfirmation(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Exit',
      barrierColor: Colors.black.withOpacity(0.5),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutBack);
        return Transform.scale(
          scale: 0.85 + (0.15 * curved.value.clamp(0.0, 1.0)),
          child: Opacity(
            opacity: animation.value.clamp(0.0, 1.0),
            child: Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: MediaQuery.of(dialogContext).size.width * 0.85,
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.divinPurple, Color(0xFF3D1548)]),
                    boxShadow: [
                      BoxShadow(color: AppTheme.divinPurple.withOpacity(0.5), blurRadius: 40, spreadRadius: 4, offset: const Offset(0, 16)),
                      BoxShadow(color: AppTheme.divinGolden.withOpacity(0.2), blurRadius: 60, spreadRadius: -10),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 76, height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                          boxShadow: [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.5), blurRadius: 24, spreadRadius: 1)],
                        ),
                        child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 34),
                      ),
                      const SizedBox(height: 18),
                      const Text('Leaving so soon?', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 10),
                      _exitReason(Icons.bar_chart_rounded, "Today's earnings & sessions are waiting"),
                      const SizedBox(height: 8),
                      _exitReason(Icons.star_outline_rounded, "You're just minutes from your daily target"),
                      const SizedBox(height: 8),
                      _exitReason(Icons.notifications_none_rounded, 'Users may be trying to reach you right now'),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: GestureDetector(
                          onTap: () => Navigator.of(dialogContext).pop(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))],
                            ),
                            child: const Center(child: Text('Explore More', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800))),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () { Navigator.of(dialogContext).pop(); SystemNavigator.pop(); },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text('Exit App', style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 14, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _exitReason(IconData icon, String text) => Row(
        children: [
          Icon(icon, color: AppTheme.divinGolden, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12.5, height: 1.3))),
        ],
      );

  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _showExitConfirmation(context);
      },
      child: _loading
          ? Scaffold(backgroundColor: c.bg, body: Center(child: CircularProgressIndicator(color: AppTheme.divinPurple)))
          : Scaffold(
              backgroundColor: c.bg,
              appBar: _buildAppBar(c),
              body: RefreshIndicator(
                onRefresh: () async {
                  await _loadProfile();
                  await _loadPerformance();
                },
                color: AppTheme.divinPurple,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _toggleCard(c),

                      Padding(
                        padding: EdgeInsets.only(bottom: FigmaSize.h(10), left: FigmaSize.w(20), top: FigmaSize.h(6)),
                        child: Row(
                          children: [
                            Container(width: 4, height: 16, decoration: BoxDecoration(color: AppTheme.divinPurple, borderRadius: BorderRadius.circular(2))),
                            SizedBox(width: FigmaSize.w(8)),
                            Text('Services', style: TextStyle(fontSize: FigmaSize.w(14), fontWeight: FontWeight.w800, color: c.text)),
                          ],
                        ),
                      ),
                      const HomeIconGrid(),
                      SizedBox(height: FigmaSize.h(16)),

                      _buildEmergencyCard(c),
                      SizedBox(height: FigmaSize.h(14)),

                      _ProgressCard(
                        perf: _perf,
                        onCheckTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PerformanceDashboardScreen())),
                      ),
                      SizedBox(height: FigmaSize.h(14)),

                      _CeoBanner(c: c),
                      SizedBox(height: FigmaSize.h(14)),

                      _buildAutoBoostCard(c),
                      SizedBox(height: FigmaSize.h(14)),

                      _TrainingVideosSection(c: c),
                      SizedBox(height: FigmaSize.h(32)),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(AppColors c) => AppBar(
        foregroundColor: Colors.white,
        backgroundColor: AppTheme.divinPurple,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.divinPurple, Color(0xFF5B2569)]),
          ),
        ),
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: Row(
          children: [
            SizedBox(width: FigmaSize.w(16)),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AstrologerProfileScreen())),
              child: Container(
                width: FigmaSize.w(38), height: FigmaSize.h(38),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(0.6), width: 1.5)),
                child: ClipOval(
                  child: (_astro?.profileImg.isNotEmpty == true)
                      ? Image.network(_astro!.profileImg, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white70, size: 20))
                      : const Icon(Icons.person, color: Colors.white70, size: 20),
                ),
              ),
            ),
            SizedBox(width: FigmaSize.w(10)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _astro?.displayname ?? '',
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Colors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_astro?.id != null && _astro!.id.toString().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
  'ID: DVN-${(_astro?.id?.toString() ?? '').padLeft(4, '0').substring(
    ((_astro?.id?.toString() ?? '').padLeft(4, '0').length - 4).clamp(0, double.infinity).toInt(),
  )}',
  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: Colors.white.withOpacity(0.7)),
  overflow: TextOverflow.ellipsis,
),
                  ],
                ],
              ),
            ),
            _AppBarIconBadge(
              assetPath: "assets/images/notification 1.svg",
              size: FigmaSize.w(16),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NotificationScreen())),
            ),
            SizedBox(width: FigmaSize.w(10)),
          ],
        ),
        actions: [
          _AppBarIconBadge(
            assetPath: "assets/images/walllet.svg",
            size: FigmaSize.w(15),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WalletScreen())),
          ),
          SizedBox(width: FigmaSize.w(10)),
          _AppBarIconBadge(
            assetPath: "assets/images/assistant.svg",
            size: FigmaSize.w(20),
            gold: true,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DivinIQSupportScreen())),
          ),
          SizedBox(width: FigmaSize.w(16)),
        ],
      );

  // ── Toggle card (Chat / Voice / Video) ────────────────────────────────────
  Widget _toggleCard(AppColors c) => Container(
        margin: EdgeInsets.symmetric(horizontal: FigmaSize.w(14), vertical: FigmaSize.h(16)),
        padding: EdgeInsets.all(FigmaSize.w(14)),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.border),
          boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.06), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Column(
          children: [
            _serviceRow(
              c: c, label: 'Chat', icon: Icons.chat_bubble_rounded, gradient: const [AppTheme.divinPurple, Color(0xFF5B2569)],
              subtitle: _chatSub, rate: '₹${_astro?.perMinChat ?? 0}/min', value: _chatOn, loading: _chatToggling,
              onChanged: (v) async {
                if (_chatToggling) return;
                if (v) {
                  _confirm(
                    title: 'Enable Chat', msg: 'Are you sure you want to go online for chat?',
                    onYes: () async {
                      setState(() => _chatToggling = true);
                      final ok = await _setOnline('chat', true);
                      setState(() { _chatToggling = false; if (ok) { _chatOn = true; _chatSub = 'Online'; } });
                      if (!ok) _snack('Failed to go online', error: true);
                    },
                    onNo: () {},
                  );
                } else {
                  final result = await ScheduleNextOnlineModal.show(context, serviceType: 'chat');
                  if (result == null) return;
                  final types = result.sameForAll ? ['chat', 'voice', 'video'] : ['chat'];
                  setState(() => _chatToggling = true);
                  final ok = await _turnOffServices(types);
                  final subLabel = DateFormat('dd MMM, hh:mm a').format(result.scheduledTime);
                  setState(() {
                    _chatToggling = false;
                    if (ok) {
                      if (types.contains('chat')) { _chatOn = false; _chatSub = subLabel; }
                      if (types.contains('voice')) { _voiceOn = false; _voiceSub = subLabel; }
                      if (types.contains('video')) { _videoOn = false; _videoSub = subLabel; }
                    }
                  });
                  if (!ok) _snack('Failed to go offline', error: true);
                }
              },
              onBreak: () => TakeBreakModal.show(context, serviceType: 'chat', onBreakStarted: () => setState(() { _chatOn = false; _chatSub = 'On Break'; })),
            ),
            Divider(height: FigmaSize.h(28), color: c.divider),
            _serviceRow(
              c: c, label: 'Call', icon: Icons.call_rounded, gradient: const [AppTheme.divinMagenta, AppTheme.divinPurple],
              subtitle: _voiceSub, rate: '₹${_astro?.perMinVoiceCall ?? 0}/min', value: _voiceOn, loading: _voiceToggling,
              onChanged: (v) async {
                if (_voiceToggling) return;
                if (v) {
                  _confirm(
                    title: 'Enable Call', msg: 'Are you sure you want to go online for call?',
                    onYes: () async {
                      setState(() => _voiceToggling = true);
                      final ok = await _setOnline('voice', true);
                      setState(() { _voiceToggling = false; if (ok) { _voiceOn = true; _voiceSub = 'Online'; } });
                      if (!ok) _snack('Failed to go online', error: true);
                    },
                    onNo: () {},
                  );
                } else {
                  final result = await ScheduleNextOnlineModal.show(context, serviceType: 'call');
                  if (result == null) return;
                  final types = result.sameForAll ? ['chat', 'voice', 'video'] : ['voice'];
                  setState(() => _voiceToggling = true);
                  final ok = await _turnOffServices(types);
                  final subLabel = DateFormat('dd MMM, hh:mm a').format(result.scheduledTime);
                  setState(() {
                    _voiceToggling = false;
                    if (ok) {
                      if (types.contains('chat')) { _chatOn = false; _chatSub = subLabel; }
                      if (types.contains('voice')) { _voiceOn = false; _voiceSub = subLabel; }
                      if (types.contains('video')) { _videoOn = false; _videoSub = subLabel; }
                    }
                  });
                  if (!ok) _snack('Failed to go offline', error: true);
                }
              },
              onBreak: () => TakeBreakModal.show(context, serviceType: 'call', onBreakStarted: () => setState(() { _voiceOn = false; _voiceSub = 'On Break'; })),
            ),
            Divider(height: FigmaSize.h(28), color: c.divider),
            _serviceRow(
              c: c, label: 'Video Call', icon: Icons.videocam_rounded, gradient: const [AppTheme.divinOrange, AppTheme.divinGolden],
              subtitle: _videoSub, rate: '₹${_astro?.perMinVideoCall ?? 0}/min', value: _videoOn, loading: _videoToggling,
              onChanged: (v) async {
                if (_videoToggling) return;
                if (v) {
                  _confirm(
                    title: 'Enable Video', msg: 'Are you sure you want to go online for video call?',
                    onYes: () async {
                      setState(() => _videoToggling = true);
                      final ok = await _setOnline('video', true);
                      setState(() { _videoToggling = false; if (ok) { _videoOn = true; _videoSub = 'Online'; } });
                      if (!ok) _snack('Failed to go online', error: true);
                    },
                    onNo: () {},
                  );
                } else {
                  final result = await ScheduleNextOnlineModal.show(context, serviceType: 'video');
                  if (result == null) return;
                  final types = result.sameForAll ? ['chat', 'voice', 'video'] : ['video'];
                  setState(() => _videoToggling = true);
                  final ok = await _turnOffServices(types);
                  final subLabel = DateFormat('dd MMM, hh:mm a').format(result.scheduledTime);
                  setState(() {
                    _videoToggling = false;
                    if (ok) {
                      if (types.contains('chat')) { _chatOn = false; _chatSub = subLabel; }
                      if (types.contains('voice')) { _voiceOn = false; _voiceSub = subLabel; }
                      if (types.contains('video')) { _videoOn = false; _videoSub = subLabel; }
                    }
                  });
                  if (!ok) _snack('Failed to go offline', error: true);
                }
              },
              onBreak: () => TakeBreakModal.show(context, serviceType: 'video', onBreakStarted: () => setState(() { _videoOn = false; _videoSub = 'On Break'; })),
            ),
          ],
        ),
      );

  // ── Single service row — gradient badge, status pill, price ───────────────
  Widget _serviceRow({
    required AppColors c,
    required String label,
    required IconData icon,
    required List<Color> gradient,
    required String subtitle,
    required String rate,
    required bool value,
    required bool loading,
    required ValueChanged<bool> onChanged,
    VoidCallback? onBreak,
  }) {
    return Row(
      children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: value ? gradient : [Colors.grey.shade400, Colors.grey.shade500]),
            boxShadow: value ? [BoxShadow(color: gradient.last.withOpacity(0.35), blurRadius: 8, offset: const Offset(0, 3))] : null,
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        SizedBox(width: FigmaSize.w(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: FigmaSize.w(14.5), fontWeight: FontWeight.w800, color: c.text)),
              SizedBox(height: FigmaSize.h(4)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: (value ? const Color(0xFF2E9E5B) : c.subText).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(subtitle, style: TextStyle(fontSize: FigmaSize.w(10.5), fontWeight: FontWeight.w700, color: value ? const Color(0xFF2E9E5B) : c.subText)),
              ),
            ],
          ),
        ),
        if (loading)
          const SizedBox(width: 45, height: 24, child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.divinPurple))))
        else
          GestureDetector(onLongPress: onBreak, child: CustomToggleSwitch(value: value, onChanged: onChanged)),
        SizedBox(width: FigmaSize.w(10)),
        SizedBox(
          width: FigmaSize.w(80),
          child: Text(rate, textAlign: TextAlign.right, style: TextStyle(fontSize: FigmaSize.w(12.5), fontWeight: FontWeight.w800, color: AppTheme.divinPurple)),
        ),
      ],
    );
  }

  // ── Emergency card ──────────────────────────────────────────────────────────
  Widget _buildEmergencyCard(AppColors c) => Container(
        margin: EdgeInsets.symmetric(horizontal: FigmaSize.w(14)),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.divinMagenta.withOpacity(0.3)),
          boxShadow: [BoxShadow(color: AppTheme.divinMagenta.withOpacity(0.08), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(14), vertical: FigmaSize.h(12)),
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppTheme.divinMagenta, AppTheme.divinPurple])),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    const Icon(Icons.bolt_rounded, color: Colors.white, size: 18),
                    SizedBox(width: FigmaSize.w(6)),
                    const Text('Online for Emergency!', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
                  ]),
                  GestureDetector(
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        title: const Text('Online for Emergency'),
                        content: const Text('When you are offline, users can still request a session with you at 1.5× your normal rate.'),
                        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Got it'))],
                      ),
                    ),
                    child: Container(
                      width: 22, height: 22,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: const Text('i', style: TextStyle(color: AppTheme.divinMagenta, fontSize: 13, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(14), vertical: FigmaSize.h(12)),
              child: Column(
                children: [
                  _emergencyRow(c: c, label: 'Chat', rate: '₹${((_astro?.perMinChat ?? 0) * 1.5).toStringAsFixed(1)}/min', value: _emgChat, saving: _emgChatSaving,
                      onChanged: (v) async {
                        if (_emgChatSaving) return;
                        setState(() => _emgChatSaving = true);
                        final ok = await _setEmergency('chat', v);
                        setState(() { _emgChatSaving = false; if (ok) _emgChat = v; });
                        _snack(ok ? (v ? 'Emergency Chat enabled' : 'Emergency Chat disabled') : 'Failed to update', error: !ok);
                      }),
                  SizedBox(height: FigmaSize.h(10)),
                  _emergencyRow(c: c, label: 'Call', rate: '₹${((_astro?.perMinVoiceCall ?? 0) * 1.5).toStringAsFixed(1)}/min', value: _emgCall, saving: _emgCallSaving,
                      onChanged: (v) async {
                        if (_emgCallSaving) return;
                        setState(() => _emgCallSaving = true);
                        final ok = await _setEmergency('call', v);
                        setState(() { _emgCallSaving = false; if (ok) _emgCall = v; });
                        _snack(ok ? (v ? 'Emergency Call enabled' : 'Emergency Call disabled') : 'Failed to update', error: !ok);
                      }),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: FigmaSize.h(9), horizontal: FigmaSize.w(14)),
              color: AppTheme.divinGolden.withOpacity(0.10),
              child: Row(children: [
                const Text('💰', style: TextStyle(fontSize: 14)),
                SizedBox(width: FigmaSize.w(6)),
                Expanded(child: Text('You will earn 1.5× your normal rate during emergency sessions.', style: TextStyle(fontSize: FigmaSize.w(11.5), color: c.text, fontWeight: FontWeight.w600))),
              ]),
            ),
          ],
        ),
      );

  Widget _emergencyRow({required AppColors c, required String label, required String rate, required bool value, required bool saving, required ValueChanged<bool> onChanged}) => Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: FigmaSize.w(14), fontWeight: FontWeight.w700, color: c.text)),
              Text(rate, style: TextStyle(fontSize: FigmaSize.w(12), color: c.subText)),
            ],
          ),
        ),
        if (saving)
          const SizedBox(width: 45, height: 24, child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.divinMagenta))))
        else
          CustomToggleSwitch(value: value, onChanged: onChanged),
      ]);

  // ── Auto Boost card ──────────────────────────────────────────────────────
  Widget _buildAutoBoostCard(AppColors c) => Container(
        margin: EdgeInsets.symmetric(horizontal: FigmaSize.w(14)),
        padding: EdgeInsets.all(FigmaSize.w(16)),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.border),
          boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 5))],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text('Auto Boost Your Profile', style: TextStyle(fontSize: FigmaSize.w(15), fontWeight: FontWeight.w800, color: c.text))),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BoostHistoryScreen())),
                  child: Container(
                    width: FigmaSize.w(32), height: FigmaSize.h(32),
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]), shape: BoxShape.circle),
                    child: Icon(Icons.history_rounded, size: FigmaSize.w(16), color: Colors.white),
                  ),
                ),
                SizedBox(width: FigmaSize.w(8)),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutBoostScreen())),
                  child: Container(
                    width: FigmaSize.w(32), height: FigmaSize.h(32),
                    decoration: BoxDecoration(color: c.toggleBg, shape: BoxShape.circle),
                    child: Icon(Icons.info_outline_rounded, size: FigmaSize.w(16), color: c.subText),
                  ),
                ),
              ],
            ),
            SizedBox(height: FigmaSize.h(8)),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Auto boost promotes your profile in the listing when you are online.', style: TextStyle(fontSize: FigmaSize.w(11), color: c.subText)),
            ),
            SizedBox(height: FigmaSize.h(14)),
            _boostRow(c: c, label: 'Chat', icon: Icons.chat_bubble_rounded, gradient: const [AppTheme.divinPurple, Color(0xFF5B2569)], value: _boostChat, saving: _boostChatSaving,
                onChanged: (v) async {
                  if (_boostChatSaving) return;
                  setState(() => _boostChatSaving = true);
                  final ok = await _setAutoBoost('chat', v);
                  setState(() { _boostChatSaving = false; if (ok) _boostChat = v; });
                  _snack(ok ? (v ? 'Chat boost enabled' : 'Chat boost disabled') : 'Failed to update', error: !ok);
                }),
            SizedBox(height: FigmaSize.h(12)),
            _boostRow(c: c, label: 'Call', icon: Icons.call_rounded, gradient: const [AppTheme.divinOrange, AppTheme.divinGolden], value: _boostCall, saving: _boostCallSaving,
                onChanged: (v) async {
                  if (_boostCallSaving) return;
                  setState(() => _boostCallSaving = true);
                  final ok = await _setAutoBoost('call', v);
                  setState(() { _boostCallSaving = false; if (ok) _boostCall = v; });
                  _snack(ok ? (v ? 'Call boost enabled' : 'Call boost disabled') : 'Failed to update', error: !ok);
                }),
          ],
        ),
      );

  Widget _boostRow({required AppColors c, required String label, required IconData icon, required List<Color> gradient, required bool value, required bool saving, required ValueChanged<bool> onChanged}) => Row(children: [
        Container(
          width: FigmaSize.w(38), height: FigmaSize.h(38),
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: gradient)),
          child: Icon(icon, size: FigmaSize.w(17), color: Colors.white),
        ),
        SizedBox(width: FigmaSize.w(12)),
        Expanded(child: Text(label, style: TextStyle(fontSize: FigmaSize.w(14), fontWeight: FontWeight.w700, color: c.text))),
        if (saving)
          const SizedBox(width: 45, height: 24, child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.divinPurple))))
        else
          CustomToggleSwitch(value: value, onChanged: onChanged),
      ]);
}

// =============================================================================
// WIDGET: Today's Progress
// =============================================================================
class _ProgressCard extends StatelessWidget {
  final PerfData perf;
  final VoidCallback onCheckTap;
  const _ProgressCard({required this.perf, required this.onCheckTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final String centerLabel;
    if (perf.progress >= 1.0) centerLabel = 'Target\nMet! 🎉';
    else if (perf.progress >= 0.9) centerLabel = 'Almost\nThere';
    else if (perf.progress >= 0.7) centerLabel = 'Keep\nGoing';
    else if (perf.progress >= 0.5) centerLabel = 'Need\nImprovement';
    else centerLabel = 'Get\nStarted';

    final Color ringColor = perf.progress >= 1.0 ? const Color(0xFF2E9E5B) : AppTheme.divinPurple;
    final String remaining = perf.remainingStr;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: FigmaSize.w(14)),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
        boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(FigmaSize.w(16), FigmaSize.h(16), FigmaSize.w(16), FigmaSize.h(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Today's Progress", style: TextStyle(fontSize: FigmaSize.w(15.5), fontWeight: FontWeight.w800, color: AppTheme.divinPurple)),
                      SizedBox(height: FigmaSize.h(8)),
                      if (perf.progress < 1.0)
                        RichText(
                          text: TextSpan(
                            style: TextStyle(fontSize: FigmaSize.w(12), color: c.subText),
                            children: [
                              const TextSpan(text: 'Only '),
                              TextSpan(text: remaining, style: TextStyle(fontWeight: FontWeight.w800, color: c.text)),
                              const TextSpan(text: ' left to complete\nyour 14 hours online target.'),
                            ],
                          ),
                        )
                      else
                        const Text('Target Completed! 🎉', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF2E9E5B))),
                      SizedBox(height: FigmaSize.h(14)),
                      GestureDetector(
                        onTap: onCheckTap,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(16), vertical: FigmaSize.h(10)),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.35), blurRadius: 8, offset: const Offset(0, 3))],
                          ),
                          child: const Text('Check Performance', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: FigmaSize.w(12)),
                SizedBox(
                  width: FigmaSize.w(108), height: FigmaSize.h(108),
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox(
                      width: FigmaSize.w(108), height: FigmaSize.h(108),
                      child: CircularProgressIndicator(value: perf.progress, strokeWidth: 9, backgroundColor: c.toggleBg, valueColor: AlwaysStoppedAnimation<Color>(ringColor)),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(perf.onlineTimeStr, style: TextStyle(fontSize: FigmaSize.w(15.5), fontWeight: FontWeight.w800, color: ringColor)),
                        SizedBox(height: FigmaSize.h(2)),
                        Text(centerLabel, textAlign: TextAlign.center, style: TextStyle(fontSize: FigmaSize.w(10), color: c.subText)),
                      ],
                    ),
                  ]),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(16), vertical: FigmaSize.h(10)),
            decoration: BoxDecoration(color: c.toggleBg, borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(20), bottomRight: Radius.circular(20))),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.access_time_rounded, size: FigmaSize.w(15), color: AppTheme.divinPurple),
                SizedBox(width: FigmaSize.w(8)),
                Expanded(child: Text('Availability target based on your past 30 days average availability hours.', style: TextStyle(fontSize: FigmaSize.w(11), color: c.subText))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// WIDGET: CEO Feedback Banner
// =============================================================================
class _CeoBanner extends StatelessWidget {
  final AppColors c;
  const _CeoBanner({required this.c});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FeedbackCeoScreen())),
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: FigmaSize.w(14)),
          padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(16), vertical: FigmaSize.h(14)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.12)]),
            border: Border.all(color: AppTheme.divinPurple.withOpacity(0.15)),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange])),
              child: const Icon(Icons.feedback_rounded, color: Colors.white, size: 18),
            ),
            SizedBox(width: FigmaSize.w(10)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Feedback to the CEO Office!', style: TextStyle(fontSize: FigmaSize.w(14), fontWeight: FontWeight.w800, color: c.text)),
                  SizedBox(height: FigmaSize.h(3)),
                  Text('Please share your honest feedback to help us improve', style: TextStyle(fontSize: FigmaSize.w(11.5), color: c.subText)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppTheme.divinPurple),
          ]),
        ),
      );
}

class ScheduleResult {
  final DateTime scheduledTime;
  final bool sameForAll;
  const ScheduleResult(this.scheduledTime, this.sameForAll);
}

// =============================================================================
// WIDGET: Schedule Next Online (bottom sheet)
// =============================================================================
class ScheduleNextOnlineModal extends StatefulWidget {
  final String serviceType;
  const ScheduleNextOnlineModal({super.key, required this.serviceType});

  static Future<ScheduleResult?> show(BuildContext context, {required String serviceType}) => showModalBottomSheet<ScheduleResult>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ScheduleNextOnlineModal(serviceType: serviceType),
      );

  @override
  State<ScheduleNextOnlineModal> createState() => _ScheduleNextOnlineModalState();
}

class _ScheduleNextOnlineModalState extends State<ScheduleNextOnlineModal> {
  DateTime _date = DateTime.now();
  DateTime? _picked;
  bool _sameAll = false;
  bool _busy = false;

  static const _opts = [
    _P('After 10 Minutes', 10), _P('After 20 Minutes', 20), _P('After 30 Minutes', 30),
    _P('After 1 hour', 60), _P('After 2 hours', 120), _P('After 6 hours', 360),
  ];

  bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(color: c.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(18), vertical: FigmaSize.h(20)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, margin: EdgeInsets.only(bottom: FigmaSize.h(14)), decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2))),
                Text('When will you come Online Next', style: TextStyle(fontSize: FigmaSize.w(16), fontWeight: FontWeight.w800, color: c.text), textAlign: TextAlign.center),
                SizedBox(height: FigmaSize.h(8)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)]), borderRadius: BorderRadius.circular(16)),
                  child: Column(children: [
                    Text(DateFormat('dd MMM, yyyy').format(_date), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                    Text(_isToday(_date) ? 'Today, ${DateFormat('EEE').format(_date)}' : DateFormat('EEEE').format(_date), style: TextStyle(fontSize: FigmaSize.w(12), color: Colors.white.withOpacity(0.8))),
                  ]),
                ),
                SizedBox(height: FigmaSize.h(14)),
                Row(children: [
                  _dateChip(c, 'Today', DateTime.now()),
                  SizedBox(width: FigmaSize.w(8)),
                  _dateChip(c, 'Tomorrow', DateTime.now().add(const Duration(days: 1))),
                  SizedBox(width: FigmaSize.w(8)),
                  _customDateChip(c, context),
                ]),
                SizedBox(height: FigmaSize.h(14)),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _opts.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 3.6, mainAxisSpacing: 8, crossAxisSpacing: 8),
                  itemBuilder: (_, i) {
                    final o = _opts[i];
                    final sel = _picked != null && (_picked!.difference(DateTime.now()).inMinutes - o.mins).abs() < 2;
                    return GestureDetector(
                      onTap: () => setState(() => _picked = DateTime.now().add(Duration(minutes: o.mins))),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: sel ? const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]) : null,
                          color: sel ? null : c.toggleBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(o.label, style: TextStyle(fontSize: FigmaSize.w(13), fontWeight: sel ? FontWeight.w800 : FontWeight.w500, color: sel ? Colors.white : c.text)),
                      ),
                    );
                  },
                ),
                SizedBox(height: FigmaSize.h(12)),
                GestureDetector(
                  onTap: () => setState(() => _sameAll = !_sameAll),
                  child: Row(children: [
                    Checkbox(value: _sameAll, onChanged: (v) => setState(() => _sameAll = v ?? false), activeColor: AppTheme.divinPurple, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    Text('Same for Chat/Call', style: TextStyle(fontSize: FigmaSize.w(14), color: c.text)),
                  ]),
                ),
                SizedBox(height: FigmaSize.h(12)),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pickTime,
                      style: OutlinedButton.styleFrom(side: BorderSide(color: c.border), padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      child: Text('Choose Time', style: TextStyle(color: c.text)),
                    ),
                  ),
                  SizedBox(width: FigmaSize.w(12)),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: (_picked == null || _busy) ? null : const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                        color: (_picked == null || _busy) ? c.toggleBg : null,
                      ),
                      child: ElevatedButton(
                        onPressed: _picked == null || _busy ? null : _submit,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        child: _busy
                            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: c.subText))
                            : const Text('Submit', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ]),
                SizedBox(height: FigmaSize.h(12)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateChip(AppColors c, String label, DateTime date) {
    final sel = _date.day == date.day && _date.month == date.month && _date.year == date.year;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() { _date = date; _picked = null; }),
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(vertical: FigmaSize.h(9)),
          decoration: BoxDecoration(
            gradient: sel ? const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)]) : null,
            color: sel ? null : c.toggleBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(label, style: TextStyle(color: sel ? Colors.white : c.text, fontWeight: sel ? FontWeight.w800 : FontWeight.w500, fontSize: FigmaSize.w(13))),
        ),
      ),
    );
  }

  Widget _customDateChip(AppColors c, BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: () async {
            final p = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 30)));
            if (p != null) setState(() { _date = p; _picked = null; });
          },
          child: Container(
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(vertical: FigmaSize.h(9)),
            decoration: BoxDecoration(color: c.toggleBg, borderRadius: BorderRadius.circular(12)),
            child: Text('Select Date', style: TextStyle(fontSize: FigmaSize.w(13), color: c.text)),
          ),
        ),
      );

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (t != null) setState(() => _picked = DateTime(_date.year, _date.month, _date.day, t.hour, t.minute));
  }

  Future<void> _submit() async {
    if (_picked == null) return;
    setState(() => _busy = true);
    try {
      await ApiClient().post('astrologer_api/schedule_next_online', {'type': widget.serviceType, 'scheduled_time': _picked!.toIso8601String(), 'same_for_all': _sameAll}, isAuthRequired: true);
      if (mounted) Navigator.pop(context, ScheduleResult(_picked!, _sameAll));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: AppTheme.divinMagenta));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _P {
  final String label;
  final int mins;
  const _P(this.label, this.mins);
}

// =============================================================================
// WIDGET: Take a Break
// =============================================================================
class TakeBreakModal extends StatefulWidget {
  final String serviceType;
  final VoidCallback onBreakStarted;
  const TakeBreakModal({super.key, required this.serviceType, required this.onBreakStarted});

  static Future<void> show(BuildContext context, {required String serviceType, required VoidCallback onBreakStarted}) => showDialog(
        context: context,
        builder: (_) => TakeBreakModal(serviceType: serviceType, onBreakStarted: onBreakStarted),
      );

  @override
  State<TakeBreakModal> createState() => _TakeBreakModalState();
}

class _TakeBreakModalState extends State<TakeBreakModal> {
  int? _mins;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: c.surface,
      child: Padding(
        padding: EdgeInsets.all(FigmaSize.w(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(alignment: Alignment.topRight, child: GestureDetector(onTap: () => Navigator.pop(context), child: Icon(Icons.close_rounded, size: 22, color: c.subText))),
            Container(
              width: FigmaSize.w(64), height: FigmaSize.w(64),
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange])),
              alignment: Alignment.center,
              child: const Icon(Icons.access_time_rounded, color: Colors.white, size: 32),
            ),
            SizedBox(height: FigmaSize.h(14)),
            Text('Take a break', style: TextStyle(fontSize: FigmaSize.w(17), fontWeight: FontWeight.w800, color: c.text)),
            SizedBox(height: FigmaSize.h(8)),
            Text('Select break duration. You will automatically\ncome back online after the break.', textAlign: TextAlign.center, style: TextStyle(fontSize: FigmaSize.w(13), color: c.subText)),
            SizedBox(height: FigmaSize.h(16)),
            Row(children: [_chip(c, 5), SizedBox(width: FigmaSize.w(12)), _chip(c, 10)]),
            SizedBox(height: FigmaSize.h(18)),
            SizedBox(
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: (_mins == null || _busy) ? null : const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                  color: (_mins == null || _busy) ? c.toggleBg : null,
                ),
                child: ElevatedButton(
                  onPressed: _mins == null || _busy ? null : _submit,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: _busy
                      ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: c.subText))
                      : const Text('Submit', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(AppColors c, int m) {
    final sel = _mins == m;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _mins = m),
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(vertical: FigmaSize.h(13)),
          decoration: BoxDecoration(
            gradient: sel ? const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)]) : null,
            color: sel ? null : c.toggleBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('$m minutes', style: TextStyle(fontWeight: sel ? FontWeight.w800 : FontWeight.w500, color: sel ? Colors.white : c.text, fontSize: FigmaSize.w(14))),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_mins == null) return;
    setState(() => _busy = true);
    try {
      await ApiClient().post('astrologer_api/take_break', {'type': widget.serviceType, 'duration_minutes': _mins}, isAuthRequired: true);
      widget.onBreakStarted();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: AppTheme.divinMagenta));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

// =============================================================================
// WIDGET: Training Videos
// =============================================================================
class _TrainingVideosSection extends StatefulWidget {
  final AppColors c;
  const _TrainingVideosSection({required this.c});
  @override
  State<_TrainingVideosSection> createState() => _TrainingVideosSectionState();
}

class _TrainingVideosSectionState extends State<_TrainingVideosSection> {
  List<TrainingVideo> _videos = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final res = await ApiClient().post('astrologer_api/training_videos', {}, isAuthRequired: true);
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      if (!mounted) return;
      final ok = json['result'] == true || json['status'] == true;
      final list = json['data'] as List<dynamic>? ?? [];
      if (ok && list.isNotEmpty) {
        setState(() {
          _videos = list.map((e) => TrainingVideo.fromJson(e as Map<String, dynamic>)).toList();
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(TrainingVideo v) async {
    final uri = Uri.parse(v.youtubeUrl);
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _videos.isEmpty) return const SizedBox.shrink();
    final c = widget.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(16)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)])),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 15),
                ),
                SizedBox(width: FigmaSize.w(8)),
                Text('Training Videos', style: TextStyle(fontSize: FigmaSize.w(15), fontWeight: FontWeight.w800, color: c.text)),
              ]),
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TrainingVideosScreen())),
                child: Text('View All', style: TextStyle(fontSize: FigmaSize.w(13), color: AppTheme.divinPurple, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        SizedBox(height: FigmaSize.h(10)),
        SizedBox(
          height: FigmaSize.h(160),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(16)),
            itemCount: _videos.length,
            separatorBuilder: (_, __) => SizedBox(width: FigmaSize.w(12)),
            itemBuilder: (_, i) {
              final v = _videos[i];
              return GestureDetector(
                onTap: () => _open(v),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(FigmaSize.w(16)),
                  child: Stack(alignment: Alignment.center, children: [
                    Image.network(
                      v.autoThumbnail,
                      width: FigmaSize.w(160), height: FigmaSize.h(160), fit: BoxFit.cover,
                      loadingBuilder: (_, child, prog) => prog == null ? child : Container(width: FigmaSize.w(160), height: FigmaSize.h(160), color: c.toggleBg, child: Center(child: CircularProgressIndicator(color: AppTheme.divinPurple, strokeWidth: 2))),
                      errorBuilder: (_, __, ___) => Container(width: FigmaSize.w(160), height: FigmaSize.h(160), color: c.toggleBg, child: const Icon(Icons.video_library_rounded, color: Colors.grey, size: 40)),
                    ),
                    Container(
                      width: FigmaSize.w(160), height: FigmaSize.h(160),
                      decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.black.withOpacity(0.65), Colors.transparent], begin: Alignment.bottomCenter, end: Alignment.topCenter)),
                    ),
                    Container(
                      width: 46, height: 46,
                      decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]), boxShadow: [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.5), blurRadius: 14)]),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                    ),
                    Positioned(
                      bottom: FigmaSize.h(8), left: FigmaSize.w(8), right: FigmaSize.w(8),
                      child: Text(v.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AppBarIconBadge extends StatelessWidget {
  final String assetPath;
  final double size;
  final VoidCallback onTap;
  final bool gold;

  const _AppBarIconBadge({required this.assetPath, required this.size, required this.onTap, this.gold = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: FigmaSize.w(38), height: FigmaSize.h(38),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: gold ? const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]) : null,
          color: gold ? null : Colors.white.withOpacity(0.14),
          boxShadow: gold ? [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.35), blurRadius: 8, offset: const Offset(0, 3))] : null,
        ),
        child: Center(child: SvgPicture.asset(assetPath, height: size, width: size, colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn))),
      ),
    );
  }
}