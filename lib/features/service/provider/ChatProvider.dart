import 'dart:async';
import 'dart:io';

import 'package:astrologer_app/features/service/model/chat_message.dart';
import 'package:astrologer_app/features/service/service/ChatService.dart';
import 'package:astrologer_app/service/ChatCallStatusService.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:astrologer_app/features/service/ActiveChatController.dart'; // adjust path to match where you put this file

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();
  final callStatusService = CallStatusService();

  String? _groupId;
  String? _senderId; // astrologer id
  String? _receiverId; // user id
  String? _senderName;
  String? _authToken;

  List<ChatMessage> messages = [];
  StreamSubscription? _messageSub;

  /// TODO: verify this key matches whatever you actually use elsewhere to
  /// store the astrologer's login token (e.g. wherever CallStatusService
  /// gets its token from). "token" is a common default — change if needed.
final _storage = const FlutterSecureStorage();

  Future<String> _resolveAuthToken() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      return token ?? '';
    } catch (e) {
      debugPrint('[ChatProvider] failed to read auth token: $e');
      return '';
    }
  }

  Future<void> initializeChat(
  String groupId,
  String senderId,
  String receiverId, {
  String senderName = "",
  String userAvatar = "",
}) async {
  _groupId = groupId;
  _senderId = senderId;
  _receiverId = receiverId;
  _senderName = senderName;

  // NEW — clear any leftover state from a previous chat session so a new
  // chat never inherits a stale "ended" flag or old messages.
  _chatEnded = false;
  _endReason = "Chat has been ended by User";
  messages = [];

  _authToken = await _resolveAuthToken();
    if (_authToken == null || _authToken!.isEmpty) {
      debugPrint('[ChatProvider] ⚠️ auth token is EMPTY — uploads will fail with 401. Fix _resolveAuthToken().');
    }

    ActiveChatController.instance.start(
      channelId: groupId,
      astroId: senderId,
      userId: receiverId,
      userName: senderName,
      userAvatar: userAvatar,
    );

    _listenMessages();
    _listenNotes();
    _listenCallSession();
  }
  void setViewingChatFlag(bool v) {
    ActiveChatController.instance.setViewingChat(v);
  }

  void _listenMessages() {
    if (_groupId == null || _senderId == null || _receiverId == null) return;
    _messageSub?.cancel();
    _messageSub = _chatService
        .getMessages(groupId: _groupId!, senderId: _senderId!, receiverId: _receiverId!)
        .listen(
      (list) {
        messages = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('[ChatProvider] messages stream ERROR: $e'),
    );
  }

  // ── end-of-chat state ──
  bool _chatEnded = false;
  String _endReason = "Chat has been ended by User";
  bool get chatEnded => _chatEnded;
  String get endReason => _endReason;

  void handleChatEnded(String reason) {
    _chatEnded = true;
    _endReason = reason;
    _timer?.cancel();
    _callSessionSub?.cancel();
    ActiveChatController.instance.stop();
    notifyListeners();
  }

  Future<void> sendTextMessage(String text) async {
    if (text.trim().isEmpty || _groupId == null || _senderId == null || _receiverId == null || _senderName == null) return;
    await _chatService.sendMessage(
      groupId: _groupId!, senderId: _senderId!, receiverId: _receiverId!,
      senderName: _senderName!, message: text, type: "text",
    );
  }

  bool isSendingMedia = false;

  Future<bool> sendImageFile(File file) async {
    if (_groupId == null || _senderId == null || _receiverId == null || _senderName == null) return false;
    isSendingMedia = true;
    notifyListeners();
    try {
      final url = await _chatService.uploadFile(file, isAudio: false, token: _authToken ?? '');
      if (url == null) {
        debugPrint('[ChatProvider] image upload returned null — check auth token / server response');
        return false;
      }
      await _chatService.sendMessage(
        groupId: _groupId!, senderId: _senderId!, receiverId: _receiverId!,
        senderName: _senderName!, message: url, type: "image",
      );
      return true;
    } catch (e) {
      debugPrint('[ChatProvider] sendImageFile ERROR: $e');
      return false;
    } finally {
      isSendingMedia = false;
      notifyListeners();
    }
  }

  Future<bool> sendAudioFile(File file) async {
    if (_groupId == null || _senderId == null || _receiverId == null || _senderName == null) return false;
    isSendingMedia = true;
    notifyListeners();
    try {
      final url = await _chatService.uploadFile(file, isAudio: true, token: _authToken ?? '');
      if (url == null) {
        debugPrint('[ChatProvider] audio upload returned null — check auth token / server response');
        return false;
      }
      await _chatService.sendMessage(
        groupId: _groupId!, senderId: _senderId!, receiverId: _receiverId!,
        senderName: _senderName!, message: url, type: "audio",
      );
      return true;
    } catch (e) {
      debugPrint('[ChatProvider] sendAudioFile ERROR: $e');
      return false;
    } finally {
      isSendingMedia = false;
      notifyListeners();
    }
  }

  // Future<void> endChatApi(String channelId) async {
  //   await callStatusService.updateCallStatus(channelId: channelId, status: 'end_astro');
  //   _messageSub?.cancel();
  //   _callSessionSub?.cancel();
  //   _timer?.cancel();
  //   messages.clear();
  //   ActiveChatController.instance.stop();
  //   notifyListeners();
  // }
  Future<void> endChatApi(String channelId) async {
    await callStatusService.updateCallStatus(channelId: channelId, status: 'end_astro');
    ActiveChatController.instance.stop();
    handleChatEnded("You ended the chat."); // ← now shows the same summary sheet locally too
  }

  String formatTime(int timestamp) {
    if (timestamp == 0) return "";
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return DateFormat('hh:mm a').format(date);
  }

  // ── typing ──
  bool isOtherTyping = false;
  StreamSubscription? _typingSub;
  Timer? _typingDebounce;
  Timer? _otherTypingTimeout;

  void listenTyping(String otherUserId) {
    if (_groupId == null) return;
    _typingSub?.cancel();
    _typingSub = _chatService.typingStream(groupId: _groupId!, userId: otherUserId).listen(
      (value) {
        isOtherTyping = value;
        notifyListeners();

        _otherTypingTimeout?.cancel();
        if (value) {
          _otherTypingTimeout = Timer(const Duration(seconds: 4), () {
            isOtherTyping = false;
            notifyListeners();
          });
        }
      },
      onError: (e) => debugPrint('[ChatProvider] typing stream ERROR: $e'),
    );
  }

  void setTyping(bool isTyping) {
    if (_groupId == null || _senderId == null) return;
    _typingDebounce?.cancel();
    if (!isTyping) {
      // Write immediately when clearing — this is what makes "send" able
      // to force it false right away instead of waiting on the debounce.
      _chatService.setTyping(groupId: _groupId!, userId: _senderId!, isTyping: false);
      return;
    }
    _typingDebounce = Timer(const Duration(milliseconds: 400), () {
      _chatService.setTyping(groupId: _groupId!, userId: _senderId!, isTyping: true);
    });
  }

  void markMessagesSeen() {
    if (_groupId == null || _senderId == null || _receiverId == null) return;
    for (final msg in messages) {
      if (msg.from != _senderId && !msg.seen) {
        _chatService.updateSeenStatus(path: "Group/$_groupId/$_senderId/$_receiverId/${msg.messageId}");
      }
    }
  }

  // ── Notes (astrologer-side, private) ──
  List<ChatNote> notes = [];
  StreamSubscription? _notesSub;

  void _listenNotes() {
    if (_groupId == null || _senderId == null) return;
    _notesSub?.cancel();
    _notesSub = _chatService.notesStream(groupId: _groupId!, astroId: _senderId!).listen(
      (list) {
        notes = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('[ChatProvider] notes stream ERROR: $e'),
    );
  }

  Future<void> addNote(String text) async {
    if (_groupId == null || _senderId == null || _receiverId == null || text.trim().isEmpty) return;
    await _chatService.addNote(groupId: _groupId!, astroId: _senderId!, userId: _receiverId!, text: text.trim());
  }

  Future<void> deleteNote(String noteId) async {
    if (_groupId == null || _senderId == null) return;
    await _chatService.deleteNote(groupId: _groupId!, astroId: _senderId!, noteId: noteId);
  }

  // ── Firebase-synced billing timer ──
  int secondsLeft = 0;
  bool _isElapsedMode = false;
  Timer? _timer;
  StreamSubscription? _callSessionSub;

 // was: {'end_astro', 'end_user', 'wallet_empty', 'rejected'}
static const _endStatuses = {
  'end_astro', 'end_user', 'reject_astro', 'reject_user',
  'wallet_empty', 'rejected', 'missed', 'timeout', 'cancelled',
};
  void _listenCallSession() {
    if (_groupId == null) return;
    _callSessionSub?.cancel();
    print('[ChatProvider] listening on CallSession/$_groupId');
    _callSessionSub = _chatService.callSessionStream(_groupId!).listen(
      (snap) {
        print(
          '[ChatProvider] CallSession snapshot — status:${snap.status} maxMinutes:${snap.maxMinutes} '
          'startedAt:${snap.startedAt} secondsRemaining:${snap.secondsRemaining} lastTick:${snap.lastTickAt}',
        );
        print('[ChatProvider] CallSession snapshot — status:${snap.status} maxMinutes:${snap.maxMinutes} startedAt:${snap.startedAt} secondsRemaining:${snap.secondsRemaining} lastTick:${snap.lastTickAt}');

        if (_endStatuses.contains(snap.status)) {
          final reason = switch (snap.status) {
            'end_user' => 'Chat has been ended by User',
            'wallet_empty' => "User's wallet balance is exhausted",
            'rejected' => 'Chat request was declined',
            _ => 'Chat has ended',
          };
          Timer(const Duration(seconds: 2), () => handleChatEnded(reason));
          return;
        }

        if (snap.secondsRemaining != null && snap.lastTickAt != null) {
          final elapsed = ((DateTime.now().millisecondsSinceEpoch - snap.lastTickAt!) / 1000).floor();
          final accurate = (snap.secondsRemaining! - elapsed).clamp(0, 1 << 30);
          _applyCorrection(accurate, countUp: false);
        } else if (snap.maxMinutes != null) {
          var serverSeconds = (snap.maxMinutes! * 60).floor();
          if (snap.lastTickAt != null) {
            final elapsed = ((DateTime.now().millisecondsSinceEpoch - snap.lastTickAt!) / 1000).floor();
            serverSeconds = (serverSeconds - elapsed).clamp(0, 1 << 30);
          }
          _applyCorrection(serverSeconds, countUp: false);
        } else if (snap.startedAt != null) {
          final elapsed = ((DateTime.now().millisecondsSinceEpoch - snap.startedAt!) / 1000).floor();
          _applyCorrection(elapsed, countUp: true);
        }
      },
      onError: (e) => debugPrint('[ChatProvider] CallSession stream ERROR: $e'),
    );
  }

  void _applyCorrection(int seconds, {required bool countUp}) {
    final modeChanged = countUp != _isElapsedMode;
    final driftThreshold = countUp ? 3 : 30;
    if (!modeChanged && _timer != null && (secondsLeft - seconds).abs() <= driftThreshold) {
      return;
    }
    _isElapsedMode = countUp;
    secondsLeft = seconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      secondsLeft = _isElapsedMode ? secondsLeft + 1 : (secondsLeft > 0 ? secondsLeft - 1 : 0);
      ActiveChatController.instance.updateTime(formattedTimeLeft);
      notifyListeners();
    });
    ActiveChatController.instance.updateTime(formattedTimeLeft);
    notifyListeners();
  }

  bool get isElapsedMode => _isElapsedMode;

  String get formattedTimeLeft {
    final h = (secondsLeft ~/ 3600).toString().padLeft(2, '0');
    final m = ((secondsLeft % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (secondsLeft % 60).toString().padLeft(2, '0');
    return "$h:$m:$s";
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _otherTypingTimeout?.cancel();
    _typingSub?.cancel();
    _messageSub?.cancel();
    _notesSub?.cancel();
    _callSessionSub?.cancel();
    _timer?.cancel();
    super.dispose();
  }
void disposeChat() {
  _typingSub?.cancel();
  _otherTypingTimeout?.cancel();
  _messageSub?.cancel();
  _notesSub?.cancel();
  _callSessionSub?.cancel();
  _timer?.cancel();
  _chatEnded = false; // NEW
}
}