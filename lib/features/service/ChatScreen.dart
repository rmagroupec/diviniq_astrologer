import 'dart:io';
import 'package:astrologer_app/features/service/provider/ChatProvider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';

class ChatScreen extends StatefulWidget {
  final String channelId;
  final String astroId;
  final String userId;
  final String userName;
  final String userAvatar;
  const ChatScreen({
    super.key,
    required this.channelId,
    required this.astroId,
    required this.userId,
    required this.userName,
    required this.userAvatar,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
bool _recorderReady = false;
  bool _isRecording = false;
  bool _endSheetShown = false;
  ChatProvider? _chatProviderRef; // ← new: safe reference captured while mounted

  static const _maroon = Color(0xFF7B1A3A);
  static const _gold = Color(0xFFEBC351);

  static const List<String> _emojiList = [
    '😀', '😁', '😂', '🤣', '😊', '🙂', '😉', '😍', '😘', '😎', '🤩', '🥳',
    '🙏', '👍', '👏', '🤝', '❤️', '🔥', '🎉', '🙌', '😢', '😅', '🤔', '😴',
    '🌸', '✨', '🕉️', '😇', '🥰', '😜',
  ];

  @override
  void initState() {
    super.initState();
_initRecorder();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = Provider.of<ChatProvider>(context, listen: false);
      provider.setViewingChatFlag(true); // see note below re: ActiveChatController

      await provider.initializeChat(
        widget.channelId,
        widget.astroId,
        widget.userId,
        senderName: widget.userName,
        userAvatar: widget.userAvatar,
      );
      provider.addListener(_onProviderChange);

      provider.listenTyping(widget.userId);
      provider.markMessagesSeen();
    });
  }

 @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatProviderRef = Provider.of<ChatProvider>(context, listen: false);
  }
  Future<void> _initRecorder() async {
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      debugPrint('[ChatScreen] microphone permission denied');
      return;
    }
    try {
      await _recorder.openRecorder();
      _recorderReady = true;
    } catch (e) {
      debugPrint('[ChatScreen] failed to open recorder: $e');
    }
  }

  void _onProviderChange() {
  final provider = _chatProviderRef;
  if (provider == null || !mounted) return;
  if (provider.chatEnded) _onChatEnded(provider.endReason);
}

@override
void dispose() {
  if (_recorderReady) {
    _recorder.closeRecorder();
  } 
  _chatProviderRef?.removeListener(_onProviderChange); // NEW
  _chatProviderRef?.setViewingChatFlag(false);
  _chatProviderRef?.disposeChat();
  _messageController.dispose();
  super.dispose();
}

  void _onChatEnded(String reason) {
    if (_endSheetShown) return;
    _endSheetShown = true;

    FocusScope.of(context).unfocus();
    final chat = Provider.of<ChatProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(color: _maroon.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.chat_bubble_outline, size: 32, color: _maroon),
              ),
              const SizedBox(height: 18),
              const Text("Consultation Ended", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black87)),
              const SizedBox(height: 8),
              Text(reason, textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: Colors.grey.shade600, height: 1.4)),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8EC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF1E2C0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.timer_outlined, size: 18, color: _maroon),
                    const SizedBox(width: 8),
                    Text("Session duration: ${chat.formattedTimeLeft}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _maroon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: const Text("Done", style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F3),
      appBar: _buildAppBar(context),
      body: Column(
        children: [
          _buildLoyaltyBanner(),
          Expanded(child: _MessageList(astroId: widget.astroId, userAvatar: widget.userAvatar)),
          _buildInputBar(context),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: _gold,
      elevation: 1,
      shadowColor: Colors.black.withOpacity(0.15),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black87),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          Container(
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
            child: CircleAvatar(
              radius: 19,
              backgroundColor: Colors.grey.shade300,
              child: ClipOval(
                child: Image.network(
                  widget.userAvatar, fit: BoxFit.cover, width: 38, height: 38,
                  errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white70),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.userName, style: const TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                Consumer<ChatProvider>(
                  builder: (_, chat, __) => Text(
                    chat.isElapsedMode ? "⏱ ${chat.formattedTimeLeft} elapsed" : "⏱ ${chat.formattedTimeLeft} left",
                    style: const TextStyle(color: Color(0xFF2E7D32), fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.sticky_note_2_outlined, color: Colors.black87),
          tooltip: "Notes",
          onPressed: () => _openNotesSheet(context),
        ),
        TextButton(
          onPressed: () => _showEndChatDialog(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
            child: const Text("End", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  Widget _buildLoyaltyBanner() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(8),
      child: Row(
        children: const [
          Icon(Icons.star, color: Colors.orange, size: 18),
          SizedBox(width: 8),
          Text("Yay! Just 08:16 minutes more to become a loyal user.", style: TextStyle(color: Colors.brown, fontSize: 12)),
        ],
      ),
    );
  }

  Future<void> _pickAndSendImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    final chat = Provider.of<ChatProvider>(context, listen: false);
    final ok = await chat.sendImageFile(File(picked.path));
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Image upload failed. Please try again.")));
    }
  }

Future<void> _toggleRecording() async {
    if (!_recorderReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Microphone isn't ready. Check mic permission and try again.")),
      );
      return;
    }
    final chat = Provider.of<ChatProvider>(context, listen: false);

    if (_isRecording) {
      final path = await _recorder.stopRecorder();
      setState(() => _isRecording = false);
      if (path == null) return;

      final ok = await chat.sendAudioFile(File(path));
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Voice message failed to send.")));
      }
   } else {
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.aac';
      try {
        await _recorder.startRecorder(
          toFile: path,
          codec: Codec.aacADTS, // real, natively-recordable codec on Android + iOS — Codec.mp3 only decodes on Android
          sampleRate: 44100,
          numChannels: 1,
        );
        setState(() => _isRecording = true);
      }  catch (e) {
        debugPrint('[ChatScreen] startRecorder failed: $e');
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't start recording.")));
      }
    }
  }

  void _showEmojiPicker(BuildContext context) {
    final chat = Provider.of<ChatProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => SizedBox(
        height: 260,
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
          itemCount: _emojiList.length,
          itemBuilder: (_, i) => InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              _messageController.text += _emojiList[i];
              chat.setTyping(true);
            },
            child: Center(child: Text(_emojiList[i], style: const TextStyle(fontSize: 24))),
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar(BuildContext context) {
    final chat = Provider.of<ChatProvider>(context);
    if (chat.chatEnded) {
      return Container(
        padding: const EdgeInsets.all(12),
        alignment: Alignment.center,
        child: const Text("Chat ended", style: TextStyle(color: Colors.grey)),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            IconButton(icon: const Icon(Icons.sentiment_satisfied_alt, color: Colors.black54), onPressed: () => _showEmojiPicker(context)),
            IconButton(
              icon: chat.isSendingMedia
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.attach_file, color: Colors.black54),
              onPressed: chat.isSendingMedia ? null : _pickAndSendImage,
            ),
            Expanded(
              child: !_isRecording
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(color: const Color(0xFFF3F3F3), borderRadius: BorderRadius.circular(24)),
                      child: TextFormField(
                        controller: _messageController,
                        decoration: const InputDecoration(hintText: "Type a message", border: InputBorder.none),
                        onChanged: (value) => chat.setTyping(value.isNotEmpty),
                      ),
                    )
                  : const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Row(children: [
                        Icon(Icons.fiber_manual_record, color: Colors.red, size: 14),
                        SizedBox(width: 6),
                        Text("Recording…", style: TextStyle(color: Colors.red)),
                      ]),
                    ),
            ),
            IconButton(
              icon: Icon(_isRecording ? Icons.stop_circle : Icons.mic, color: _isRecording ? Colors.red : Colors.black54),
              onPressed: _toggleRecording,
            ),
            const SizedBox(width: 4),
            CircleAvatar(
              backgroundColor: _maroon,
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                onPressed: _isRecording
                    ? null
                    : () {
                        final text = _messageController.text.trim();
                        if (text.isEmpty) return;
                        chat.sendTextMessage(text);
                        _messageController.clear();
                        chat.setTyping(false); // .clear() doesn't fire onChanged — must clear explicitly
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }

 void _showEndChatDialog(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return AlertDialog(
          title: const Text("End Chat"),
          content: const Text("Are you sure you want to end this chat session?"),
          actions: [
            TextButton(
              child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("End Chat"),
              onPressed: () async {
                Navigator.pop(context); // just close the confirm dialog
                await chatProvider.endChatApi(widget.channelId);
                // no manual Navigator.pop(context) for ChatScreen here —
                // handleChatEnded() -> chatEnded listener -> _onChatEnded()
                // shows the summary sheet, and its own "Done" button does
                // the actual pop back out of ChatScreen.
              },
            ),
          ],
        );
      },
    );
  }

  void _openNotesSheet(BuildContext context) {
    final noteController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
          child: Container(
            height: MediaQuery.of(sheetCtx).size.height * 0.68,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Consumer<ChatProvider>(
              builder: (_, c, __) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 4),
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: _maroon.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.sticky_note_2_outlined, color: _maroon, size: 18),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text("Your Private Notes", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.black87)),
                        ),
                        IconButton(icon: Icon(Icons.close, color: Colors.grey.shade500), onPressed: () => Navigator.pop(sheetCtx)),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: c.notes.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.edit_note, size: 44, color: Colors.grey.shade300),
                                const SizedBox(height: 10),
                                Text("No notes yet", style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w600, fontSize: 14)),
                                const SizedBox(height: 4),
                                Text(
                                  "Jot down anything worth remembering\nabout this consultation.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12.5, height: 1.4),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            itemCount: c.notes.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final n = c.notes[i];
                              return Container(
                                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF8EC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFF1E2C0)),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(n.text, style: const TextStyle(fontSize: 13.5, color: Colors.black87, height: 1.35)),
                                          const SizedBox(height: 6),
                                          Text(c.formatTime(n.dateTime), style: TextStyle(fontSize: 10.5, color: Colors.grey.shade500)),
                                        ],
                                      ),
                                    ),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () => c.deleteNote(n.id),
                                      child: Padding(
                                        padding: const EdgeInsets.all(6),
                                        child: Icon(Icons.delete_outline, size: 18, color: Colors.grey.shade400),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 10, 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, -2))],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(color: const Color(0xFFF3F3F3), borderRadius: BorderRadius.circular(24)),
                            child: TextField(
                              controller: noteController,
                              minLines: 1,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText: "Add a private note...",
                                hintStyle: TextStyle(fontSize: 13.5, color: Colors.grey),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 12),
                              ),
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: _maroon,
                          child: IconButton(
                            icon: const Icon(Icons.check, color: Colors.white, size: 18),
                            onPressed: () {
                              final text = noteController.text.trim();
                              if (text.isEmpty) return;
                              c.addNote(text);
                              noteController.clear();
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MessageList extends StatefulWidget {
  final String astroId;
  final String userAvatar;
  const _MessageList({required this.astroId, required this.userAvatar});

  @override
  State<_MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<_MessageList> {
  @override
  Widget build(BuildContext context) {
    return Consumer<ChatProvider>(
      builder: (context, chat, _) {
        final showTyping = chat.isOtherTyping;
        final itemCount = chat.messages.length + (showTyping ? 1 : 0);

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          itemCount: itemCount,
          itemBuilder: (context, index) {
            if (showTyping && index == chat.messages.length) {
              return _bubbleShell(context: context, isMe: false, avatar: widget.userAvatar, child: const _TypingDots());
            }

            final msg = chat.messages[index];
            final bool isMe = msg.from == widget.astroId;

            return _bubbleShell(
              context: context,
              isMe: isMe,
              avatar: isMe ? null : widget.userAvatar,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (msg.type == "image")
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        msg.message, width: 200, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 200, height: 120, color: Colors.grey.shade100,
                          child: const Icon(Icons.broken_image, color: Colors.grey),
                        ),
                      ),
                    )
                  else if (msg.type == "audio")
                    _AudioBubble(url: msg.message)
                  else
                    Text(msg.message, style: const TextStyle(color: Colors.black87, fontSize: 14.5, height: 1.3)),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(chat.formatTime(msg.dateTime), style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                      if (isMe) ...[
                        const SizedBox(width: 3),
                        Icon(Icons.done_all, size: 13, color: msg.seen ? Colors.blue.shade400 : Colors.grey.shade400),
                      ],
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _bubbleShell({required BuildContext context, required bool isMe, String? avatar, required Widget child}) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: Colors.grey.shade200,
              child: ClipOval(
                child: Image.network(
                  avatar ?? '', width: 28, height: 28, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Icon(Icons.person, size: 16, color: Colors.grey.shade400),
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
            decoration: BoxDecoration(
              color: isMe ? const Color(0xFFFFF3D6) : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(14),
                topRight: const Radius.circular(14),
                bottomLeft: Radius.circular(isMe ? 14 : 2),
                bottomRight: Radius.circular(isMe ? 2 : 14),
              ),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 6, offset: const Offset(0, 2))],
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          return AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) {
              final t = (_ctrl.value + i * 0.2) % 1.0;
              final scale = 0.6 + (0.4 * (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0));
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Transform.scale(
                  scale: scale,
                  child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF7B1A3A), shape: BoxShape.circle)),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}

class _AudioBubble extends StatefulWidget {
  final String url;
  const _AudioBubble({required this.url});
  @override
  State<_AudioBubble> createState() => _AudioBubbleState();
}

class _AudioBubbleState extends State<_AudioBubble> {
  final _player = AudioPlayer();
  bool _playing = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player.onDurationChanged.listen((d) => setState(() => _duration = d));
    _player.onPositionChanged.listen((p) => setState(() => _position = p));
    _player.onPlayerComplete.listen((_) => setState(() {
          _playing = false;
          _position = Duration.zero;
        }));
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(1, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return "$m:$s";
  }

  @override
  Widget build(BuildContext context) {
    final progress = _duration.inMilliseconds == 0 ? 0.0 : _position.inMilliseconds / _duration.inMilliseconds;
    return SizedBox(
      width: 200,
      child: Row(
        children: [
          IconButton(
            icon: Icon(_playing ? Icons.pause_circle_filled : Icons.play_circle_fill, color: const Color(0xFF7B1A3A)),
            onPressed: () async {
              if (_playing) {
                await _player.pause();
              } else {
                await _player.play(UrlSource(widget.url));
              }
              setState(() => _playing = !_playing);
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(value: progress.clamp(0, 1), color: const Color(0xFF7B1A3A), backgroundColor: Colors.grey.shade200),
                const SizedBox(height: 2),
                Text("${_fmt(_position)} / ${_fmt(_duration)}", style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}