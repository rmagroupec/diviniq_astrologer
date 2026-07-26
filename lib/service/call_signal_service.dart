// lib/service/call_signal_service.dart
//
// WHY THIS FILE EXISTS
// --------------------
// The old reject path was a single fire-and-forget HTTP POST:
//
//   await callStatusService.updateCallStatus(channelId: id, status: 'reject_astro');
//
// with a `try { } catch (e) { print(...); return false; }` wrapper. Every
// failure mode was swallowed and nothing retried:
//
//   * It runs in flutter_local_notifications' BACKGROUND ACTION ISOLATE when
//     the app is backgrounded or killed. Android gives that isolate a short,
//     unguaranteed window. A cold TLS handshake to admin.diviniq.in on a slow
//     network routinely outlives it. The isolate is torn down mid-request,
//     the POST never lands, updateCallStatus never even reaches its catch.
//   * ApiClient._handleResponse THROWS on 401. Caught -> returns false ->
//     nobody notices the token was stale.
//   * Any SocketException / timeout -> returns false -> nobody retries.
//
// When the POST doesn't land, the backend never learns the astrologer
// declined, so its own 120-second watchdog fires and marks the call MISSED.
// That is precisely the reported "after 120 seconds call automatically goes
// to missed call in all channels".
//
// And critically: the HTTP call was the ONLY signal. The USER's device does
// not poll your backend — it listens to Firebase RTDB `CallSession/{id}`.
// So even when the POST succeeded, the caller only disconnected if your
// backend then mirrored the status into RTDB. Any lag or failure there and
// the caller's phone keeps ringing. That is "the call is not disconnected".
//
// THE FIX — three layers, fastest and most reliable first:
//
//   1. Firebase RTDB write to CallSession/{channelId}/status.
//      This is what the OTHER party is actually listening to, so it
//      disconnects the caller immediately. The Firebase SDK persists writes
//      to disk and retries them itself across process death and network
//      loss — it is the only transport here that survives isolate teardown.
//   2. Backend HTTP POST (unchanged endpoint, so no server work needed).
//   3. If (2) fails, the intent is persisted to SharedPreferences and
//      flushed on next app start / next FCM. Delivery becomes eventual
//      rather than best-effort.
//
// All three are idempotent and guarded so a double-tap can't double-fire.

import 'dart:async';
import 'dart:convert';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ChatCallStatusService.dart';

/// Terminal statuses. Anything in here means "this call is over, tear
/// everything down". Note `reject_astro` and `end_astro` — the old provider
/// `_endStatuses` sets were MISSING these, so when THIS device rejected, its
/// own listener never fired and its own UI never dismissed.
const Set<String> kTerminalCallStatuses = {
  'end_user',
  'end_astro',
  'reject_user',
  'reject_astro',
  'rejected',
  'wallet_empty',
  'missed',
  'timeout',
  'cancelled',
  'canceled',
};

/// How long the backend waits before auto-marking a call missed. Kept here so
/// the local ring timeout can be derived from it rather than guessed.
const Duration kBackendRingTimeout = Duration(seconds: 120);

/// Local ring watchdog. Fires slightly BEFORE the backend so the device tears
/// itself down cleanly instead of being surprised by a `missed` push.
const Duration kLocalRingTimeout = Duration(seconds: 115);

class CallSignalService {
  CallSignalService._();
  static final CallSignalService instance = CallSignalService._();

  static const String _pendingKey = 'pending_call_status_v1';
  static const String _rtdbRoot = 'CallSession';

  final CallStatusService _http = CallStatusService();

  /// Guards against the same terminal status being sent twice for the same
  /// call within one isolate lifetime (double-tap on Reject, notification
  /// action + in-app screen both firing, FCM redelivery, etc.).
  final Set<String> _inFlight = <String>{};

  // ───────────────────────────────────────────────────────────────────────
  // PUBLIC API
  // ───────────────────────────────────────────────────────────────────────

  /// Send a terminal status for [channelId]. Returns as soon as the RTDB
  /// write is acknowledged (or fails) — the HTTP leg continues in the
  /// background and self-heals via the pending queue.
  ///
  /// Safe to call from ANY isolate, including the FCM background isolate and
  /// the notification-action isolate.
  Future<void> sendStatus({
    required String channelId,
    required String status,
  }) async {
    if (channelId.isEmpty) {
      debugPrint('[CallSignal] refusing to send "$status" with empty channelId');
      return;
    }

    final guard = '$channelId::$status';
    if (_inFlight.contains(guard)) {
      debugPrint('[CallSignal] duplicate suppressed: $guard');
      return;
    }
    _inFlight.add(guard);

    // Persist BEFORE attempting anything. If this isolate dies one line from
    // now, the intent survives and gets flushed on next launch.
    await _enqueue(channelId: channelId, status: status);

    // Layer 1 — RTDB. This is what actually disconnects the other party.
    final rtdbOk = await _writeRtdb(channelId: channelId, status: status);

    // Layer 2 — backend HTTP.
    final httpOk = await _postBackend(channelId: channelId, status: status);

    if (httpOk) {
      await _dequeue(channelId: channelId, status: status);
    } else {
      debugPrint(
        '[CallSignal] HTTP leg failed for $guard '
        '(rtdb=$rtdbOk) — left queued for retry',
      );
    }
  }

  /// Call once from main() after Firebase.initializeApp(), and again from the
  /// FCM background handler. Retries anything that never made it to the
  /// backend. Entries older than 24h are dropped.
  Future<void> flushPending() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_pendingKey) ?? const <String>[];
    if (raw.isEmpty) return;

    debugPrint('[CallSignal] flushing ${raw.length} pending status write(s)');

    final survivors = <String>[];
    final cutoff = DateTime.now()
        .subtract(const Duration(hours: 24))
        .millisecondsSinceEpoch;

    for (final entry in raw) {
      Map<String, dynamic> decoded;
      try {
        decoded = jsonDecode(entry) as Map<String, dynamic>;
      } catch (_) {
        continue; // corrupt entry — drop it
      }

      final ts = (decoded['ts'] as num?)?.toInt() ?? 0;
      if (ts < cutoff) continue;

      final channelId = decoded['channel_id']?.toString() ?? '';
      final status = decoded['status']?.toString() ?? '';
      if (channelId.isEmpty || status.isEmpty) continue;

      // Re-run BOTH legs. RTDB is idempotent (same value written twice is a
      // no-op) and the backend endpoint is idempotent for terminal states.
      await _writeRtdb(channelId: channelId, status: status);
      final ok = await _postBackend(channelId: channelId, status: status);
      if (!ok) survivors.add(entry);
    }

    await prefs.setStringList(_pendingKey, survivors);
  }

  /// Clears the in-flight guard for a channel. Call when a fresh call with
  /// the same channelId could legitimately start again (rare, but keeps the
  /// set from growing unbounded in a long-lived process).
  void releaseGuard(String channelId) {
    _inFlight.removeWhere((g) => g.startsWith('$channelId::'));
  }

  // ───────────────────────────────────────────────────────────────────────
  // LAYER 1 — Firebase RTDB
  // ───────────────────────────────────────────────────────────────────────

  Future<bool> _writeRtdb({
    required String channelId,
    required String status,
  }) async {
    try {
      final ref = FirebaseDatabase.instance.ref('$_rtdbRoot/$channelId');
      await ref.update({
        'status': status,
        'endedAt': ServerValue.timestamp,
        'endedBy': 'astrologer',
      }).timeout(const Duration(seconds: 8));
      debugPrint('[CallSignal] RTDB $channelId -> $status ✅');
      return true;
    } on TimeoutException {
      // The SDK keeps the write queued on disk and will land it itself.
      debugPrint('[CallSignal] RTDB $channelId -> $status timed out '
          '(SDK will retry from disk)');
      return false;
    } catch (e) {
      debugPrint('[CallSignal] RTDB $channelId -> $status FAILED: $e');
      return false;
    }
  }

  // ───────────────────────────────────────────────────────────────────────
  // LAYER 2 — backend HTTP
  // ───────────────────────────────────────────────────────────────────────

  Future<bool> _postBackend({
    required String channelId,
    required String status,
  }) async {
    // Two quick attempts. More than that and we're better off letting the
    // pending queue handle it on next launch than blocking a dying isolate.
    for (var attempt = 1; attempt <= 2; attempt++) {
      try {
        final ok = await _http
            .updateCallStatus(channelId: channelId, status: status)
            .timeout(const Duration(seconds: 10));
        if (ok) {
          debugPrint('[CallSignal] HTTP $channelId -> $status ✅');
          return true;
        }
      } catch (e) {
        debugPrint('[CallSignal] HTTP attempt $attempt failed: $e');
      }
      if (attempt == 1) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
      }
    }
    return false;
  }

  // ───────────────────────────────────────────────────────────────────────
  // LAYER 3 — durable queue
  // ───────────────────────────────────────────────────────────────────────

  Future<void> _enqueue({
    required String channelId,
    required String status,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_pendingKey) ?? <String>[];
      final entry = jsonEncode({
        'channel_id': channelId,
        'status': status,
        'ts': DateTime.now().millisecondsSinceEpoch,
      });
      // Don't duplicate an identical pending intent.
      if (!list.any((e) => _sameIntent(e, channelId, status))) {
        list.add(entry);
        await prefs.setStringList(_pendingKey, list);
      }
    } catch (e) {
      debugPrint('[CallSignal] enqueue failed: $e');
    }
  }

  Future<void> _dequeue({
    required String channelId,
    required String status,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_pendingKey) ?? <String>[];
      list.removeWhere((e) => _sameIntent(e, channelId, status));
      await prefs.setStringList(_pendingKey, list);
    } catch (e) {
      debugPrint('[CallSignal] dequeue failed: $e');
    }
  }

  bool _sameIntent(String entry, String channelId, String status) {
    try {
      final m = jsonDecode(entry) as Map<String, dynamic>;
      return m['channel_id'] == channelId && m['status'] == status;
    } catch (_) {
      return false;
    }
  }
}