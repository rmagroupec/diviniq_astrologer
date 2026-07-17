import 'dart:async';
import 'dart:math';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:flutter/material.dart';
import 'GiftOverlayController.dart';

class GiftReceivedOverlay extends StatelessWidget {
  const GiftReceivedOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GiftOverlayController.instance,
      builder: (context, _) {
        final ctrl = GiftOverlayController.instance;
        return IgnorePointer(
          ignoring: !ctrl.visible,
          child: ctrl.visible
              ? _GiftCelebration(
                  key: ValueKey('${ctrl.senderName}-${ctrl.message}-${DateTime.now().millisecondsSinceEpoch}'),
                  senderName: ctrl.senderName,
                  message: ctrl.message,
                  onDismiss: ctrl.dismiss,
                )
              : const SizedBox.shrink(),
        );
      },
    );
  }
}

class _GiftCelebration extends StatefulWidget {
  final String senderName;
  final String message;
  final VoidCallback onDismiss;

  const _GiftCelebration({super.key, required this.senderName, required this.message, required this.onDismiss});

  @override
  State<_GiftCelebration> createState() => _GiftCelebrationState();
}

class _GiftCelebrationState extends State<_GiftCelebration> with TickerProviderStateMixin {
  late final AnimationController _entrance;
  late final AnimationController _loop;
  late final AnimationController _confetti;
  late final Animation<double> _scale;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  Timer? _autoHide;

  final List<_Spark> _sparks = List.generate(18, (i) => _Spark(i));

  @override
  void initState() {
    super.initState();

    _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _scale = CurvedAnimation(parent: _entrance, curve: Curves.elasticOut);
    _fade = CurvedAnimation(parent: _entrance, curve: const Interval(0, 0.4, curve: Curves.easeOut));
    _slide = Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOutBack));

    _loop = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
    _confetti = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..forward();

    _entrance.forward();
    _autoHide = Timer(const Duration(seconds: 5), _dismiss);
  }

  void _dismiss() {
    _entrance.reverse().then((_) => widget.onDismiss());
  }

  @override
  void dispose() {
    _entrance.dispose();
    _loop.dispose();
    _confetti.dispose();
    _autoHide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Dimmed backdrop for focus
        FadeTransition(
          opacity: _fade,
          child: GestureDetector(
            onTap: _dismiss,
            child: Container(color: Colors.black.withOpacity(0.35)),
          ),
        ),

        // Confetti burst
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _confetti,
              builder: (context, _) => CustomPaint(
                painter: _ConfettiPainter(progress: _confetti.value, sparks: _sparks),
              ),
            ),
          ),
        ),

        // Main card
        Center(
          child: SlideTransition(
            position: _slide,
            child: ScaleTransition(
              scale: _scale,
              child: FadeTransition(
                opacity: _fade,
                child: GestureDetector(
                  onTap: _dismiss,
                  child: _buildCard(context),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context) {
    return Container(
      width: 300,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [AppTheme.divinPurple, Color(0xFF3D1548)],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.15), width: 1.2),
        boxShadow: [
          BoxShadow(color: AppTheme.divinPurple.withOpacity(0.55), blurRadius: 40, spreadRadius: 4, offset: const Offset(0, 16)),
          BoxShadow(color: AppTheme.divinGolden.withOpacity(0.25), blurRadius: 60, spreadRadius: -10),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Glowing bouncing gift icon
          AnimatedBuilder(
            animation: _loop,
            builder: (context, child) {
              final bounce = Curves.easeInOut.transform(_loop.value);
              return Transform.translate(
                offset: Offset(0, -6 * bounce),
                child: Transform.rotate(
                  angle: (bounce - 0.5) * 0.18,
                  child: child,
                ),
              );
            },
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [AppTheme.divinGolden, AppTheme.divinOrange],
                ),
                boxShadow: [
                  BoxShadow(color: AppTheme.divinGolden.withOpacity(0.6), blurRadius: 30, spreadRadius: 2),
                ],
              ),
              child: const Center(child: Text('🎁', style: TextStyle(fontSize: 42))),
            ),
          ),

          const SizedBox(height: 18),

          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [AppTheme.divinGolden, Colors.white, AppTheme.divinGolden],
            ).createShader(bounds),
            child: const Text(
              'GIFT RECEIVED!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 20,
                letterSpacing: 1.2,
              ),
            ),
          ),

          const SizedBox(height: 10),

          if (widget.senderName.isNotEmpty) ...[
            Text(
              widget.senderName,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 4),
          ],

          Text(
            widget.message,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13, height: 1.4),
          ),

          const SizedBox(height: 22),

          GestureDetector(
            onTap: _dismiss,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.14),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withOpacity(0.25)),
              ),
              child: const Text(
                'Awesome! ✨',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Confetti particle system ──────────────────────────────────────────────

class _Spark {
  final double angle;
  final double distance;
  final double size;
  final Color color;
  final double rotationSpeed;

  _Spark(int seed)
      : angle = (Random(seed * 7).nextDouble() * 2 * pi),
        distance = 80 + Random(seed * 13).nextDouble() * 160,
        size = 4 + Random(seed * 3).nextDouble() * 6,
        rotationSpeed = (Random(seed * 5).nextDouble() - 0.5) * 8,
        color = [
          AppTheme.divinGolden,
          AppTheme.divinOrange,
          AppTheme.divinMagenta,
          Colors.white,
        ][seed % 4];
}

class _ConfettiPainter extends CustomPainter {
  final double progress; // 0 → 1
  final List<_Spark> sparks;

  _ConfettiPainter({required this.progress, required this.sparks});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final center = Offset(size.width / 2, size.height * 0.35);
    // ease-out burst then fall + fade
    final burst = Curves.easeOut.transform((progress * 2.5).clamp(0, 1).toDouble());
    final fade = (1 - ((progress - 0.4) / 0.6)).clamp(0.0, 1.0);
    final fall = progress * progress * 120;

    for (final s in sparks) {
      final dx = cos(s.angle) * s.distance * burst;
      final dy = sin(s.angle) * s.distance * burst + fall;
      final pos = center + Offset(dx, dy);
      final paint = Paint()..color = s.color.withOpacity(fade * 0.9);

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(progress * s.rotationSpeed);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s.size, height: s.size * 1.6),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.progress != progress;
}