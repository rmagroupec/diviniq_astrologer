import 'package:astrologer_app/core/widgets/RingingWave.dart';
import 'package:flutter/material.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

class IncomingAudioCallScreen extends StatefulWidget {
  final String channelId;
  final String userName;
  final String profile;
  final String token;

  const IncomingAudioCallScreen({
    super.key,
    required this.channelId,
    required this.userName,
    required this.profile,
    required this.token,
  });

  @override
  State<IncomingAudioCallScreen> createState() =>
      _IncomingAudioCallScreenState();
}

class _IncomingAudioCallScreenState extends State<IncomingAudioCallScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ringController;

  @override
  void initState() {
    super.initState();

    /// 🔔 Ring animation
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    /// 🔊 Play ringtone (FIXED)
    FlutterRingtonePlayer().playRingtone(
      looping: true,
      volume: 0.8,
      asAlarm: false,
    );
  }

  @override
  void dispose() {
    _ringController.dispose();

    /// 🔇 Stop ringtone safely
    FlutterRingtonePlayer().stop();

    super.dispose();
  }

  void _stopAndPop(String result) {
    FlutterRingtonePlayer().stop();

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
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
              const Spacer(),

              /// 🔮 Avatar + Ringing Waves
              SizedBox(
                width: 220,
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _ringController,
                      builder: (_, __) {
                        return RingingWave(
                          animation: _ringController,
                        );
                      },
                    ),
                    CircleAvatar(
                      radius: 60,
                      backgroundImage:
                          NetworkImage(widget.profile),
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
                "Incoming Audio Call",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  letterSpacing: 1.2,
                ),
              ),

              const Spacer(),

              /// ☎️ Buttons
              Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _actionButton(
                      color: Colors.redAccent,
                      icon: Icons.call_end,
                      onTap: () => _stopAndPop('audio_reject'),
                    ),
                    _actionButton(
                      color: Colors.greenAccent,
                      icon: Icons.call,
                      onTap: () => _stopAndPop('audio_accept'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton({
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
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
