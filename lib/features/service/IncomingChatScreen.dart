import 'package:astrologer_app/core/widgets/RingingWave.dart';
import 'package:flutter/material.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

class IncomingChatRequestScreen extends StatefulWidget {
  final String userName;
  final String userAvatar;
  final String messagePreview;

  const IncomingChatRequestScreen({
    super.key,
    required this.userName,
    required this.userAvatar,
    required this.messagePreview,
  });

  @override
  State<IncomingChatRequestScreen> createState() => _IncomingChatRequestScreenState();
}

class _IncomingChatRequestScreenState extends State<IncomingChatRequestScreen>
   with SingleTickerProviderStateMixin {
  bool _isHandled = false;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    FlutterRingtonePlayer().playRingtone(looping: true, volume: 0.8, asAlarm: false);
  }

  @override
  void dispose() {
    FlutterRingtonePlayer().stop();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _handleAccept() {
    if (_isHandled) return;
    setState(() => _isHandled = true);
    FlutterRingtonePlayer().stop();
    Navigator.of(context).pop('accept');
  }

  void _handleDecline() {
    if (_isHandled) return;
    setState(() => _isHandled = true);
    FlutterRingtonePlayer().stop();
    Navigator.of(context).pop('decline');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          // ── Same dark gradient background as IncomingAudioCallScreen ──
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF0F0C29),
                Color(0xFF302B63),
                Color(0xFF24243E),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 20),
                Text(
                  "Incoming Chat Request",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),

                const Spacer(),

                // ── Avatar + ringing wave, same pattern as audio screen ──
                SizedBox(
                  width: 220,
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AnimatedBuilder(
                        animation: _pulseCtrl,
                        builder: (_, __) => RingingWave(animation: _pulseCtrl),
                      ),
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.white10,
                        child: ClipOval(
                          child: Image.network(
                            widget.userAvatar,
                            width: 116,
                            height: 116,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.person,
                              size: 54,
                              color: Colors.white.withOpacity(0.6),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  widget.userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  "wants to start a chat with you",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    letterSpacing: 1.0,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 20),

                // ── Message preview card, restyled for the dark theme ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.15)),
                    ),
                    child: Text(
                      widget.messagePreview,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.white.withOpacity(0.9),
                        height: 1.4,
                      ),
                    ),
                  ),
                ),

                const Spacer(),

                // ── Accept / Decline buttons, same visual language as the
                // circular glow buttons used on the audio/video screens ──
                Padding(
                  padding: const EdgeInsets.only(bottom: 40),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _actionButton(
                        color: Colors.redAccent,
                        icon: Icons.close,
                        onTap: _isHandled ? null : _handleDecline,
                      ),
                      _actionButton(
                        color: Colors.greenAccent,
                        icon: Icons.chat_bubble,
                        onTap: _isHandled ? null : _handleAccept,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionButton({
    required Color color,
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 75,
        height: 75,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.6),
              blurRadius: 20,
              spreadRadius: 3,
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 32),
      ),
    );
  }
}