import 'dart:async';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:astrologer_app/features/service/service/ChatService.dart'; // reused: callSessionStream/CallSessionSnapshot are generic, not chat-specific
import 'package:flutter/material.dart';
import 'package:astrologer_app/features/service/ActiveCallController.dart'; // adjust path to wherever you save it
import 'package:astrologer_app/service/localNotificationService.dart';
import 'package:astrologer_app/service/ChatCallStatusService.dart';
class AudioCallProvider extends ChangeNotifier {
  // ================= AGORA =================
  RtcEngine? _engine;

  bool _joined = false;
  bool _disposed = false;

  // ================= CALL STATES =================
  bool _muted = false;
  bool _speakerOn = true;
  bool _onHold = false;

  // ================= SESSION =================
  String? _channelId;
  String? _token;
  final ChatService _chatService = ChatService();
  StreamSubscription? _callSessionSub;
  final CallStatusService _callStatusService = CallStatusService();

  // ================= FIREBASE-SYNCED TIMER =================
  // Same dual-mode pattern as ChatProvider: countUp (elapsed, before real
  // billing data exists) then countDown (real remaining time) once
  // CallSession has seconds_remaining/max_minutes. UI displays elapsed
  // duration either way — derived below.
  int secondsLeft = 0;
  bool _isElapsedMode = true;
  double _maxMinutesKnown = 0; // set once a remaining-mode correction lands
  Timer? _sessionTimer;
// was: {'end_astro', 'end_user', 'wallet_empty', 'rejected'}
static const _endStatuses = {
  'end_astro', 'end_user', 'reject_astro', 'reject_user',
  'wallet_empty', 'rejected', 'missed', 'timeout', 'cancelled',
};

  bool _sessionEnded = false;
  String _endReason = "Call has ended.";
  bool get sessionEnded => _sessionEnded;
  String get endReason => _endReason;

  // ================= GETTERS =================
  bool get joined => _joined;
  RtcEngine? get engine => _engine;

  bool get muted => _muted;
  bool get speakerOn => _speakerOn;
  bool get onHold => _onHold;

  String? get channelId => _channelId;
  String? get token => _token;

  /// Call duration display — always shown as elapsed time ascending,
  /// regardless of which internal mode is currently driving secondsLeft.
  String get duration {
    final elapsedSeconds = _isElapsedMode
        ? secondsLeft
        : ((_maxMinutesKnown * 60).floor() - secondsLeft).clamp(0, 1 << 30);
    final m = (elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ================= INIT =================
  Future<void> init({
    required String channelId,
    required String token,
  }) async {
    if (_engine != null) return; // already in a call — resuming, not starting fresh

    _channelId = channelId;
    _token = token;
    _sessionEnded = false;

    _engine = createAgoraRtcEngine();

    await _engine!.initialize(
      const RtcEngineContext(
        appId: '8782e154141a4c0bbc8acaa3004d21f2',
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ),
    );

    _engine!.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (_, __) async {
          _joined = true;

          await _engine?.enableAudio();
          await _engine?.setAudioProfile(
            profile: AudioProfileType.audioProfileDefault,
            scenario: AudioScenarioType.audioScenarioChatroom,
          );

          await _engine?.muteAllRemoteAudioStreams(false);
          await _engine?.muteAllRemoteAudioStreams(false);

          _safeNotify();
        },

        onUserJoined: (_, uid, __) async {
          debugPrint('👤 Remote user joined: $uid');

          // Start ticking immediately for instant UI feedback — Firebase
          // corrections (below, via _listenCallSession) take over once
          // real billing data lands, same as the chat timer.
          _applyCorrection(0, countUp: true);

          ActiveCallController.instance.start(
            channelId: _channelId ?? '',
            token: _token ?? '',
          );

          Future.delayed(const Duration(milliseconds: 300), () async {
            try {
              await _engine?.setEnableSpeakerphone(true);
              _speakerOn = true;
              _safeNotify();
            } catch (e) {
              debugPrint('⚠️ Speaker routing failed: $e');
            }
          });
        },

        onUserOffline: (_, __, ___) {
          _sessionTimer?.cancel();
          _sessionTimer = null;
          secondsLeft = 0;
          _safeNotify();
        },

        onLeaveChannel: (_, __) {
          _joined = false;
          _safeNotify();
        },

        onError: (err, msg) {
          debugPrint('❌ AUDIO AGORA ERROR: $err | $msg');
        },
      ),
    );

    await _engine!.enableAudio();

    await _engine!.joinChannel(
      token: token,
      channelId: channelId,
      uid: 0,
      options: const ChannelMediaOptions(
        publishMicrophoneTrack: true,
        autoSubscribeAudio: true,
        autoSubscribeVideo: false,
      ),
    );

    _listenCallSession(channelId);
    _startStatusPolling();
  }

  // ================= FIREBASE SYNC =================
  void _listenCallSession(String channelId) {
    _callSessionSub?.cancel();
    _callSessionSub = _chatService.callSessionStream(channelId).listen(
      (snap) {
        debugPrint(
          '[AudioCallProvider] CallSession snapshot — status:${snap.status} maxMinutes:${snap.maxMinutes} '
          'startedAt:${snap.startedAt} secondsRemaining:${snap.secondsRemaining} lastTick:${snap.lastTickAt}',
        );

        if (_endStatuses.contains(snap.status)) {
          _endReason = switch (snap.status) {
            'end_user' => 'The user ended the call.',
            'wallet_empty' => "User's wallet balance is exhausted.",
            'rejected' => 'Call was declined.',
            _ => 'Call has ended.',
          };
          if (_channelId != null) {
    LocalNotificationService.cancelCall(_channelId!); // <-- add this
  }
          _sessionEnded = true;
          _safeNotify();
          return;
        }

        if (snap.secondsRemaining != null && snap.lastTickAt != null) {
          final elapsed = ((DateTime.now().millisecondsSinceEpoch - snap.lastTickAt!) / 1000).floor();
          final accurate = (snap.secondsRemaining! - elapsed).clamp(0, 1 << 30);
          if (snap.maxMinutes != null) _maxMinutesKnown = snap.maxMinutes!;
          _applyCorrection(accurate, countUp: false);
          final elapsedSecondsSinceStart = _maxMinutesKnown > 0
            ? ((_maxMinutesKnown * 60).floor() - accurate)
            : elapsed;
        final whenMillis = DateTime.now().millisecondsSinceEpoch - (elapsedSecondsSinceStart * 1000);

       LocalNotificationService.startTimer(
          channelId: channelId,
          title: 'Audio call in progress',
          body: '', // chronometer renders the ticking time itself
          whenMillis: whenMillis,
        );
        } else if (snap.maxMinutes != null) {
          var serverSeconds = (snap.maxMinutes! * 60).floor();
          if (snap.lastTickAt != null) {
            final elapsed = ((DateTime.now().millisecondsSinceEpoch - snap.lastTickAt!) / 1000).floor();
            serverSeconds = (serverSeconds - elapsed).clamp(0, 1 << 30);
          }
          _maxMinutesKnown = snap.maxMinutes!;
          _applyCorrection(serverSeconds, countUp: false);
        }
        // No fallback-to-started_at branch needed here — onUserJoined
        // already seeds elapsed-mode ticking immediately on connect.
      },
      onError: (e) => debugPrint('[AudioCallProvider] CallSession stream ERROR: $e'),
    );
  }

  void _applyCorrection(int seconds, {required bool countUp}) {
    final modeChanged = countUp != _isElapsedMode;
    final driftThreshold = countUp ? 3 : 30;
    if (!modeChanged && _sessionTimer != null && (secondsLeft - seconds).abs() <= driftThreshold) {
      return;
    }
    _isElapsedMode = countUp;
    secondsLeft = seconds;
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      secondsLeft = _isElapsedMode ? secondsLeft + 1 : (secondsLeft > 0 ? secondsLeft - 1 : 0);
      ActiveCallController.instance.updateTime(duration);
      _safeNotify();
    });
    ActiveCallController.instance.updateTime(duration);
    _safeNotify();
  }

  // ================= CONTROLS =================
  Future<void> toggleMute() async {
    _muted = !_muted;
    await _engine?.muteLocalAudioStream(_muted);
    _safeNotify();
  }

  Future<void> toggleSpeaker() async {
    _speakerOn = !_speakerOn;
    try {
      await _engine?.setEnableSpeakerphone(_speakerOn);
    } catch (e) {
      debugPrint('⚠️ toggleSpeaker failed: $e');
    }
    _safeNotify();
  }

Timer? _statusPollTimer;

void _startStatusPolling() {
  _statusPollTimer?.cancel();
  _statusPollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
    if (_channelId == null || _sessionEnded) return;
    try {
      final snap = await _chatService.getCallSessionOnce(_channelId!);
      if (_endStatuses.contains(snap.status)) {
        print(snap);
        final reason = switch (snap.status) {
          'end_user' => 'Call has been ended by User',
          'reject_user' => 'Call was declined by the user.',
          'wallet_empty' => "User's wallet balance is exhausted.",
          'rejected' => 'Call was declined.',
          _ => 'Call has ended.',
        };
        forceEnd(reason); // AudioCallProvider already has this
      }
    } catch (e) {
      debugPrint('[AudioCallProvider] status poll error: $e');
    }
  });
}
  Future<void> toggleHold() async {
    _onHold = !_onHold;
    await _engine?.muteLocalAudioStream(_onHold);
    _safeNotify();
  }

  // ================= END CALL =================
 Future<void> end() async {
  _sessionTimer?.cancel();
  _sessionTimer = null;

  // NEW — notify backend/Firebase this side ended the call, before
  // _channelId gets cleared below. This is what was missing.
  if (_channelId != null) {
    try {
      await _callStatusService.updateCallStatus(
        channelId: _channelId!,
        status: 'end_astro',
      );
    } catch (e) {
      print('[AudioCallProvider] Failed to update end_astro status: $e');
    }
  }

  _callSessionSub?.cancel();
  _callSessionSub = null;

  // NEW — clear this device's own notification here too, same reasoning
  // as VideoCallProvider.
  if (_channelId != null) {
    LocalNotificationService.cancelCall(_channelId!);
  }

  try {
    await _engine?.leaveChannel();
    await _engine?.release();
  } catch (_) {}

  _engine = null;
  _joined = false;
  _muted = false;
  _statusPollTimer?.cancel();
_statusPollTimer = null;
  _speakerOn = true;
  _onHold = false;
  secondsLeft = 0;
  _isElapsedMode = true;
  _maxMinutesKnown = 0;
  _channelId = null;
  _token = null;

  ActiveCallController.instance.stop();
  _safeNotify();
}

  void setViewingCallFlag(bool v) {
    ActiveCallController.instance.setViewingCall(v);
  }

  // ================= SAFE NOTIFY =================
  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  // ================= DISPOSE =================
  @override
  void dispose() {
    _disposed = true;
    _sessionTimer?.cancel();
    _callSessionSub?.cancel();
    _engine?.release();
    _statusPollTimer?.cancel();
_statusPollTimer = null;
    _engine = null;
    super.dispose();
  }
  /// Lets an external trigger (e.g. an FCM push, not just the Firebase
/// RTDB listener) end the call the same way _listenCallSession's
/// terminal-status branch does. Safe to call even if the RTDB listener
/// also fires for the same event — sessionEnded is idempotent.
void forceEnd(String reason) {
  if (_sessionEnded) return;
  _endReason = reason;
  _sessionEnded = true;
  _statusPollTimer?.cancel();
_statusPollTimer = null;
  _safeNotify();
}
}