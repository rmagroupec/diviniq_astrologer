// lib/service/callForegroundService.dart  — FULL REPLACEMENT
//
// CHANGES
// -------
// * start() now passes `channelId` and `type` to native. Without them the
//   native side could not build a Reject PendingIntent that knows WHICH call
//   to decline, which is why the guaranteed-stop path did not exist before.
// * stop() gained an optional notifId, and native handles the stop intent
//   via startForegroundService (not startService) — on Android 12+ calling
//   startService from the background throws
//   BackgroundServiceStartNotAllowedException, which was silently caught
//   here and left the ringtone looping forever.
//
// NOTE: every method here is best-effort. The MethodChannel is registered in
// MainActivity.configureFlutterEngine, so it is only reachable while
// MainActivity's engine is alive. From the FCM background isolate or the
// notification-action isolate it will throw MissingPluginException. That is
// expected and is why CallActionReceiver.kt handles Reject natively.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class CallForegroundService {
  static const _channel = MethodChannel('call_foreground_service');

  /// Returns true if the native service accepted the start — i.e. native now
  /// owns the looped ringtone and vibration, and the Flutter notification
  /// must be posted silently.
  static Future<bool> start({
    required int notifId,
    required String channelId,
    required String type,
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod('start', {
        'notifId': notifId,
        'channelId': channelId,
        'type': type,
        'title': title,
        'body': body,
      });
      return true;
    } catch (e) {
      debugPrint('[CallForegroundService] start unreachable: $e');
      return false;
    }
  }

  /// Any in-call content change (ringing -> in progress). Re-posts via
  /// startForeground() natively, which is what keeps the notification
  /// non-removable. Do NOT use _plugin.show() for this same id once the
  /// service is running — that bypasses startForeground() and detaches the
  /// foreground binding.
  static Future<void> update({
    required int notifId,
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod('update', {
        'notifId': notifId,
        'title': title,
        'body': body,
      });
    } catch (e) {
      debugPrint('[CallForegroundService] update unreachable: $e');
    }
  }

  /// Starts/resets the OS-driven chronometer. Call ONCE when the call goes
  /// active, and again only when a real correction lands with a materially
  /// different elapsed value — never on every 1-second tick.
  static Future<void> startTimer({
    required int notifId,
    required String title,
    required String body,
    required int whenMillis,
  }) async {
    try {
      await _channel.invokeMethod('startTimer', {
        'notifId': notifId,
        'title': title,
        'body': body,
        'whenMillis': whenMillis,
      });
    } catch (e) {
      debugPrint('[CallForegroundService] startTimer unreachable: $e');
    }
  }

  static Future<void> stop({int? notifId}) async {
    try {
      await _channel.invokeMethod('stop', {'notifId': notifId ?? 1});
    } catch (e) {
      debugPrint('[CallForegroundService] stop unreachable: $e');
    }
  }
}