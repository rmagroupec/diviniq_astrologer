// lib/core/services/navigation_manager.dart
import 'package:astrologer_app/features/service/AudioCallScreen.dart';
import 'package:astrologer_app/features/service/ChatScreen.dart';
import 'package:astrologer_app/features/service/IncomingAudioCallScreen.dart';
import 'package:astrologer_app/features/service/IncomingChatScreen.dart';
import 'package:astrologer_app/features/service/IncomingVideoCallScreen.dart';
import 'package:astrologer_app/features/service/VideoCallScreen.dart';
import 'package:astrologer_app/features/service/provider/ChatProvider.dart';
import 'package:astrologer_app/features/service/provider/VideoCallProvider.dart';
import 'package:astrologer_app/features/service/provider/audio_call_provider.dart';
import 'package:astrologer_app/service/ChatCallStatusService.dart';
import 'package:flutter/material.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:astrologer_app/service/localNotificationService.dart';
import 'package:provider/provider.dart';

class NavigationManager {
  static final NavigationManager _instance = NavigationManager._internal();
  factory NavigationManager() => _instance;
  NavigationManager._internal();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  
  bool _isShowingIncomingChat = false;
  String? _currentChatRequestId;
  bool _isShowingIncomingVideo = false;
String? _currentVideoChannelId;
bool _isShowingIncomingAudio = false;
String? _currentAudioChannelId;

  final callStatusService = CallStatusService();
 Future<void> showIncomingChatRequest({
  required String requestId,
  required String userName,
  required String userAvatar,
  required String messagePreview,
  required String channelId,
  required String userId,
  required String astroId,
}) async {

    // Prevent duplicate dialogs
    if (_isShowingIncomingChat || _currentChatRequestId == requestId) {
      print('⚠️ Already showing chat request: $requestId');
      return;
    }

    _isShowingIncomingChat = true;
    _currentChatRequestId = requestId;
await LocalNotificationService.cancelCall(channelId);
    try {
      final result = await navigatorKey.currentState?.push<String>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => IncomingChatRequestScreen(
            userName: userName,
            userAvatar: userAvatar,
            messagePreview: messagePreview,
          ),
        ),
      );

      // Handle accept
     if (result == 'accept') {
 await callStatusService.updateCallStatus(
    channelId: channelId,
    status: 'accept_astro',
  );

      openChatScreen(
        channelId: channelId,
        astroId: astroId,
        userId: userId,
        userName: userName,
        userAvatar: userAvatar,
      );
    }
    else {
      // ◀── ADD THIS ENTIRE BRANCH. It did not exist.
      //
      // Covers 'decline' AND a null result (back gesture, system dismissal).
      // Anything that is not an explicit accept is a decline — never a
      // silent drop. Previously this fell off the end of the method and the
      // backend heard nothing, so its 120s watchdog logged a missed call.
      try { await FlutterRingtonePlayer().stop(); } catch (_) {}
      await LocalNotificationService.cancelCall(channelId);
      await callStatusService.updateCallStatus(
        channelId: channelId,
        status: 'reject_astro',
      );
    }
    } finally {
      _isShowingIncomingChat = false;
      _currentChatRequestId = null;
    }
  }

  Future<void> showIncomingVideoCall({
    required String token,
  required String channelId,
  required String userName,
  required String userAvatar,
}) async {
  if (_isShowingIncomingVideo || _currentVideoChannelId == channelId) {
    print('⚠️ Already showing incoming video call: $channelId');
    return;
  }

  _isShowingIncomingVideo = true;
  _currentVideoChannelId = channelId;

  try {
    final result = await navigatorKey.currentState?.push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => IncomingVideoCallScreen(
          channelId: channelId,
          userName: userName,
          profile: userAvatar,
          token: token,
        ),
      ),
    );

    if (result == 'accept') {
      await callStatusService.updateCallStatus(
        channelId: channelId,
        status: 'accept_astro',
      );

      openVideoCallScreen(channelId: channelId,token: token,);
    }
    else {
      // ◀── ADD THIS ENTIRE BRANCH. It did not exist.
      //
      // Covers 'decline' AND a null result (back gesture, system dismissal).
      // Anything that is not an explicit accept is a decline — never a
      // silent drop. Previously this fell off the end of the method and the
      // backend heard nothing, so its 120s watchdog logged a missed call.
      try { await FlutterRingtonePlayer().stop(); } catch (_) {}
      await LocalNotificationService.cancelCall(channelId);
      await callStatusService.updateCallStatus(
        channelId: channelId,
        status: 'reject_astro',
      );
    }
  } finally {
    _isShowingIncomingVideo = false;
    _currentVideoChannelId = null;
  }
}
Future<void> showIncomingAudioCall({
  required String token,
  required String channelId,
  required String userName,
  required String userAvatar,
}) async {
  if (_isShowingIncomingAudio || _currentAudioChannelId == channelId) {
    print('⚠️ Already showing incoming audio call: $channelId');
    return;
  }

  _isShowingIncomingAudio = true;
  _currentAudioChannelId = channelId;

  try {
    final result = await navigatorKey.currentState?.push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => IncomingAudioCallScreen(
          channelId: channelId,
          userName: userName,
          profile: userAvatar,
          token: token,
        ),
      ),
    );

    if (result == 'audio_accept') {
      await callStatusService.updateCallStatus(
        channelId: channelId,
        status: 'accept_astro',
      );

      openAudioCallScreen(channelId: channelId, token: token);
    }
    else {
      // ◀── ADD THIS ENTIRE BRANCH. It did not exist.
      //
      // Covers 'decline' AND a null result (back gesture, system dismissal).
      // Anything that is not an explicit accept is a decline — never a
      // silent drop. Previously this fell off the end of the method and the
      // backend heard nothing, so its 120s watchdog logged a missed call.
      try { await FlutterRingtonePlayer().stop(); } catch (_) {}
      await LocalNotificationService.cancelCall(channelId);
      await callStatusService.updateCallStatus(
        channelId: channelId,
        status: 'reject_astro',
      );
    }   
  } finally {
    _isShowingIncomingAudio = false;
    _currentAudioChannelId = null;
  }
}
void openVideoCallScreen({required String channelId, required String token}) {
  navigatorKey.currentState?.push(
    MaterialPageRoute(
      builder: (_) => VideoCallScreen(channelId: channelId, token: token),
    ),
  );
}

void openAudioCallScreen({
  required String channelId,
  required String token,
}) {
  navigatorKey.currentState?.push(
    MaterialPageRoute(
      builder: (_) => AudioCallScreen(channelId: channelId, token: token),
    ),
  );
}




  void openChatScreen({
    required String channelId,
    required String astroId,
    required String userId,
    required String userName,
    required String userAvatar,
  }) {
    final navigator = navigatorKey.currentState;

    if (navigator == null) {
      debugPrint('❌ Navigator not ready');
      return;
    }

    navigator.push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          channelId: channelId,
          astroId: astroId,
          userId: userId,
          userName: userName,
          userAvatar: userAvatar,
        ),
      ),
    );
  }
void handleChatEndFromNotification(String reason) {
  final context = navigatorKey.currentContext;

  if (context == null) {
    print("⚠️ Context not available");
    return;
  }

  final chatProvider =
      Provider.of<ChatProvider>(context, listen: false);
  print(reason);
  chatProvider.handleChatEnded(reason);
}

  void reset() {
    _isShowingIncomingChat = false;
    _currentChatRequestId = null;
  }
  
}