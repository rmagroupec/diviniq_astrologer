// lib/service/notificationService.dart
//
// DIFF SUMMARY vs your current file:
//  - _handleNotificationTap() previously did `if (data['type'] != 'chat') return;`
//    which silently dropped every audio/video call tap coming from:
//      * FirebaseMessaging.onMessageOpenedApp  (app was in BACKGROUND)
//      * FirebaseMessaging.instance.getInitialMessage() (app was KILLED)
//    That is the root cause of "Accept doesn't open the call screen when
//    the app was backgrounded/killed". Fixed below to route by `type`
//    exactly like your existing local-notification action handler in
//    main.dart already does for the foreground-action-button path.
//  - Added a call to LocalNotificationService.showActiveCall(...) on
//    accept-via-tap, so the ongoing-call notification persists (per your
//    requirement) instead of just vanishing once the app opens.
//  - No change to chat handling, gifts, or anything else — untouched.
import 'package:provider/provider.dart';
import 'package:astrologer_app/features/service/service/navigationservice.dart';
import 'package:astrologer_app/features/service/provider/VideoCallProvider.dart';
import 'package:astrologer_app/features/service/provider/audio_call_provider.dart';
import 'package:astrologer_app/features/service/service/navigationManager.dart';
import 'package:astrologer_app/service/ChatCallStatusService.dart';
import 'package:astrologer_app/service/localNotificationService.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:astrologer_app/features/service/GiftReceivedOverlay.dart';
import 'package:astrologer_app/features/service/GiftOverlayController.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final Set<String> _processedNotifications = {};
  final CallStatusService callStatusService = CallStatusService();

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  Future<void> initialize() async {
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('✅ User granted notification permissions');

      await _generateFCMToken();
      _fcm.onTokenRefresh.listen(_handleTokenRefresh);

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      // App was fully KILLED and opened by tapping the notification.
      final initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) {
        print("📲 Cold start from notification tap");
        _handleNotificationTap(initialMessage);
      }
    } else {
      print('⚠️ User declined notification permissions');
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final data = message.data;
    print('🔥 FCM FOREGROUND: $data');

  if (data['notification_type'] == 'end_user' ||
    data['notification_type'] == 'reject_user' ||
    data['notification_type'] == 'disconnect_user') {
  final type = data['type'];
  print(type);
  final reason = switch (data['notification_type']) {
    'reject_user' => 'Call was declined by the user.',
    'disconnect_user' => (data['body'] as String?) ?? 'The user ended the call.',
    _ => 'The user ended the call.',
  };

  final ctx = NavigationService.navigatorKey.currentContext;

  if (ctx != null && type == 'video') {
    final videoProvider = Provider.of<VideoCallProvider>(ctx, listen: false);
    if (!videoProvider.isEnded) {
      await videoProvider.endLocalCall(notifyBackend: false, reason: reason);
    }
    return;
  }

  if (ctx != null && type == 'audio') {
    final audioProvider = Provider.of<AudioCallProvider>(ctx, listen: false);
    audioProvider.forceEnd(reason);
    return;
  }

  NavigationManager().handleChatEndFromNotification(data["body"]);
  return;
}
    if (data['notification_type'] == 'gift_recieved') {
      GiftOverlayController.instance.showGift(
        senderName: '',
        message: data['body']?.toString() ?? '',
      );
      return;
    }

    // Foreground incoming audio/video call: show the existing incoming-call
    // screen immediately (per requirement — no need to wait for a system
    // notification while the app is already open). Local notification is
    // NOT shown here on purpose; the in-app ringing screen IS the UI.

    if (data['notification_type'] == 'initiate' && data['type'] == 'chat') {
    final prefs = await SharedPreferences.getInstance();
    final astroId = prefs.getString('astro_id') ?? '';

    NavigationManager().showIncomingChatRequest(
      requestId: data['channel_id'] ?? '',
      userName: data['user_name'] ?? 'Someone',
      userAvatar: data['user_image'] ?? data['user_pic'] ?? '',
      messagePreview: data['body'] ?? '',
      channelId: data['channel_id'] ?? '',
      userId: data['user_id'] ?? '',
      astroId: astroId,
    );
    return;
  }
    if (data['notification_type'] == 'initiate' &&
        (data['type'] == 'audio' || data['type'] == 'video')) {
      final channelId = data['channel_id'] ?? '';
      final userName = data['user_name'] ?? 'Someone';
      final userAvatar = data['user_image'] ?? '';
      final token = data['fb_channel_id'] ?? '';

      if (data['type'] == 'audio') {
        NavigationManager().showIncomingAudioCall(
          token: token,
          channelId: channelId,
          userName: userName,
          userAvatar: userAvatar,
        );
      } else {
        NavigationManager().showIncomingVideoCall(
          token: token,
          channelId: channelId,
          userName: userName,
          userAvatar: userAvatar,
        );
      }
    }
  }

  /// Handles a tap on the SYSTEM notification (title/body area, not the
  /// Accept/Reject action buttons — those go through main.dart's
  /// onNotificationAction). Fires for:
  ///   - app in background, user taps notification -> onMessageOpenedApp
  ///   - app killed, user taps notification -> getInitialMessage on cold start
  void _handleNotificationTap(RemoteMessage message) async {
    final data = message.data;
    final channelId = data['channel_id'];
    if (channelId == null || channelId.isEmpty) return;

    final type = data['type']; // chat | audio | video

    if (type == 'chat') {
      await callStatusService.updateCallStatus(
        channelId: channelId,
        status: 'accept_astro',
      );
      await LocalNotificationService.cancelCall(channelId);
      NavigationManager().openChatScreen(
        channelId: channelId,
        astroId: data['astro_id'] ?? '',
        userId: data['user_id'] ?? '',
        userName: data['user_name'] ?? '',
        userAvatar: data['user_image'] ?? '',
      );
      return;
    }

    if (type == 'audio' || type == 'video') {
      // Tapping the notification body == accepting the call.
      await callStatusService.updateCallStatus(
        channelId: channelId,
        status: 'accept_astro',
      );

      final userName = data['user_name'] ?? 'Someone';
      final userAvatar = data['user_image'] ?? '';

      // Keep the notification alive, now in "active call" state, per the
      // persistent-notification requirement — do not cancel it here.
      await LocalNotificationService.showActiveCall(
        channelId: channelId,
        title: type == 'audio' ? 'Audio call in progress' : 'Video call in progress',
        body: userName,
      );

      // Status is already 'accept_astro' -> jump straight to the existing
      // call screen instead of re-showing the ringing UI.
      if (type == 'audio') {
        NavigationManager().openAudioCallScreen(
          channelId: channelId,
          token: data['fb_channel_id'] ?? '',
        );
      } else {
        NavigationManager().openVideoCallScreen(
          channelId: channelId,
          token: data['fb_channel_id'] ?? '',
        );
      }
    }
  }

  Future<String?> _generateFCMToken() async {
    try {
      final token = await _fcm.getToken();
      _fcmToken = token;
      final prefs = await SharedPreferences.getInstance();
      if (token != null) {
        await prefs.setString('fcm_token', token);
        await prefs.setString(
            'fcm_token_timestamp', DateTime.now().toIso8601String());
      }
      return token;
    } catch (e) {
      print('❌ Error generating FCM token: $e');
      return null;
    }
  }

  void _handleTokenRefresh(String token) async {
    _fcmToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fcm_token', token);
    // TODO: keep your existing "send token to backend" call here if you
    // had one — omitted only because it wasn't shown in the source I read.
  }

  Future<String?> getStoredToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('fcm_token');
  }

  Future<void> deleteToken() async {
    await _fcm.deleteToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('fcm_token');
    await prefs.remove('fcm_token_timestamp');
    _fcmToken = null;
  }

  Future<String?> refreshToken() async {
    await _fcm.deleteToken();
    return await _generateFCMToken();
  }

  Future<void> subscribeToTopic(String topic) async {
    await _fcm.subscribeToTopic(topic);
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    await _fcm.unsubscribeFromTopic(topic);
  }

  void dispose() {
    _processedNotifications.clear();
  }
}