// lib/service/callForegroundService.dart
import 'package:flutter/services.dart';

class CallForegroundService {
  static const _channel = MethodChannel('call_foreground_service');

  // lib/service/callForegroundService.dart
static Future<bool> start({
  required int notifId,
  required String title,
  required String body,
}) async {
  try {
    await _channel.invokeMethod('start', {
      'notifId': notifId,
      'title': title,
      'body': body,
    });
    return true; // native service is now the source of truth for sound+vibration
  } catch (e) {
    return false; // bridge unreachable — Flutter's own sound must carry it
  }
}

  /// Use this for any in-call content change (e.g. switching from
  /// "ringing" to "call in progress" on Accept). Re-posts through
  /// startForeground() natively, which is what keeps the notification
  /// non-removable — do NOT use LocalNotificationService._plugin.show()
  /// for this same notification id once the service has started, since
  /// that call bypasses startForeground() and detaches the foreground
  /// binding, making the notification dismissible again.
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
      // Non-fatal — see note in start().
    }
  }

  /// Starts (or resets) the OS-driven chronometer text in the call
  /// notification. `whenMillis` is derived from your EXISTING
  /// Firebase-corrected elapsed time, not a fresh local clock — e.g.
  /// `DateTime.now().millisecondsSinceEpoch - elapsedSeconds * 1000`
  /// where `elapsedSeconds` comes from the same correction logic your
  /// AudioCallProvider/VideoCallProvider already use for the on-screen
  /// timer. Call this ONCE when the call becomes active, and again ONLY
  /// when a real correction lands with a materially different elapsed
  /// value (e.g. diff > 2s) — never on every 1-second tick, or you'll
  /// reintroduce the flickering this design avoids.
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
      // Non-fatal — see note in start().
    }
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod('stop');
    } catch (_) {}
  }
}