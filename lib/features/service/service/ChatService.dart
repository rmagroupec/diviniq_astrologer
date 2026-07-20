import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:astrologer_app/features/service/model/chat_message.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ChatNote {
  final String id;
  final String text;
  final int dateTime;
  ChatNote({required this.id, required this.text, required this.dateTime});
}

class CallSessionSnapshot {
  final String status;
  final double? maxMinutes;
  final int? lastTickAt;
  final int? startedAt;
  final int? secondsRemaining;
  CallSessionSnapshot({
    required this.status,
    this.maxMinutes,
    this.lastTickAt,
    this.startedAt,
    this.secondsRemaining,
  });
}

class ChatService {
  static const String _dbUrl =
      "https://diviniq-5c0d0-default-rtdb.asia-southeast1.firebasedatabase.app/";

  // TODO: confirm exact base URL + path with your existing ApiService —
  // this mirrors the web app's upload_file / upload_mp3 endpoints, which
  // both take a multipart field named "image" and a Bearer token, and
  // return { status: true, results: "<hosted url>" }.
  static const String _apiBase = "https://admin.diviniq.in";
  static const String _uploadImagePath = "/astrologer_api/upload_a_image";
  static const String _uploadAudioPath = "/astrologer_api/upload_mp3_file";

  DatabaseReference get _root => FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL: _dbUrl,
      ).ref();

  /// SEND MESSAGE (TEXT / IMAGE / AUDIO) — unchanged, `type` is already generic.
  Future<void> sendMessage({
    required String groupId,
    required String senderId,
    required String receiverId,
    required String senderName,
    required String message,
    required String type,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final senderPath = 'Group/$groupId/$senderId/$receiverId';
    final receiverPath = 'Group/$groupId/$receiverId/$senderId';

    final messageId = _root.child(senderPath).push().key;
    if (messageId == null) {
      debugPrint("🔴 push() failed");
      return;
    }

    final chatMessage = ChatMessage(
      name: senderName,
      to: receiverId,
      from: senderId,
      message: message,
      type: type,
      messageId: messageId,
      dateTime: timestamp,
      seen: false,
    ).toJson();

    await _root.child('$senderPath/$messageId').set(chatMessage);
    await _root.child('$receiverPath/$messageId').set(chatMessage);
  }

  /// Uploads an image or audio file, returns the hosted URL or null.
  /// Mirrors web's uploadChatFile — multipart field "image" either way.
 Future<String?> uploadFile(File file, {required bool isAudio, required String token}) async {
    try {
      final uri = Uri.parse('$_apiBase${isAudio ? _uploadAudioPath : _uploadImagePath}');
      final req = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath(isAudio ? 'image' : 'file', file.path));
      final streamed = await req.send();
      final res = await http.Response.fromStream(streamed);
      final data = jsonDecode(res.body);
      debugPrint('[ChatService] uploadFile response: $data');

      if (data['status'] == true) {
        // Backend doesn't consistently return the URL under `results` —
        // observed shape is {status:true, file_img:'<url>', results:null}.
        // Check every field this endpoint has actually been seen to use.
        final url = data['results'] ?? data['file_img'] ?? data['mp3_file'] ?? data['url'] ?? data['image'];
        if (url != null) return url.toString();
      }
    } catch (e) {
      debugPrint("🔴 uploadFile failed: $e");
    }
    return null;
  }
  // lib/features/service/service/ChatService.dart
Future<CallSessionSnapshot> getCallSessionOnce(String channelId) async {
  final snap = await _root.child('CallSession/$channelId').get();
  final data = snap.value;
  final map = data == null ? <String, dynamic>{} : Map<String, dynamic>.from(data as Map);
  return CallSessionSnapshot(
    status: (map['status'] ?? '').toString(),
    maxMinutes: map['max_minutes'] == null ? null : double.tryParse('${map['max_minutes']}'),
    lastTickAt: map['last_tick_at'] == null ? null : int.tryParse('${map['last_tick_at']}'),
    startedAt: map['started_at'] == null ? null : int.tryParse('${map['started_at']}'),
    secondsRemaining: map['seconds_remaining'] == null ? null : int.tryParse('${map['seconds_remaining']}'),
  );
}

  Stream<List<ChatMessage>> getMessages({
    required String groupId,
    required String senderId,
    required String receiverId,
  }) {
    final ref = _root.child("Group").child(groupId).child(senderId).child(receiverId);
    return ref.orderByChild("date_time").onValue.map((event) {
      final data = event.snapshot.value;
      if (data == null) return <ChatMessage>[];
      final map = data as Map<dynamic, dynamic>;
      final list = map.values
          .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return list;
    });
  }

  void setTyping({required String groupId, required String userId, required bool isTyping}) {
    _root.child("Typing/$groupId/$userId").set(isTyping);
  }

  Stream<bool> typingStream({required String groupId, required String userId}) {
    return _root.child("Typing/$groupId/$userId").onValue.map((e) => e.snapshot.value == true);
  }

  Future<void> updateSeenStatus({required String path}) async {
    await _root.child(path).update({"seen": true});
  }

  // ── Notes (astrologer's own private notes) ──
  // Deliberately a DIFFERENT node than the user's own notes on web
  // (Notes/{gid}/{userId}) — astrologer's notes live at Notes/{gid}/{astroId}
  // so the two sides never see or overwrite each other's private notes.
  String _notesPath(String groupId, String astroId) => 'Notes/$groupId/$astroId';

  Stream<List<ChatNote>> notesStream({required String groupId, required String astroId}) {
    final ref = _root.child(_notesPath(groupId, astroId));
    return ref.onValue.map((event) {
      final data = event.snapshot.value;
      if (data == null) return <ChatNote>[];
      final map = data as Map<dynamic, dynamic>;
      final list = map.entries.map((e) {
        final v = Map<String, dynamic>.from(e.value);
        return ChatNote(
          id: e.key.toString(),
          text: v['text'] ?? '',
          dateTime: v['date_time'] ?? 0,
        );
      }).toList();
      list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return list;
    });
  }

  Future<void> addNote({
    required String groupId,
    required String astroId,
    required String userId,
    required String text,
  }) async {
    final path = _notesPath(groupId, astroId);
    final noteId = _root.child(path).push().key;
    if (noteId == null) return;
    await _root.child('$path/$noteId').set({
      'text': text,
      'from': astroId,
      'to': userId,
      'date_time': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deleteNote({required String groupId, required String astroId, required String noteId}) async {
    await _root.child('${_notesPath(groupId, astroId)}/$noteId').remove();
  }

  // ── CallSession billing timer sync — same node/fields the web app's
  // ChatContext.jsx reads: status / max_minutes / last_tick_at /
  // seconds_remaining. Astrologer side is read-only here; only the user
  // side / backend billing writes this node.
  Stream<CallSessionSnapshot> callSessionStream(String channelId) {
    final ref = _root.child('CallSession/$channelId');
    return ref.onValue.map((event) {
      final data = event.snapshot.value;
      final map = data == null ? <String, dynamic>{} : Map<String, dynamic>.from(data as Map);
      return CallSessionSnapshot(
        status: (map['status'] ?? '').toString(),
        maxMinutes: map['max_minutes'] == null ? null : double.tryParse('${map['max_minutes']}'),
        lastTickAt: map['last_tick_at'] == null ? null : int.tryParse('${map['last_tick_at']}'),
        startedAt: map['started_at'] == null ? null : int.tryParse('${map['started_at']}'),
        secondsRemaining: map['seconds_remaining'] == null ? null : int.tryParse('${map['seconds_remaining']}'),
      );
    });
  }
}