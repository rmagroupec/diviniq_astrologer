// lib/features/live/PujaLiveScreen.dart
// ── Matches VideoCallScreen's black-canvas + gradient top-bar + PiP pattern ──
// ── Uses context.colors (AppColors extension) + FigmaSize, no hardcoded UI ──

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/features/live/provider/PujaLiveProvider.dart';
import 'package:astrologer_app/features/modal/PujaBookingModel.dart';
import 'package:astrologer_app/features/service/provider/ChatProvider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:astrologer_app/MainNavScreen.dart';

class PujaLiveScreen extends StatefulWidget {
  final PoojaBooking booking;
  final String agoraToken;
  const PujaLiveScreen({super.key, required this.booking, required this.agoraToken});

  @override
  State<PujaLiveScreen> createState() => _PujaLiveScreenState();
}

class _PujaLiveScreenState extends State<PujaLiveScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _initDone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initDone) return;
    _initDone = true;

    final live = context.read<PujaLiveProvider>();
    final chat = context.read<ChatProvider>();

    live.startBroadcast(
      channelId: widget.booking.channelId,
      token: widget.agoraToken,
    );

    chat.initializeChat(
  widget.booking.channelId,   // groupId  (positional)
  widget.booking.astrologerId, // senderId (positional)
  'broadcast',                 // receiverId (positional)
  senderName: widget.booking.astrologerName, // named optional
);
    // chat.listenMessages();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _endLive() async {
    await context.read<PujaLiveProvider>().endBroadcast();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => MainNavScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final live = context.watch<PujaLiveProvider>();
    final chat = context.watch<ChatProvider>();

    return WillPopScope(
      onWillPop: () async => false, // same pattern as VideoCallScreen — no accidental pop mid-live
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // ── Local camera preview — full screen (astrologer is the broadcaster) ──
            SizedBox.expand(
              child: live.isJoined
                  ? AgoraVideoView(
                      controller: VideoViewController(
                        rtcEngine: live.engine!,
                        canvas: const VideoCanvas(uid: 0),
                      ),
                    )
                  : Container(
                      color: Colors.black,
                      child: const Center(
                        child: CircularProgressIndicator(color: Colors.white54),
                      ),
                    ),
            ),

            // ── Top gradient — identical to VideoCallScreen ──
            Positioned(
              top: 0, left: 0, right: 0,
              child: Container(
                height: MediaQuery.of(context).padding.top + FigmaSize.h(80),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black54, Colors.transparent],
                  ),
                ),
              ),
            ),

            // ── Top bar: back / LIVE badge / viewer count ──
            Positioned(
              top: MediaQuery.of(context).padding.top + FigmaSize.h(8),
              left: FigmaSize.w(12), right: FigmaSize.w(12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _endLive,
                    child: Container(
                      width: FigmaSize.w(36), height: FigmaSize.w(36),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black45,
                      ),
                      child: const Icon(Icons.close, color: Colors.white, size: 20),
                    ),
                  ),
                  SizedBox(width: FigmaSize.w(10)),

                  // LIVE badge — same magenta→orange gradient as the "isLive" booking card
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: FigmaSize.w(10), vertical: FigmaSize.h(5)),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [AppTheme.divinMagenta, AppTheme.divinOrange],
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.circle, color: Colors.white, size: 8),
                        SizedBox(width: FigmaSize.w(5)),
                        Text('LIVE',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: FigmaSize.sp(12),
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // viewer count
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: FigmaSize.w(10), vertical: FigmaSize.h(5)),
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.visibility, color: Colors.white70, size: 14),
                        SizedBox(width: FigmaSize.w(5)),
                        Text('${live.viewerCount}',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: FigmaSize.sp(12),
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Puja type label under top bar ──
            Positioned(
              top: MediaQuery.of(context).padding.top + FigmaSize.h(52),
              left: FigmaSize.w(12),
              child: Text(
                widget.booking.pujaType,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: FigmaSize.sp(14),
                  fontWeight: FontWeight.w700,
                  shadows: const [Shadow(blurRadius: 6, color: Colors.black87)],
                ),
              ),
            ),

            // ── Live chat feed — bottom-left, transparent over video (Instagram-live style) ──
            Positioned(
              left: FigmaSize.w(12),
              right: FigmaSize.w(90),
              bottom: FigmaSize.h(90),
              height: FigmaSize.h(220),
              child: ListView.builder(
                controller: _scrollCtrl,
                reverse: true,
                itemCount: chat.messages.length,
                itemBuilder: (_, i) {
                  final m = chat.messages[chat.messages.length - 1 - i];
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: FigmaSize.h(3)),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: FigmaSize.w(10), vertical: FigmaSize.h(6)),
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: RichText(
                        text: TextSpan(
                          style: TextStyle(fontSize: FigmaSize.sp(12.5)),
                          children: [
                            TextSpan(
                              text: '${m.name} ',
                              style: const TextStyle(
                                  color: AppTheme.divinGolden,
                                  fontWeight: FontWeight.w700),
                            ),
                            TextSpan(
                              text: m.message,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // ── Message input + end-live control ──
            Positioned(
              left: FigmaSize.w(12), right: FigmaSize.w(12),
              bottom: MediaQuery.of(context).padding.bottom + FigmaSize.h(16),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(14)),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: TextField(
                        controller: _msgCtrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Say something...',
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onChanged: (v) => chat.setTyping(v.isNotEmpty),
                        onSubmitted: (_) => _send(chat),
                      ),
                    ),
                  ),
                  SizedBox(width: FigmaSize.w(8)),

                  // send — gold/purple gradient circle, matches app accent language
                  GestureDetector(
                    onTap: () => _send(chat),
                    child: Container(
                      width: FigmaSize.w(44), height: FigmaSize.w(44),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppTheme.divinGolden, AppTheme.divinPurple],
                        ),
                      ),
                      child: const Icon(Icons.send, color: Colors.white, size: 18),
                    ),
                  ),
                  SizedBox(width: FigmaSize.w(8)),

                  // end live — red, same weight as VideoCallScreen's End Call
                  GestureDetector(
                    onTap: _endLive,
                    child: Container(
                      width: FigmaSize.w(44), height: FigmaSize.w(44),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.divinMagenta,
                      ),
                      child: const Icon(Icons.call_end, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _send(ChatProvider chat) {
    if (_msgCtrl.text.trim().isEmpty) return;
    chat.sendTextMessage(_msgCtrl.text.trim());
    chat.setTyping(false);
    _msgCtrl.clear();
  }
}