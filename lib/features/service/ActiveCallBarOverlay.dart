import 'package:flutter/material.dart';
import 'ActiveCallController.dart';
import 'package:astrologer_app/features/service/service/navigationManager.dart';

class ActiveCallBarOverlay extends StatelessWidget {
  const ActiveCallBarOverlay({super.key});

  static const _maroon = Color(0xFF7B1A3A);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ActiveCallController.instance,
      builder: (context, _) {
        final c = ActiveCallController.instance;
        if (!c.active || c.viewingCall) return const SizedBox.shrink();

        return Positioned(
          bottom: 150, // sits above ActiveChatBarOverlay so both can show at once
          right: 16,
          child: SafeArea(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(40),
                onTap: () {
                  // TODO: confirm NavigationManager has (or add) a method
                  // that just pushes AudioCallScreen directly for an
                  // ALREADY-ACCEPTED call — do not reuse
                  // showIncomingAudioCall() here, since that's the ringing
                  // UI for a brand new incoming call, not resuming one
                  // already in progress.
                  NavigationManager().openAudioCallScreen(
                    channelId: c.channelId,
                    token: c.token,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(40),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 6)),
                    ],
                    border: Border.all(color: const Color(0xFFF1D7DE)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40, height: 40,
                        decoration: const BoxDecoration(color: _maroon, shape: BoxShape.circle),
                        child: const Icon(Icons.call, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Audio call active', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black87)),
                          Row(
                            children: [
                              Container(width: 7, height: 7, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                              const SizedBox(width: 5),
                              Text(c.timeLabel, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
                            ],
                          ),
                        ],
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
}