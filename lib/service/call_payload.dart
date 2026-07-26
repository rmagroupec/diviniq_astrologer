// lib/service/call_payload.dart
//
// WHY THIS FILE EXISTS
// --------------------
// The old payload codec in main.dart was:
//
//   encode: payload.entries.map((e) => '${e.key}=${e.value}').join('&')
//   decode: payload.split('&').map((e) => e.split('='))  // takes parts[1]
//
// `user_image` is a real URL, e.g.
//   https://admin.diviniq.in/img.php?id=99&size=lg
//
// Encoding that produced:
//   ...&user_image=https://admin.diviniq.in/img.php?id=99&size=lg&channel_id=ABC
//
// Decoding split on '&' turned "size=lg" into its own key and, worse,
// `e.split('=')` on the image entry returned parts[1] == "https://admin.diviniq.in/img.php?id"
// while everything after the first stray '&' shifted. On many payloads
// `channel_id` came back EMPTY, and onNotificationAction did:
//
//   if (channelId == null || channelId.isEmpty) { print('❌ channel_id missing'); return; }
//
// -> Reject silently did NOTHING. No reject_astro, no ring stop, no cancel.
//    120s later the backend timed it out as "missed". This is bug #1.
//
// Fix: single JSON string. No delimiter collisions, no ordering assumptions.
// Backwards compatible decoder so notifications posted by an OLD build that
// are still in the tray don't crash the NEW build.

import 'dart:convert';

class CallPayload {
  const CallPayload._();

  /// Encode a call payload for the notification `payload:` field.
  static String encode(Map<String, dynamic> data) {
    return jsonEncode(
      data.map((k, v) => MapEntry(k, v?.toString() ?? '')),
    );
  }

  /// Decode. Tolerates:
  ///  - new JSON format
  ///  - legacy `k=v&k=v` format (notifications already sitting in the tray
  ///    when the user updates the app)
  ///  - null / empty / malformed input (returns {} instead of throwing —
  ///    a throw inside a background isolate kills the whole handler)
  static Map<String, String> decode(String? payload) {
    if (payload == null || payload.trim().isEmpty) return const {};

    final trimmed = payload.trim();

    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          return decoded.map((k, v) => MapEntry('$k', v?.toString() ?? ''));
        }
      } catch (_) {
        // fall through to legacy parser
      }
    }

    // Legacy fallback: split on the FIRST '=' only, and only treat '&' as a
    // separator when the segment looks like `key=` with a sane key.
    final out = <String, String>{};
    for (final segment in trimmed.split('&')) {
      final idx = segment.indexOf('=');
      if (idx <= 0) continue;
      final key = segment.substring(0, idx);
      if (!_looksLikeKey(key)) continue;
      out[key] = segment.substring(idx + 1);
    }
    return out;
  }

  static bool _looksLikeKey(String k) =>
      RegExp(r'^[a-z_][a-z0-9_]*$', caseSensitive: false).hasMatch(k);
}