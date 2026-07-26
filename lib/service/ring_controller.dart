// lib/service/ring_controller.dart
//
// WHY THIS FILE EXISTS
// --------------------
// Before this, THREE independent things could be ringing at once:
//
//   1. Native CallForegroundService's looped MediaPlayer  (started from the
//      FCM background handler via showRinging)
//   2. FlutterRingtonePlayer, started in IncomingAudioCallScreen.initState()
//   3. FlutterRingtonePlayer, started in IncomingChatRequestScreen.initState()
//      (and the video equivalent)
//
// Nobody owned the stop. IncomingAudioCallScreen called
// FlutterRingtonePlayer().stop() in _stopAndPop AND again in dispose(),
// neither awaited, while the NATIVE ring was never touched at all on the
// in-app accept path. That is exactly "sometimes in foreground the ring is
// not stopped after pickup": the user answered from the in-app screen, which
// only knew about FlutterRingtonePlayer, while the native loop that FCM had
// started in the background kept going.
//
// This class is the ONLY thing in the app allowed to start or stop a ring.
// Rules:
//   - start() is a no-op if we're already ringing for the same channel.
//   - start() will NOT start FlutterRingtonePlayer if the native foreground
//     service already owns the audio — two players fight for audio focus and
//     Android kills one non-deterministically.
//   - stop() is idempotent, awaited, and always stops BOTH owners.
//   - stop() is safe to call from any isolate; native failures are swallowed.

import 'package:flutter/foundation.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

import 'callForegroundService.dart';

enum RingOwner { none, native, flutter }

class RingController {
  RingController._();
  static final RingController instance = RingController._();

  RingOwner _owner = RingOwner.none;
  String? _channelId;

  bool get isRinging => _owner != RingOwner.none;
  String? get ringingChannelId => _channelId;

  /// Called by whichever surface begins ringing.
  ///
  /// [nativeAlreadyRinging] should be true when CallForegroundService.start()
  /// returned true for this same call — in that case we deliberately do NOT
  /// start FlutterRingtonePlayer.
  Future<void> start(
    String channelId, {
    required bool nativeAlreadyRinging,
  }) async {
    if (_owner != RingOwner.none && _channelId == channelId) {
      // Already ringing for this exact call — FCM redelivery, a second
      // route push, whatever. Do not stack a second player.
      return;
    }

    // Ringing for a DIFFERENT call: tear the old one down first.
    if (_owner != RingOwner.none) {
      await stop();
    }

    _channelId = channelId;

    if (nativeAlreadyRinging) {
      _owner = RingOwner.native;
      return;
    }

    try {
      await FlutterRingtonePlayer().playRingtone(
        looping: true,
        volume: 0.8,
        asAlarm: false,
      );
      _owner = RingOwner.flutter;
    } catch (e) {
      debugPrint('[RingController] playRingtone failed: $e');
      _owner = RingOwner.none;
      _channelId = null;
    }
  }

  /// Idempotent. ALWAYS stops both possible owners regardless of what we
  /// think the current owner is — state can drift across isolates (the FCM
  /// background isolate does not share memory with the UI isolate), so we
  /// never trust `_owner` as a reason to skip work.
  Future<void> stop() async {
    _owner = RingOwner.none;
    _channelId = null;

    try {
      await FlutterRingtonePlayer().stop();
    } catch (e) {
      debugPrint('[RingController] FlutterRingtonePlayer.stop failed: $e');
    }

    // Native side. This may be unreachable from a background isolate — that
    // is fine and expected; the native Reject/Accept broadcast receiver
    // stops the service without Flutter's help. See CallActionReceiver.kt.
    try {
      await CallForegroundService.stop();
    } catch (e) {
      debugPrint('[RingController] native stop failed: $e');
    }
  }

  /// Stop the ring but keep the ongoing "call in progress" notification —
  /// used on accept, where the foreground service must survive but must go
  /// silent. Delegates to the native ACTION_UPDATE path, which calls
  /// stopRingingAndVibration() internally.
  Future<void> silenceForActiveCall({
    required int notifId,
    required String title,
    required String body,
  }) async {
    _owner = RingOwner.none;
    _channelId = null;

    try {
      await FlutterRingtonePlayer().stop();
    } catch (e) {
      debugPrint('[RingController] FlutterRingtonePlayer.stop failed: $e');
    }

    try {
      await CallForegroundService.update(
        notifId: notifId,
        title: title,
        body: body,
      );
    } catch (e) {
      debugPrint('[RingController] native update failed: $e');
    }
  }
}