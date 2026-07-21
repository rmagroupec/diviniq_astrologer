// lib/features/service/IncomingCallRingController.dart
import 'package:flutter/material.dart';

/// Tracks whichever incoming-call ring screen (audio or video) is
/// currently showing, so a caller-cancel FCM event can stop the ringtone
/// and dismiss the screen even though no AudioCallProvider/VideoCallProvider
/// exists yet — those are only created on Accept.
class IncomingCallRingController {
  IncomingCallRingController._();
  static final instance = IncomingCallRingController._();

  String? _activeChannelId;
  VoidCallback? _onCancelled;

  void registerActive(String channelId, VoidCallback onCancelled) {
    _activeChannelId = channelId;
    _onCancelled = onCancelled;
  }

  void unregister(String channelId) {
    if (_activeChannelId == channelId) {
      _activeChannelId = null;
      _onCancelled = null;
    }
  }

  /// True if a ring screen for this channel was showing and got dismissed.
  /// False means nobody was ringing (e.g. call already answered), so the
  /// normal AudioCallProvider/VideoCallProvider end-call path should run.
  bool cancelIfRinging(String channelId) {
    if (_activeChannelId == channelId) {
      _onCancelled?.call();
      _activeChannelId = null;
      _onCancelled = null;
      return true;
    }
    return false;
  }
}