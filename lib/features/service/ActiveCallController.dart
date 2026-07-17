import 'package:flutter/material.dart';

class ActiveCallController extends ChangeNotifier {
  ActiveCallController._();
  static final ActiveCallController instance = ActiveCallController._();

  bool active = false;
  bool viewingCall = false; // true while AudioCallScreen itself is on-screen
  String channelId = '';
  String token = '';
  String timeLabel = '00:00';

  // Same reasoning as ActiveChatController: defer to a microtask so this
  // never fires while the widget tree is locked (e.g. during another
  // screen's dispose/unmount).
  void _notify() {
    Future.microtask(() {
      if (hasListeners) notifyListeners();
    });
  }

  void start({required String channelId, required String token}) {
    active = true;
    this.channelId = channelId;
    this.token = token;
    _notify();
  }

  void updateTime(String label) {
    timeLabel = label;
    _notify();
  }

  void setViewingCall(bool v) {
    viewingCall = v;
    _notify();
  }

  void stop() {
    active = false;
    viewingCall = false;
    _notify();
  }
}