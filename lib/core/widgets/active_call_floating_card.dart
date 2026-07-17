// lib/widgets/active_call_floating_card.dart
//
// A horizontal floating bar showing an active call/chat session.
// Slides up from the bottom with a bounce, sits above the bottom nav,
// gently bobs while idle. DivinIQ theme.

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:flutter/material.dart';
import 'package:astrologer_app/features/service/service/navigationManager.dart';

// ─────────────────────────────────────────────────────────────────────────────
abstract class ActiveCallData {
  String? get callType;
  String? get status;
  String? get userName;
  String? get userImage;
  String? get callRate;
  String? get channelId;
  String? get fbChannelId;
}

class _C {
  static const bg    = Color(0xFF1E1624);
  static const white = Colors.white;
  static const grey  = Color(0xFFB0A6B8);
}

class _TypeConfig {
  final List<Color> gradient;
  final IconData     icon;
  final String       label;

  const _TypeConfig({required this.gradient, required this.icon, required this.label});
  Color get accent => gradient.last;
}

_TypeConfig _typeConfig(String? type) {
  switch (type?.toLowerCase()) {
    case 'audio':
      return const _TypeConfig(gradient: [AppTheme.divinMagenta, AppTheme.divinPurple], icon: Icons.phone_in_talk_rounded, label: 'Audio Call');
    case 'video':
      return const _TypeConfig(gradient: [AppTheme.divinOrange, AppTheme.divinGolden], icon: Icons.videocam_rounded, label: 'Video Call');
    default:
      return const _TypeConfig(gradient: [AppTheme.divinPurple, Color(0xFF5B2569)], icon: Icons.chat_bubble_rounded, label: 'Chat');
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widget
// ─────────────────────────────────────────────────────────────────────────────

class ActiveCallFloatingCard extends StatefulWidget {
  final dynamic data2;
  final VoidCallback onTap;
  final VoidCallback? onDismiss;
  final int? timeLeftSeconds;

  /// Distance from the bottom of the screen — raise this to sit higher
  /// above a bottom nav bar. Defaults to 90 (was effectively ~100 before).
  final double bottomOffset;

  const ActiveCallFloatingCard({
    super.key,
    required this.data2,
    required this.onTap,
    this.onDismiss,
    this.timeLeftSeconds,
    this.bottomOffset = 90,
  });

  @override
  State<ActiveCallFloatingCard> createState() => _ActiveCallFloatingCardState();
}

class _ActiveCallFloatingCardState extends State<ActiveCallFloatingCard> with TickerProviderStateMixin {
  late final AnimationController _entrance;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  late final AnimationController _bob;
  late final Animation<double> _bobAnim;

  void _resumeActiveCall() {
    final d = widget.data2;
    if (d == null) return;

    switch (d?.callType?.toString().toLowerCase()) {
      case 'audio':
        NavigationManager().openAudioCallScreen(
          channelId: d?.channelId?.toString() ?? '',
          token: d?.fbChannelId?.toString() ?? '',
        );
        break;
      case 'video':
        NavigationManager().openVideoCallScreen(
          channelId: d?.channelId?.toString() ?? '',
          token: d?.fbChannelId?.toString() ?? '',
        );
        break;
      default:
        NavigationManager().openChatScreen(
          channelId: d?.channelId?.toString() ?? '',
          astroId: d?.astroId?.toString() ?? '',
          userId: d?.userId?.toString() ?? '',
          userName: d?.userName?.toString() ?? '',
          userAvatar: d?.userImage?.toString() ?? '',
        );
        break;
    }
  }

  @override
  void initState() {
    super.initState();

    // Slide-up + fade entrance with a soft overshoot bounce
    _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _slide = Tween<Offset>(begin: const Offset(0, 0.6), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOutBack));
    _fade = CurvedAnimation(parent: _entrance, curve: const Interval(0, 0.5, curve: Curves.easeOut));
    _entrance.forward();

    // Gentle continuous bob while idle
    _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
    _bobAnim = Tween<double>(begin: 0, end: -5).animate(CurvedAnimation(parent: _bob, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _entrance.dispose();
    _bob.dispose();
    super.dispose();
  }

  String _fmtTime(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data2 == null) return const SizedBox.shrink();

    final d      = widget.data2;
    final cfg    = _typeConfig(d?.callType?.toString());
    final name   = d?.userName?.toString()  ?? 'User';
    final image  = d?.userImage?.toString() ?? '';
    final rate   = d?.callRate?.toString()  ?? '0';
    final tLeft  = widget.timeLeftSeconds;
    final lowBal = tLeft != null && tLeft <= 120;

    return Positioned(
      right: 16,
      bottom: widget.bottomOffset,
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _fade,
          child: AnimatedBuilder(
            animation: _bobAnim,
            builder: (context, child) => Transform.translate(offset: Offset(0, _bobAnim.value), child: child),
            child: IntrinsicWidth(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 32),
                child: _Bar(
                  cfg      : cfg,
                  name     : name,
                  image    : image,
                  rate     : rate,
                  tLeft    : tLeft,
                  lowBal   : lowBal,
                  fmtTime  : _fmtTime,
                  onTap    : _resumeActiveCall,
                  onDismiss: widget.onDismiss,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Horizontal bar layout
// ─────────────────────────────────────────────────────────────────────────────

class _Bar extends StatelessWidget {
  final _TypeConfig           cfg;
  final String                name;
  final String                image;
  final String                rate;
  final int?                  tLeft;
  final bool                  lowBal;
  final String Function(int)  fmtTime;
  final VoidCallback          onTap;
  final VoidCallback?         onDismiss;

  const _Bar({
    required this.cfg,
    required this.name,
    required this.image,
    required this.rate,
    required this.tLeft,
    required this.lowBal,
    required this.fmtTime,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
          decoration: BoxDecoration(
            color: _C.bg,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: cfg.accent.withOpacity(0.35), width: 1.2),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 18, offset: const Offset(0, 8)),
              BoxShadow(color: cfg.accent.withOpacity(0.25), blurRadius: 26, offset: const Offset(0, 4)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Avatar(image: image, name: name, gradient: cfg.gradient),
              const SizedBox(width: 10),

              // Type icon badge
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: cfg.gradient)),
                child: Icon(cfg.icon, color: Colors.white, size: 13),
              ),
              const SizedBox(width: 8),

              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _PulseDot(color: cfg.accent),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _C.white, fontSize: 13, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${cfg.label} · ₹$rate/min',
                      style: const TextStyle(color: _C.grey, fontSize: 10.5, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              if (tLeft != null) ...[
                _TimerBadge(tLeft: tLeft!, fmtTime: fmtTime, lowBal: lowBal),
                const SizedBox(width: 8),
              ],

              _ResumeButton(gradient: cfg.gradient, onTap: onTap),

              if (onDismiss != null) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onDismiss,
                  child: Container(
                    width: 26, height: 26,
                    decoration: BoxDecoration(
                      color: AppTheme.divinMagenta.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.divinMagenta.withOpacity(0.4)),
                    ),
                    child: const Icon(Icons.call_end_rounded, color: AppTheme.divinMagenta, size: 13),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
class _PulseDot extends StatefulWidget {
  final Color color;
  const _PulseDot({required this.color});

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double>   _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat(reverse: true);
    _a = Tween<double>(begin: 0.3, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _a,
        child: Container(
          width: 6, height: 6,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: widget.color.withOpacity(0.6), blurRadius: 4, spreadRadius: 1)],
          ),
        ),
      );
}

class _TimerBadge extends StatelessWidget {
  final int                 tLeft;
  final String Function(int) fmtTime;
  final bool                lowBal;

  const _TimerBadge({required this.tLeft, required this.fmtTime, required this.lowBal});

  @override
  Widget build(BuildContext context) {
    final color = lowBal ? AppTheme.divinMagenta : _C.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(fmtTime(tLeft), style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800)),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String image;
  final String name;
  final List<Color> gradient;

  const _Avatar({required this.image, required this.name, required this.gradient});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38, height: 38,
      padding: const EdgeInsets.all(1.6),
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: gradient)),
      child: ClipOval(
        child: image.isNotEmpty
            ? Image.network(image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _Placeholder(name: name))
            : _Placeholder(name: name),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  final String name;
  const _Placeholder({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _C.bg,
      child: Center(
        child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: const TextStyle(color: _C.white, fontSize: 14, fontWeight: FontWeight.w800)),
      ),
    );
  }
}

class _ResumeButton extends StatelessWidget {
  final List<Color>  gradient;
  final VoidCallback onTap;

  const _ResumeButton({required this.gradient, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: gradient.last.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: const Text('Resume', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
      ),
    );
  }
}