import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'callForegroundService.dart';

/// DROP-IN REPLACEMENT for lib/service/localNotificationService.dart
///
/// KEY FIX vs the previous version: showRinging() now ALWAYS posts through
/// flutter_local_notifications directly (with Accept/Reject actions +
/// fullScreenIntent), because that is a REAL registered Flutter plugin and
/// therefore reachable from every Dart isolate Flutter creates — including
/// firebaseMessagingBackgroundHandler's background isolate AND
/// onDidReceiveBackgroundNotificationResponse's dedicated action isolate
/// (both proven working in this app already, e.g. SharedPreferences calls
/// inside firebaseMessagingBackgroundHandler already succeed today).
///
/// CallForegroundService (native, via callForegroundService.dart's
/// MethodChannel) is called ADDITIONALLY, best-effort, for the enhanced
/// non-removable/looped-ringtone experience — but that channel is NOT a
/// registered plugin, so it is ONLY reachable while MainActivity's engine
/// is alive (i.e. app already foreground). It silently no-ops otherwise
/// (see callForegroundService.dart's try/catch) — that's fine, because
/// flutter_local_notifications above already guarantees the notification,
/// ringing sound, full-screen UI, and Accept/Reject buttons show up
/// correctly in EVERY app state on its own.
class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String acceptAction = 'ACCEPT_CALL';
  static const String rejectAction = 'REJECT_CALL';

  // static const String _callChannelId = 'incoming_call_v2';

  /// Deterministic id so ringing/active/timer/cancel all target the same
  /// notification instead of stacking new ones. channelId is already
  /// unique per call in your Firebase schema.
  static int idForCall(String channelId) => channelId.hashCode & 0x7fffffff;

  static Future<void> initialize(
    Function(NotificationResponse) onAction,
  ) async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: onAction,
      onDidReceiveBackgroundNotificationResponse: onAction, // required for BG/killed taps
    );

    const channel = AndroidNotificationChannel(
      _callChannelId,
      'Incoming Calls',
      description: 'Audio/Video call ringing',
      importance: Importance.max,
      playSound: true,
      audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
      enableVibration: true,
      vibrationPattern: null, // null = OS default repeating pattern
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  static const String _callChannelId = 'incoming_call_v3'; // bumped — forces Android to recreate the channel with the new sound

final channel = AndroidNotificationChannel( 
  _callChannelId,
  'Incoming Calls',
  description: 'Audio/Video call ringing',
  importance: Importance.max,
  playSound: true,
  sound: RawResourceAndroidNotificationSound('call_ringtone'), // <-- real ringtone, not default ding
  audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
  enableVibration: true,
  vibrationPattern: null,
);

  /// Generic (non-call) notification — unchanged.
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
      fullScreenIntent: true,
      ticker: 'ticker',
    );
    const notificationDetails = NotificationDetails(android: androidDetails);
    await _plugin.show(id, title, body, notificationDetails);
  }

  /// STEP 1 of a call's lifecycle: ringing, unanswered.
  ///
  /// Guaranteed path (works in foreground/background/killed): posts a
  /// full-screen, ongoing, Accept/Reject notification via
  /// flutter_local_notifications.
  ///
  /// Best-effort enhancement: ALSO tries to start the native foreground
  /// service for the looped ringtone/non-removable binding — this only
  /// actually takes effect when the app is already foreground (see class
  /// doc above for why), and safely no-ops otherwise.
// lib/service/localNotificationService.dart
static Future<void> showRinging({
  required String title,
  required String body,
  required Map<String, String> payload,
  required String channelId,
}) async {
  // Try the native path FIRST so we know whether it actually took effect.
  final nativeHandledAudio = await CallForegroundService.start(
    notifId: idForCall(channelId),
    title: title,
    body: body,
  );

  final androidDetails = AndroidNotificationDetails(
    _callChannelId,
    'Incoming Calls',
    channelDescription: 'Incoming audio/video call',
    importance: Importance.max,
    priority: Priority.high,
    fullScreenIntent: true,
    category: AndroidNotificationCategory.call,
    ongoing: true,
    autoCancel: false,
    onlyAlertOnce: true, // <-- was false: stops FCM redelivery from re-firing the sound
    // If native already owns the looped ringtone+vibration, this post must be silent,
    // or the two streams fight for audio focus and one gets killed.
    playSound: !nativeHandledAudio,
    enableVibration: !nativeHandledAudio,
    visibility: NotificationVisibility.public,
    actions: const [
      AndroidNotificationAction(acceptAction, 'Accept', showsUserInterface: true),
      AndroidNotificationAction(rejectAction, 'Reject', showsUserInterface: false, cancelNotification: true),
    ],
  );

  await _plugin.show(
    idForCall(channelId),
    title,
    body,
    NotificationDetails(android: androidDetails),
    payload: payload.entries.map((e) => '${e.key}=${e.value}').join('&'),
  );
}

  /// Back-compat alias so existing call sites (main.dart) keep working.
  static Future<void> showIncomingCall({
    required String title,
    required String body,
    required Map<String, String> payload,
  }) async {
    final channelId = payload['channel_id'] ?? '';
    await showRinging(
      title: title,
      body: body,
      payload: payload,
      channelId: channelId,
    );
  }

  /// STEP 2: after Accept, the call is live. Swap the SAME notification id
  /// to a silent "in progress" state — no gap, no flicker, no duplicate.
  /// This runs on the Accept path, which always fully opens the app
  /// (MainActivity boots, engine alive), so the native bridge IS reachable
  /// here — this call reliably takes effect, unlike showRinging's version.
  static Future<void> showActiveCall({
    required String channelId,
    required String title,
    String body = 'Ongoing call',
  }) async {
    final androidDetails = AndroidNotificationDetails(
      _callChannelId,
      'Incoming Calls',
      channelDescription: 'Active call',
      importance: Importance.high,
      priority: Priority.high,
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

  /// STEP 2b: live, OS-ticked chronometer once real elapsed time is known.
  /// See FOREGROUND_SERVICE_SETUP.md section 4 for how whenMillis is derived.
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

  /// STEP 3: the ONLY exit point. Call this exclusively from the Firebase
  /// call-status listener when status becomes a terminal state
  /// (ended/declined/cancelled/missed/timeout/busy).
  static Future<void> cancelCall(String channelId) async {
    await _plugin.cancel(idForCall(channelId));
    await CallForegroundService.stop();
  }
}