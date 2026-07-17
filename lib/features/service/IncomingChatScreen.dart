import 'package:flutter/material.dart';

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

  static const _maroon = Color(0xFF7B1A3A);
  static const _gold = Color(0xFFEBC351);

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _handleAccept() {
    if (_isHandled) return;
    setState(() => _isHandled = true);
    Navigator.of(context).pop('accept');
  }

  void _handleDecline() {
    if (_isHandled) return;
    setState(() => _isHandled = true);
    Navigator.of(context).pop('decline');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const SizedBox(height: 24),
                const Text("Incoming Chat Request", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.black87)),
                const Spacer(),

                // Pulsing avatar ring
                SizedBox(
                  width: 160,
                  height: 160,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ...List.generate(2, (i) {
                        return AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (_, __) {
                            final t = (_pulseCtrl.value + (i * 0.5)) % 1.0;
                            return Opacity(
                              opacity: (1 - t) * 0.5,
                              child: Container(
                                width: 120 + t * 60,
                                height: 120 + t * 60,
                                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _maroon, width: 2)),
                              ),
                            );
                          },
                        );
                      }),
                      CircleAvatar(
                        radius: 55,
                        backgroundColor: Colors.grey.shade200,
                        child: ClipOval(
                          child: Image.network(
                            widget.userAvatar,
                            width: 110, height: 110, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(Icons.person, size: 50, color: Colors.grey.shade400),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                Text(widget.userName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.black87)),
                const SizedBox(height: 6),
                const Text("wants to start a chat with you", style: TextStyle(color: Colors.grey, fontSize: 13)),

                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _gold.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _gold.withOpacity(0.5)),
                  ),
                  child: Text(
                    widget.messagePreview,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13.5, color: Colors.black87, height: 1.4),
                  ),
                ),

                const Spacer(),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isHandled ? null : _handleDecline,
                        icon: const Icon(Icons.close, color: Colors.red),
                        label: const Text("Decline", style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isHandled ? null : _handleAccept,
                        icon: const Icon(Icons.chat_bubble, color: Colors.white, size: 18),
                        label: const Text("Accept", style: TextStyle(fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _maroon,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}