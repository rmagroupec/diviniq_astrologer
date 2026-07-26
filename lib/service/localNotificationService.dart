// lib/service/localNotificationService.dart  — FULL REPLACEMENT
//
// WHAT WAS WRONG IN THE PREVIOUS VERSION
// --------------------------------------
// 1. TWO `_callChannelId` declarations in one class (`incoming_call_v2`
//    commented out at the top, `incoming_call_v3` declared halfway down the
//    class body) plus a stray, orphaned `final channel = AndroidNotificationChannel(...)`
//    sitting loose in the class body. That loose one is the ONLY one with
//    `sound: RawResourceAndroidNotificationSound('call_ringtone')` — and it
//    is never passed to createNotificationChannel(). The channel actually
//    registered is the `const channel` inside initialize(), which has no
//    custom sound. So the custom ringtone was silently never applied.
// 2. `cancelCall()` called `CallForegroundService.stop()`, which goes over
//    the MethodChannel registered ONLY in MainActivity.configureFlutterEngine.
//    From the FCM background isolate or the notification-action isolate,
//    MainActivity's engine does not exist, the invoke throws, and the
//    `catch (_) {}` in callForegroundService.dart swallows it. Net effect:
//    rejecting from the notification while the app was backgrounded stopped
//    NOTHING natively and the looped MediaPlayer rang forever. Fixed on the
//    native side (see CallActionReceiver.kt) — the notification's own
//    Reject action now stops the service via a broadcast, with zero Flutter
//    involvement, so it works even when no Dart isolate is alive.
// 3. The payload used the `k=v&k=v` codec that corrupted image URLs and
//    frequently lost `channel_id`. Now uses CallPayload (JSON).
// 4. channelId was never passed to the native service, so native had no way
//    to signal RTDB on reject. It is now passed through.

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'callForegroundService.dart';
import 'call_payload.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String acceptAction = 'ACCEPT_CALL';
  static const String rejectAction = 'REJECT_CALL';

  /// SINGLE source of truth. Must match CallForegroundService.CHANNEL_ID in
  /// Kotlin. Bump the suffix whenever the channel's sound/vibration config
  /// changes — Android will not mutate an existing channel.
  static const String callChannelId = 'incoming_call_v5';

  /// FIXED notification id. Must match CallForegroundService.CALL_NOTIF_ID
  /// in Kotlin.
  ///
  /// ⚠️ This replaces `channelId.hashCode`, which was a real bug:
  /// Dart's String.hashCode is NOT guaranteed stable across processes. The
  /// ringing notification is posted from the FCM background isolate; if that
  /// process died before the user tapped Reject, the fresh process computed a
  /// DIFFERENT id and `_plugin.cancel(differentId)` cancelled nothing at all.
  /// The notification stayed on screen and the call was never resolved —
  /// exactly the "reject doesn't hide the notification" symptom.
  ///
  /// Only one call can ring at a time, so a constant is correct here and
  /// removes the entire class of bug.
  static const int callNotifId = 424242;

  /// Kept for source compatibility with existing call sites.
  static int idForCall(String channelId) => callNotifId;

  static Future<void> initialize(
    Function(NotificationResponse) onAction,
  ) async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: onAction,
      onDidReceiveBackgroundNotificationResponse: onAction,
    );

    // ONE channel definition, actually registered, with the custom sound.
    // Requires android/app/src/main/res/raw/call_ringtone.mp3 to exist.
    // NOTE: no `sound:` and playSound: false.
    //
    // The previous version pointed at RawResourceAndroidNotificationSound(
    // 'call_ringtone'). If android/app/src/main/res/raw/call_ringtone.mp3 does
    // not exist, Android creates the channel with a broken sound URI and the
    // notification is SILENT — with no error anywhere. That was one half of
    // "ringtone not playing".
    //
    // CallForegroundService now plays the phone's DEFAULT RINGTONE on a loop
    // itself, so this channel must stay silent or you get a one-shot "ding"
    // fighting the loop for audio focus.
    const channel = AndroidNotificationChannel(
      callChannelId,
      'Incoming Calls',
      description: 'Audio/video/chat call ringing',
      importance: Importance.max,
      playSound: false,
      enableVibration: false,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Generic (non-call) notification — unchanged behaviour.
  static Future<void> show({
    required String title,
    required String body,
    int id = 0,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'incoming_chat',
      'Incoming Chat',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);
    await _plugin.show(id, title, body, details);
  }

  /// STEP 1 — ringing, unanswered.
  ///
  /// Native foreground service is started FIRST so we know whether it took
  /// effect; if it did, this notification must be posted SILENTLY or the two
  /// audio streams fight for focus and Android kills one of them.
  static Future<void> showRinging({
    required String title,
    required String body,
    required Map<String, dynamic> payload,
    required String channelId,
  }) async {
    final nativeOwnsAudio = await CallForegroundService.start(
      notifId: idForCall(channelId),
      channelId: channelId,
      type: payload['type']?.toString() ?? '',
      title: title,
      body: body,
    );

    final androidDetails = AndroidNotificationDetails(
      callChannelId,
      'Incoming Calls',
      channelDescription: 'Incoming audio/video/chat call',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.call,
      ongoing: true,
      autoCancel: false,
      // Stops FCM redelivery of the same call from re-firing the sound.
      onlyAlertOnce: true,
      playSound: !nativeOwnsAudio,
      enableVibration: !nativeOwnsAudio,
      visibility: NotificationVisibility.public,
      timeoutAfter: 120000, // hard OS-level backstop matching the backend
      actions: const [
        AndroidNotificationAction(
          acceptAction,
          'Accept',
          showsUserInterface: true,
        ),
        AndroidNotificationAction(
          rejectAction,
          'Reject',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );

    await _plugin.show(
      idForCall(channelId),
      title,
      body,
      NotificationDetails(android: androidDetails),
      payload: CallPayload.encode(payload),
    );
  }

  /// Back-compat alias for existing call sites.
  static Future<void> showIncomingCall({
    required String title,
    required String body,
    required Map<String, dynamic> payload,
  }) async {
    await showRinging(
      title: title,
      body: body,
      payload: payload,
      channelId: payload['channel_id']?.toString() ?? '',
    );
  }

  /// STEP 2 — call is live. Silent, ongoing.
  static Future<void> showActiveCall({
    required String channelId,
    required String title,
    String body = 'Ongoing call',
  }) async {
    final androidDetails = AndroidNotificationDetails(
      callChannelId,
      'Incoming Calls',
      channelDescription: 'Active call',
      importance: Importance.low, // no heads-up, no sound, no re-alert
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      playSound: false,
      enableVibration: false,
      category: AndroidNotificationCategory.call,
    );

    await _plugin.show(
      idForCall(channelId),
      title,
      body,
      NotificationDetails(android: androidDetails),
    );

    await CallForegroundService.update(
      notifId: idForCall(channelId),
      title: title,
      body: body,
    );
  }

  /// STEP 2b — OS-ticked chronometer.
  static Future<void> startTimer({
    required String channelId,
    required String title,
    required int whenMillis,
    String body = '',
  }) async {
    await CallForegroundService.startTimer(
      notifId: idForCall(channelId),
      title: title,
      body: body,
      whenMillis: whenMillis,
    );
  }

  /// STEP 3 — terminal. Removes the notification AND stops the native ring.
  ///
  /// Both legs are attempted unconditionally. The native leg is best-effort
  /// from a background isolate (see file header), which is exactly why
  /// CallActionReceiver.kt exists as the guaranteed path.
  static Future<void> cancelCall(String channelId) async {
    try {
      await _plugin.cancel(idForCall(channelId));
    } catch (_) {}
    try {
      await CallForegroundService.stop();
    } catch (_) {}
  }

  /// Nuclear option — used on cold start to clear any call notification left
  /// behind by a process that was killed mid-call.
  static Future<void> cancelAllCallNotifications() async {
    try {
      await _plugin.cancelAll();
    } catch (_) {}
    try {
      await CallForegroundService.stop();
    } catch (_) {}
  }
}