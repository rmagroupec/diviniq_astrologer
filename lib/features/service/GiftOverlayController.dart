import 'package:flutter/material.dart';

class GiftOverlayController extends ChangeNotifier {
  GiftOverlayController._();
  static final GiftOverlayController instance = GiftOverlayController._();

  bool visible = false;
  String senderName = '';
  String message = '';

  void _notify() {
    Future.microtask(() {
      if (hasListeners) notifyListeners();
    });
  }

  void showGift({required String senderName, required String message}) {
    this.senderName = senderName;
    this.message = message.isNotEmpty ? message : 'sent you a gift 🎁';
    visible = true;
    _notify();
  }

  void dismiss() {
    visible = false;
    _notify();
  }
}