// features/live/provider/PujaLiveProvider.dart
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';

class PujaLiveProvider extends ChangeNotifier {
  RtcEngine? _engine;
  bool _isJoined = false;
  bool get isJoined => _isJoined;
  int _viewerCount = 0;
  int get viewerCount => _viewerCount;

  static const _appId = "YOUR_AGORA_APP_ID";

  Future<void> startBroadcast({
    required String channelId,
    required String token,
  }) async {
    _engine = createAgoraRtcEngine();
    await _engine!.initialize(const RtcEngineContext(
      appId: _appId,
      channelProfile: ChannelProfileType.channelProfileLiveBroadcasting, // live, not 1:1 communication
    ));

    _engine!.registerEventHandler(RtcEngineEventHandler(
      onJoinChannelSuccess: (connection, uid) {
        _isJoined = true;
        notifyListeners();
      },
      onUserJoined: (connection, uid, elapsed) {
        _viewerCount++;
        notifyListeners();
      },
      onUserOffline: (connection, uid, reason) {
        if (_viewerCount > 0) _viewerCount--;
        notifyListeners();
      },
    ));

    await _engine!.enableAudio();
    await _engine!.enableVideo();
    await _engine!.startPreview();

    await _engine!.joinChannel(
      token: token,
      channelId: channelId,
      uid: 0,
      options: const ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        clientRoleType: ClientRoleType.clientRoleBroadcaster, // astrologer = broadcaster
        publishMicrophoneTrack: true,
        publishCameraTrack: true,
      ),
    );
  }

  RtcEngine? get engine => _engine;

  Future<void> endBroadcast() async {
    await _engine?.leaveChannel();
    await _engine?.release();
    _isJoined = false;
    notifyListeners();
  }
}