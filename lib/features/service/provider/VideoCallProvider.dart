import 'dart:async';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:astrologer_app/features/service/service/ChatService.dart'; // reused: callSessionStream/CallSessionSnapshot — same as audio_call_provider.dart
import 'package:astrologer_app/service/ChatCallStatusService.dart'; // CallStatusService — reused for update_call_status, correct diviniq domain
import 'package:astrologer_app/service/localNotificationService.dart';

typedef OnCallEnded = void Function(String reason, String finalDuration);

/// Rebuilt to match what VideoCallScreen.dart ACTUALLY calls:
///   initAgora(channelId, token, name, image, onEnded)
///   rewireCallback(onEnded: ...)     — for the `resumed: true` path
///   minimize() / expand()
///   remoteVideoOn, isVideoOn, muted, speakerOn, duration, remoteUid, engine
///
/// Backend/Firebase wiring uses your EXISTING, correct diviniq services —
/// ChatService.callSessionStream (not a raw FirebaseDatabase ref pointed at
/// a different project) and CallStatusService.updateCallStatus (not a raw
/// http.post to a different domain) — matching AudioCallProvider's pattern.
class VideoCallProvider extends ChangeNotifier {
  static const _appId = '8782e154141a4c0bbc8acaa3004d21f2';

  RtcEngine? _engine;
  int? _remoteUid;
  bool _isJoined = false;
  bool _isDisposed = false;

  bool _remoteVideoOn = true;
  bool get remoteVideoOn => _remoteVideoOn;

  bool _muted = false;
  bool _speakerOn = true;
  bool _isVideoOn = true;
  bool _isMinimized = false;
  bool _isEnded = false;

  String callerName = '';
  String callerImage = '';
  String _channelId = '';

  Timer? _deductTimer;

  // ================= FIREBASE-SYNCED TIMER (same dual-mode pattern as AudioCallProvider) =================
  int secondsLeft = 0;
  bool _isElapsedMode = true;
  double _maxMinutesKnown = 0;
  Timer? _sessionTimer;

 // was: {'end_astro', 'end_user', 'wallet_empty', 'rejected'}
static const _endStatuses = {
  'end_astro', 'end_user', 'reject_astro', 'reject_user',
  'wallet_empty', 'rejected', 'missed', 'timeout', 'cancelled',
};
  final ChatService _chatService = ChatService();
  final CallStatusService _callStatusService = CallStatusService();
  StreamSubscription? _callSessionSub;

  OnCallEnded? _onCallEnded;

  // ================= GETTERS =================
  RtcEngine? get engine => _engine;
  int? get remoteUid => _remoteUid;
  bool get isJoined => _isJoined;
  bool get muted => _muted;
  bool get speakerOn => _speakerOn;
  bool get isVideoOn => _isVideoOn;
  bool get isMinimized => _isMinimized;
  bool get isEnded => _isEnded;
  bool get isActive => !_isEnded;
  String get channelId => _channelId;

  /// Same output format as before ("mm:ss") — driven by the
  /// Firebase-corrected elapsed value, same as AudioCallProvider.
  String get duration {
    final elapsedSeconds = _isElapsedMode
        ? secondsLeft
        : ((_maxMinutesKnown * 60).floor() - secondsLeft).clamp(0, 1 << 30);
    final m = (elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ================= RE-WIRE CALLBACK (for the `resumed: true` path) =================
  void rewireCallback({required OnCallEnded onEnded}) {
    _onCallEnded = onEnded;
    debugPrint('📹 VideoCallProvider: callback re-wired for resumed screen');
  }

  // ================= INIT AGORA =================
  Future<void> initAgora({
  required String channelId,
  required String token,
  required String name,
  required String image,
  required OnCallEnded onEnded,
}) async {
  // Already engaged in this exact call — don't rejoin, just rewire the
  // callback (covers the case where the screen instance changed but this
  // provider is the same live instance) and re-notify so the UI updates.
  if (_engine != null && _isJoined && _channelId == channelId) {
    _onCallEnded = onEnded;
    _safeNotify();
    return;
  }

  _channelId = channelId;
  callerName = name;
  callerImage = image;
  _onCallEnded = onEnded;
  _isEnded = false;
    await [Permission.camera, Permission.microphone].request();

    _engine = createAgoraRtcEngine();

    try {
      await _engine!.initialize(const RtcEngineContext(
        appId: _appId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ));
    } on AgoraRtcException catch (e) {
      debugPrint('❌ [VIDEO] initialize failed: ${e.code} ${e.message}');
      return;
    }

    _engine!.registerEventHandler(RtcEngineEventHandler(
      onError: (err, msg) => debugPrint('❌ [VIDEO] error: $err $msg'),

      onJoinChannelSuccess: (connection, uid) async {
        debugPrint('✅ [VIDEO] joined uid=$uid');
        _isJoined = true;
        _safeNotify();
        // update_call_status — accept_astro, via the correct existing
        // service (not a raw http.post to a hardcoded/wrong domain).
        await _updateCallStatus('accept_astro');
      },

      onRemoteVideoStateChanged: (connection, uid, state, reason, elapsed) {
        final isDecoding = state == RemoteVideoState.remoteVideoStateDecoding ||
            state == RemoteVideoState.remoteVideoStateStarting;
        _remoteVideoOn = isDecoding;

        // FIX: this is the actual source of the "connected but UI stuck on
        // Connecting…" bug. _remoteUid is only ever set by onUserJoined —
        // if that event was missed (e.g. fired while the screen was
        // minimized/app backgrounded) or got cleared by a transient
        // onUserOffline and never restored, the UI has no way to recover
        // even though Agora is actively decoding real video frames from
        // this uid. Since decoding video is direct proof the remote user
        // is present, self-heal _remoteUid here rather than relying
        // solely on onUserJoined having fired correctly.
        if (isDecoding && _remoteUid == null) {
          debugPrint('🔄 [VIDEO] recovering remoteUid=$uid from video state (onUserJoined was missed)');
          _remoteUid = uid;
        }

        _safeNotifyDeferred();
      },

      onUserJoined: (connection, uid, elapsed) {
        debugPrint('👤 [VIDEO] remote joined uid=$uid');
        _remoteUid = uid;
        _remoteVideoOn = true;
        // Start ticking immediately for instant UI feedback — Firebase
        // corrections (via _listenCallSession, started from
        // startDeduction below) take over once real billing data lands.
        _applyCorrection(0, countUp: true);
        _engine?.setEnableSpeakerphone(true);
        _safeNotifyDeferred();
      },

      onUserOffline: (connection, uid, reason) {
        debugPrint('👤 [VIDEO] remote offline uid=$uid');
        _remoteUid = null;
        _sessionTimer?.cancel();
        _sessionTimer = null;
        _safeNotifyDeferred();
        // NOTE: authoritative "call ended" signal still comes from the
        // Firebase status listener below (_endStatuses), not from this
        // Agora-level event — this only stops the local tick early for
        // instant UI feedback on a network-level disconnect.
      },

      onLeaveChannel: (connection, stats) {
        _isJoined = false;
        _safeNotifyDeferred();
      },

      onConnectionStateChanged: (connection, state, reason) {
        debugPrint('🔗 [VIDEO] connection state=$state reason=$reason');
      },

      onTokenPrivilegeWillExpire: (connection, token) {
        debugPrint('⚠️ [VIDEO] token will expire');
      },
    ));

    try {
      await _engine!.enableAudio();
      await _engine!.enableVideo();
      await _engine!.setVideoEncoderConfiguration(
        const VideoEncoderConfiguration(
          dimensions: VideoDimensions(width: 640, height: 480),
          frameRate: 24,
          bitrate: 800,
          orientationMode: OrientationMode.orientationModeAdaptive,
        ),
      );
      await _engine!.startPreview();
      _safeNotify();

      await _engine!.joinChannel(
        token: token,
        channelId: channelId,
        uid: 0, // matches AudioCallProvider's uid convention
        options: const ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileCommunication,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          publishMicrophoneTrack: true,
          publishCameraTrack: true,
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
        ),
      );
    } on AgoraRtcException catch (e) {
      if (e.code == -17) {
        debugPrint('⚠️ [VIDEO] joinChannel -17: already in channel — ignoring');
      } else {
        debugPrint('❌ [VIDEO] setup failed: ${e.code} ${e.message}');
      }
    }
  }

  // ================= DEDUCTION + FIREBASE SYNC =================
  void startDeduction({
    required String channelId,
    required Future<void> Function(String) deductApi,
  }) {
    _deductTimer?.cancel();
    _deductTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => deductApi(channelId),
    );
    _listenCallSession(channelId);
_startStatusPolling(channelId);
  }
Timer? _statusPollTimer;

void _startStatusPolling(String channelId) {
  _statusPollTimer?.cancel();
  _statusPollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
    if (_isEnded) return;
    try {
      final snap = await _chatService.getCallSessionOnce(channelId);
      if (_endStatuses.contains(snap.status) && !_isEnded) {
        final reason = switch (snap.status) {
          'end_user' => 'The user ended the call.',
          'reject_user' => 'Call was declined by the user.',
          'wallet_empty' => "User's wallet balance is exhausted.",
          'rejected' => 'Call was declined.',
          _ => 'Call has ended.',
        };
        // status came from the backend/other party — don't write it back
        await endLocalCall(notifyBackend: false, reason: reason);
      }
    } catch (e) {
      debugPrint('[VideoCallProvider] status poll error: $e');
    }
  });
}
  void _listenCallSession(String channelId) {
    _callSessionSub?.cancel();
    _callSessionSub = _chatService.callSessionStream(channelId).listen(
      (snap) {
        debugPrint(
          '[VideoCallProvider] CallSession snapshot — status:${snap.status} maxMinutes:${snap.maxMinutes} '
          'startedAt:${snap.startedAt} secondsRemaining:${snap.secondsRemaining} lastTick:${snap.lastTickAt}',
        );

        if (_endStatuses.contains(snap.status) && !_isEnded) {
          final reason = switch (snap.status) {
            'end_user' => 'The user ended the call.',
            'reject_user' => 'Call was declined by the user.',
            'wallet_empty' => "User's wallet balance is exhausted.",
            'rejected' => 'Call was declined.',
            _ => 'Call has ended.',
          };
          // status already came FROM the backend — don't write it back
          // (notifyBackend: false). endLocalCall itself fires _onCallEnded
          // below, with the duration captured before it resets.
          endLocalCall(notifyBackend: false, reason: reason);
          return;
        }

        if (snap.secondsRemaining != null && snap.lastTickAt != null) {
          final elapsed = ((DateTime.now().millisecondsSinceEpoch - snap.lastTickAt!) / 1000).floor();
          final accurate = (snap.secondsRemaining! - elapsed).clamp(0, 1 << 30);
          if (snap.maxMinutes != null) _maxMinutesKnown = snap.maxMinutes!;
          _applyCorrection(accurate, countUp: false);

          // Live, OS-ticked notification timer — best-effort, see
          // FOREGROUND_SERVICE_SETUP.md section 4.
          final elapsedSecondsSinceStart = _maxMinutesKnown > 0
              ? ((_maxMinutesKnown * 60).floor() - accurate)
              : elapsed;
          final whenMillis = DateTime.now().millisecondsSinceEpoch - (elapsedSecondsSinceStart * 1000);
          LocalNotificationService.startTimer(
            channelId: channelId,
            title: 'Video call in progress',
            body: '',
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
      },
      onError: (e) => debugPrint('[VideoCallProvider] CallSession stream ERROR: $e'),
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
      _safeNotifyDeferred();
    });
    _safeNotifyDeferred();
  }

  // ================= CONTROLS =================
  Future<void> toggleMute() async {
    _muted = !_muted;
    await _engine?.muteLocalAudioStream(_muted);
    _safeNotify();
  }

  Future<void> toggleSpeaker() async {
    _speakerOn = !_speakerOn;
    await _engine?.setEnableSpeakerphone(_speakerOn);
    _safeNotify();
  }

  Future<void> toggleVideo() async {
    _isVideoOn = !_isVideoOn;
    await _engine?.muteLocalVideoStream(!_isVideoOn);
    _safeNotify();
  }

  Future<void> switchCamera() async {
    await _engine?.switchCamera();
  }

  Future<void> muteLocalVideoForBackground(bool mute) async {
    await _engine?.muteLocalVideoStream(mute);
  }

  // ================= MINIMIZE / EXPAND =================
  void minimize() {
    _isMinimized = true;
    _engine?.muteLocalVideoStream(true);
    _safeNotifyDeferred();
  }

  void expand() {
    _isMinimized = false;
    if (_isVideoOn) _engine?.muteLocalVideoStream(false);
    if (_remoteUid != null) _remoteVideoOn = true;
    _safeNotifyDeferred();
  }

  // ================= END CALL =================
  /// `notifyBackend: true` (default) — for the LOCAL user tapping End:
  /// writes `end_astro` via CallStatusService BEFORE tearing down, so the
  /// other party's device (still listening to callSessionStream) picks it
  /// up and disconnects too. This was the actual missing piece before.
  ///
  /// `notifyBackend: false` — used internally when THIS device is reacting
  /// to a status change that already came FROM the backend/other party
  /// (see _listenCallSession above) — don't write the same status back.
  Future<void> endLocalCall({bool notifyBackend = true, String reason = 'Call has ended.'}) async {
    if (_isEnded) return;
    _isEnded = true;
    _isMinimized = false;

    // Capture BEFORE any state resets below — this is what the "Call
    // Ended" modal displays, so it must reflect the real elapsed time,
    // not 00:00.
    final finalDuration = duration;

    _deductTimer?.cancel();
    _sessionTimer?.cancel();

    if (notifyBackend && _channelId.isNotEmpty) {
      await _updateCallStatus('end_astro');
    }

    _callSessionSub?.cancel();
    _callSessionSub = null;

    if (_channelId.isNotEmpty) {
      LocalNotificationService.cancelCall(_channelId);
    }

    try { await _engine?.leaveChannel(); } catch (e) { debugPrint('leaveChannel: $e'); }
    try { await _engine?.stopPreview(); } catch (e) { debugPrint('stopPreview: $e'); }
    try { await _engine?.release(); } catch (e) { debugPrint('release: $e'); }

    _engine = null;
    _remoteUid = null;
    _statusPollTimer?.cancel();
_statusPollTimer = null;
    _isJoined = false;
    _muted = false;
    _speakerOn = true;
    _isVideoOn = true;
    secondsLeft = 0;
    _isElapsedMode = true;
    _maxMinutesKnown = 0;

    _safeNotify();

    // Single call site for both self-initiated and remote-initiated ends —
    // the screen only needs to handle one callback.
    _onCallEnded?.call(reason, finalDuration);
  }

  /// update_call_status — implemented via your existing CallStatusService
  /// (same one used by main.dart/notificationService.dart for Accept/Reject),
  /// NOT a raw http.post to a hardcoded domain. This is what "accept_astro"
  /// (on join) and "end_astro" (on local end) actually go through.
  Future<void> _updateCallStatus(String status) async {
    if (_channelId.isEmpty) return;
    try {
      await _callStatusService.updateCallStatus(
        channelId: _channelId,
        status: status,
      );
    } catch (e) {
      debugPrint('❌ [VideoCallProvider] _updateCallStatus($status): $e');
    }
  }

  // ================= SAFE NOTIFY =================
  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  /// Defers to next microtask/frame if called mid-build (e.g. from a
  /// Firebase stream callback landing during another widget's build pass)
  /// — prevents silently missed updates in overlay widgets.
  void _safeNotifyDeferred() {
    if (_isDisposed) return;
    if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.idle) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed) notifyListeners();
      });
    } else {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _deductTimer?.cancel();
    _sessionTimer?.cancel();
    _callSessionSub?.cancel();
    _statusPollTimer?.cancel();
_statusPollTimer = null;
    try { _engine?.release(); } catch (_) {}
    _engine = null;
    super.dispose();
    
  }
 void forceEnd(String reason) {
  if (_isEnded) return;
  endLocalCall(notifyBackend: false, reason: reason);
}
}