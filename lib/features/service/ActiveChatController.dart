import 'package:flutter/material.dart';

/// App-wide singleton so the active-chat state survives navigating away
/// from ChatScreen — mirrors the web app's ChatContext sitting above the
/// router. No Provider wiring needed; just read ActiveChatController.instance
/// anywhere, including outside the widget tree that owns ChatProvider.
class ActiveChatController extends ChangeNotifier {
  ActiveChatController._();
  static final ActiveChatController instance = ActiveChatController._();

  bool active = false;
  bool viewingChat = false;
  String channelId = '';
  String astroId = '';
  String userId = '';
  String userName = '';
  String userAvatar = '';
  String timeLabel = '00:00:00';

  /// Defers notifyListeners() to a microtask so it never fires while the
  /// widget tree is locked (e.g. during another widget's dispose/unmount,
  /// which is exactly when ChatScreen calls setViewingChat(false)). By the
  /// time this microtask runs, the current build/teardown pass has already
  /// finished and the tree is unlocked again.
  void _notify() {
    Future.microtask(() {
      if (hasListeners) notifyListeners();
    });
  }

  void start({
    required String channelId,
    required String astroId,
    required String userId,
    required String userName,
    required String userAvatar,
  }) {
    active = true;
    this.channelId = channelId;
    this.astroId = astroId;
    this.userId = userId;
    this.userName = userName;
    this.userAvatar = userAvatar;
    _notify();
  }

  void updateTime(String label) {
    timeLabel = label;
    _notify();
  }

  void setViewingChat(bool v) {
    viewingChat = v;
    _notify();
  }

  void stop() {
    active = false;
    viewingChat = false;
    _notify();
  }
}