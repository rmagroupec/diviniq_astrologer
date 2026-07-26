import 'package:astrologer_app/features/service/provider/ChatProvider.dart';
import 'package:astrologer_app/features/service/provider/audio_call_provider.dart';
import 'package:astrologer_app/features/service/service/navigationManager.dart';
import 'package:astrologer_app/service/ChatCallStatusService.dart';
import 'package:astrologer_app/service/localNotificationService.dart';
import 'package:astrologer_app/service/notificationService.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';
import 'package:astrologer_app/features/service/provider/VideoCallProvider.dart';
import 'package:astrologer_app/features/live/provider/PujaLiveProvider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'app.dart';
import 'core/providers/theme_provider.dart';
import 'core/providers/locale_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
  }
  

  final data = message.data;
  print('📩 BG MESSAGE: $data');

  final type = data['type']; // chat | audio | video
  final notificationType = data['notification_type']; // initiate

  if (notificationType == 'initiate') {
    await LocalNotificationService.showRinging(
      title: data['title'] ?? 'Incoming Call',
      body: '${data['user_name'] ?? 'Someone'} is calling you',
      payload: data.map((k, v) => MapEntry(k, v.toString())),
      channelId: data['channel_id'] ?? '',
    );
  }
}



final callStatusService = CallStatusService();

void onNotificationAction(NotificationResponse response) async {
  final payload = _parsePayload(response.payload);
  print('🔔 ACTION PAYLOAD: $payload');

  final channelId = payload['channel_id'];
  final type = payload['type']; // chat | audio | video

  if (channelId == null || channelId.isEmpty) {
    print('❌ channel_id missing');
    return;
  }
  if (response.actionId == null || response.actionId!.isEmpty) {
    if (type == 'chat') {
      await LocalNotificationService.cancelCall(channelId);// stop channel sound + native loop

      NavigationManager().showIncomingChatRequest(
        requestId: channelId,
        userName: payload['user_name'] ?? '',
        userAvatar: payload['user_image'] ?? '',
        messagePreview: payload['message_preview'] ?? '',
        channelId: channelId,
        userId: payload['user_id'] ?? '',
        astroId: payload['astro_id'] ?? '',
      );
    } else if (type == 'audio') {
      NavigationManager().showIncomingAudioCall(
        token: payload['fb_channel_id'] ?? '',
        channelId: channelId,
        userName: payload['user_name'] ?? '',
        userAvatar: payload['user_image'] ?? '',
      );
    } else if (type == 'video') {
      NavigationManager().showIncomingVideoCall(
        token: payload['fb_channel_id'] ?? '',
        channelId: channelId,
        userName: payload['user_name'] ?? '',
        userAvatar: payload['user_image'] ?? '',
      );
    }
    return;
  }

  final prefs = await SharedPreferences.getInstance();
  final astroId = prefs.getString('astro_id') ?? '';

  switch (response.actionId) {
    case LocalNotificationService.acceptAction:
    //  await callStatusService.updateCallStatus(channelId: channelId, status: 'accept_astro');

      print('✅ ACCEPT CLICKED');

      await callStatusService.updateCallStatus(
        channelId: channelId,
        status: 'accept_astro',
      );

      /// 🚦 ROUTE BY TYPE
      if (type == 'chat') {
        await LocalNotificationService.cancelCall(channelId);
        NavigationManager().openChatScreen(
          channelId: channelId,
          astroId: astroId,
          userId: payload['user_id']!,
          userName: payload['user_name']!,
          userAvatar: payload['user_image']!,
        );
      }

      if (type == 'audio') {
    await LocalNotificationService.showActiveCall(
      channelId: channelId,
      title: 'Audio call in progress',
      body: payload['user_name'] ?? '',
    );
    NavigationManager().openAudioCallScreen(
      channelId: channelId,
      token: payload['fb_channel_id']?? '',
    );
  }

  if (type == 'video') {
    await LocalNotificationService.showActiveCall(
      channelId: channelId,
      title: 'Video call in progress',
      body: payload['user_name'] ?? '',
    );
    NavigationManager().openVideoCallScreen(
      channelId: channelId,
      token: payload['fb_channel_id'] ?? '',
    );
  }
  break;

    case LocalNotificationService.rejectAction:
      await callStatusService.updateCallStatus(channelId: channelId, status: 'reject_astro');
      await LocalNotificationService.cancelCall(channelId); // decline -> dismiss now
      break;
  }
}

// final callStatusService = CallStatusService();
// void onNotificationAction(NotificationResponse response) async {
//   final payload = _parsePayload(response.payload);
//   print(payload);
//   final channelId = payload['channel_id'];
//   final prefs = await SharedPreferences.getInstance(); 
//   if (channelId == null || channelId.isEmpty) {
//     print('❌ channel_id missing');
//     return;
//   }

//   switch (response.actionId) {
//     case LocalNotificationService.acceptAction:
//       print('✅ ACCEPT CLICKED');

//       // 🔁 UPDATE BACKEND
//       await callStatusService.updateCallStatus(
//         channelId: channelId,
//         status: 'accept_astro',
//       );

//       // 🧭 OPEN CALL SCREEN
//       NavigationManager().openChatScreen(
//         channelId: channelId,
//         astroId: prefs.getString('astro_id') ?? ''  ,
//         userId: payload['user_id']!,
//         userName: payload['user_name']!,
//         userAvatar: payload['user_image']!,
//       );
//       break;

//     case LocalNotificationService.rejectAction:
//       print('❌ REJECT CLICKED');
//       await callStatusService.updateCallStatus(
//         channelId: channelId,
//         status: 'reject_astro',
//       );
//       // 🔁 UPDATE BACKEND

//       break;
//   }
// }

Map<String, String> _parsePayload(String? payload) {
  if (payload == null) return {};
  return Map.fromEntries(
    payload.split('&').map((e) {
      final parts = e.split('=');
      return MapEntry(parts[0], parts.length > 1 ? parts[1] : '');
    }),
  );
}
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyD3DGHA0c3d0Gf-8VZir-TXAI3sU675z1Y",
        appId: "1:23211911286:android:f33382d5c8ade828f51757",
        messagingSenderId: "23211911286",
        projectId: "diviniq-5c0d0",
        storageBucket: "diviniq-5c0d0.firebasestorage.app",
        databaseURL: "https://diviniq-5c0d0-default-rtdb.firebaseio.com",
      ),
    );
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
    // Native side already initialized [DEFAULT] — safe to ignore.
  }
  final localNotifPlugin = FlutterLocalNotificationsPlugin();
  final launchDetails = await localNotifPlugin.getNotificationAppLaunchDetails();

  await LocalNotificationService.initialize(onNotificationAction);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await NotificationService().initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => AudioCallProvider()),
        ChangeNotifierProvider(create: (_) => VideoCallProvider()), 
        ChangeNotifierProvider(create: (_) => PujaLiveProvider()),// still needed — see previous message
      ],
      child: const MyApp(),
    ),
  );
  if (launchDetails?.didNotificationLaunchApp == true &&
      launchDetails!.notificationResponse != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onNotificationAction(launchDetails.notificationResponse!);
    });
  }
}
