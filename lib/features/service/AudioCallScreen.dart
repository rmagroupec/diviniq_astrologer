import 'package:astrologer_app/features/service/provider/audio_call_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:astrologer_app/MainNavScreen.dart';
import 'package:astrologer_app/features/service/ActiveCallController.dart'; 
class AudioCallScreen extends StatefulWidget {
  final String channelId;
  final String token;

  const AudioCallScreen({
    super.key,
    required this.channelId,
    required this.token,
  });

  @override
  State<AudioCallScreen> createState() => _AudioCallScreenState();
}

class _AudioCallScreenState extends State<AudioCallScreen> {
  bool _started = false;
  bool _endDialogShown = false;
  AudioCallProvider? _providerRef; // safe reference, captured while mounted — never call Provider.of in dispose()

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _providerRef = context.read<AudioCallProvider>();
    _providerRef!.setViewingCallFlag(true);

    if (_started) return;
    _started = true;

    _providerRef!.init(channelId: widget.channelId, token: widget.token);
    _providerRef!.addListener(_onProviderChange);
  }

  void _onProviderChange() {
    final provider = _providerRef;
    if (provider == null) return;
    if (provider.sessionEnded && !_endDialogShown) {
      _endDialogShown = true;
      _showEndedDialog(provider.endReason);
    }
  }

  void _showEndedDialog(String reason) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("Call Ended"),
        content: Text(reason),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // dialog
              Navigator.pop(context); // AudioCallScreen
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

@override
  void dispose() {
    _providerRef?.removeListener(_onProviderChange);
    _providerRef?.setViewingCallFlag(false);
    super.dispose();
  }

  // ...rest of build()/UI unchanged...R

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudioCallProvider>();

    return PopScope(
      canPop: true, // allow the screen itself to close
     onPopInvokedWithResult: (didPop, result) {
    final provider = _providerRef;

    // Call already ended (backend/RTDB/FCM already tore it down) —
    // there's nothing left to "minimize". Stop the floating card too,
    // so the astrologer side doesn't show a dead active call.
    if (provider != null && provider.sessionEnded) {
      ActiveCallController.instance.stop();
      debugPrint('[AudioCallScreen] back pressed after call already ended — not minimizing');
      return;
    }

    // The call lives in AudioCallProvider at the app level (see
    // main.dart MultiProvider) — popping this screen only removes the
    // UI, it does NOT touch the Agora engine or call provider.end().
    if (didPop) {
      debugPrint('[AudioCallScreen] back pressed — minimizing, call stays active');
    }
  },   child: Scaffold(
        body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF6B029), // DivinIQ gold
              Color(0xFF0C1B2D), // deep blue
            ],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            /// ================= CALL INFO =================
            Positioned(
              top: 140,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.black26,
                    child: Icon(
                      Icons.person,
                      size: 60,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Audio Call',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    provider.joined
                        ? provider.duration
                        : 'Calling...',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),

            /// ================= BOTTOM CONTROLS =================
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: const BoxDecoration(
                  color: Color(0x4C373737),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(18),
                    topRight: Radius.circular(18),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    /// 🔊 Speaker
                    _audioButton(
                      icon: provider.speakerOn
                          ? Icons.volume_up
                          : Icons.hearing,
                      label: 'Speaker',
                      active: provider.speakerOn,
                      onTap: provider.toggleSpeaker,
                    ),

                    /// 🎤 Mute
                    _audioButton(
                      icon: provider.muted
                          ? Icons.mic_off
                          : Icons.mic,
                      label: 'Mute',
                      active: provider.muted,
                      onTap: provider.toggleMute,
                    ),

                    /// ⏸ Hold / Resume
                    _audioButton(
                      icon: provider.onHold
                          ? Icons.play_arrow
                          : Icons.pause,
                      label: provider.onHold ? 'Resume' : 'Hold',
                      active: provider.onHold,
                      onTap: provider.toggleHold,
                    ),

                    /// ❌ End Call
                    GestureDetector(
                      onTap: () async {
                        await provider.end();
                        if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => MainNavScreen()),
        (route) => false,
      );
    }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.red,
                            child: Icon(
                              Icons.call_end,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'End',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      )
    );
  }

  Widget _audioButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: CircleAvatar(
            radius: 26,
            backgroundColor:
                active ? Colors.redAccent.withOpacity(0.8) : Colors.white24,
            child: Icon(icon, color: Colors.white),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70),
        ),
      ],
    );
  }
}
