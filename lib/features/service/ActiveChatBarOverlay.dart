import 'package:flutter/material.dart';
import 'package:astrologer_app/features/service/ActiveChatController.dart';
import 'package:astrologer_app/features/service/service/navigationManager.dart';

class ActiveChatBarOverlay extends StatelessWidget {
  const ActiveChatBarOverlay({super.key});

  static const _maroon = Color(0xFF7B1A3A);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ActiveChatController.instance,
      builder: (context, _) {
        final c = ActiveChatController.instance;
        if (!c.active || c.viewingChat) return const SizedBox.shrink();

        return Positioned(
          bottom: 84,
          right: 16,
          child: SafeArea(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(40),
                onTap: () {
                  NavigationManager().openChatScreen(
                    channelId: c.channelId,
                    astroId: c.astroId,
                    userId: c.userId,
                    userName: c.userName,
                    userAvatar: c.userAvatar,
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
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.grey.shade200,
                        child: ClipOval(
                          child: Image.network(
                            c.userAvatar,
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white70),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.userName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black87)),
                          Row(
                            children: [
                              Container(width: 7, height: 7, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                              const SizedBox(width: 5),
                              Text('Chat active · ${c.timeLabel}', style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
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