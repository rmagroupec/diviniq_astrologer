package com.astrologer.diviniq

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import com.google.firebase.FirebaseApp
import com.google.firebase.database.FirebaseDatabase
import com.google.firebase.database.ServerValue
import org.json.JSONArray
import org.json.JSONObject

private const val TAG = "CallActionReceiver"

/**
 * THE GUARANTEED PATH.
 *
 * This is the piece that was missing. Everything about declining a call used
 * to depend on a Dart isolate being alive:
 *
 *   notification Reject
 *     -> flutter_local_notifications background action isolate
 *       -> updateCallStatus() HTTP POST      (isolate often died first)
 *       -> LocalNotificationService.cancelCall()
 *         -> CallForegroundService.stop()
 *           -> MethodChannel("call_foreground_service")
 *             -> registered ONLY in MainActivity.configureFlutterEngine
 *               -> DOES NOT EXIST when the app is backgrounded or killed
 *                 -> throws -> swallowed by `catch (_) {}` -> RING FOREVER
 *
 * A BroadcastReceiver declared in the manifest is started by the system
 * itself. It needs no Flutter engine, no Dart isolate, and no running
 * Activity. So Reject now:
 *
 *   1. Stops the ring and the foreground service        (instant, always)
 *   2. Cancels the notification                          (instant, always)
 *   3. Writes reject_astro to Firebase RTDB natively      (disconnects the
 *      caller, whose device listens to CallSession/{id})
 *   4. Queues the backend POST for Dart to flush          (survives reboot)
 *
 * Step 3 is what actually makes "the call is not disconnected" go away. The
 * user's app does not poll your REST API — it listens to RTDB. Previously
 * the ONLY reject signal was the REST POST, so the caller stayed connected
 * until your server got around to mirroring it, or until the 120s watchdog
 * marked the whole thing missed.
 */
class CallActionReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_ACCEPT = "com.astrologer.diviniq.CALL_ACCEPT"
        const val ACTION_REJECT = "com.astrologer.diviniq.CALL_REJECT"
        const val ACTION_TIMEOUT = "com.astrologer.diviniq.CALL_TIMEOUT"

        /** Native-side queue Dart drains on next launch. */
        const val PREFS_NAME = "call_pending_status"
        const val PREFS_KEY = "queue"

        // Point this at your RTDB instance explicitly rather than relying on
        // google-services.json carrying firebase_url.
        const val RTDB_URL = "https://diviniq-5c0d0-default-rtdb.firebaseio.com"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val notifId = intent.getIntExtra(CallForegroundService.NOTIF_ID_EXTRA, 1)
        val channelId = intent.getStringExtra(CallForegroundService.CHANNEL_ID_EXTRA).orEmpty()
        val type = intent.getStringExtra(CallForegroundService.TYPE_EXTRA).orEmpty()

        Log.d(TAG, "action=$action channelId=$channelId type=$type")

        when (action) {
            ACTION_REJECT -> handleTerminal(context, notifId, channelId, "reject_astro")
            ACTION_TIMEOUT -> handleTerminal(context, notifId, channelId, "missed")
            // NOTE: there is deliberately NO accept branch here.
            //
            // Android 12 (API 31) bans notification trampolines — a
            // notification action that starts a BroadcastReceiver which then
            // calls startActivity() is blocked by the platform. Accept
            // therefore uses PendingIntent.getActivity() directly, built in
            // CallForegroundService.openAppIntent(). MainActivity silences
            // the service itself in onNewIntent/configureFlutterEngine.
            else -> Log.w(TAG, "unhandled action: $action")
        }
    }

    // ── REJECT / TIMEOUT ────────────────────────────────────────────────────

    private fun handleTerminal(
        context: Context,
        notifId: Int,
        channelId: String,
        status: String
    ) {
        // 1 + 2 — silence and dismiss. Synchronous, no network, no Flutter.
        CallForegroundService.stop(context, notifId)
        try {
            context.getSystemService(NotificationManager::class.java)?.cancel(notifId)
        } catch (e: Exception) {
            Log.e(TAG, "cancel notification failed: ${e.message}")
        }

        if (channelId.isEmpty()) {
            Log.w(TAG, "no channelId — cannot signal $status")
            return
        }

        // 4 — queue the backend POST first, so it survives even if the RTDB
        // write below never completes.
        enqueueForDart(context, channelId, status)

        // 3 — RTDB write. goAsync() keeps the receiver alive past onReceive()
        // so the write actually gets flushed instead of being killed with us.
        val pending = goAsync()
        try {
            if (FirebaseApp.getApps(context).isEmpty()) {
                FirebaseApp.initializeApp(context)
            }
            val db = FirebaseDatabase.getInstance(RTDB_URL)
            // Disk persistence means Firebase retries this itself if the
            // device is offline right now.
            try {
                db.setPersistenceEnabled(true)
            } catch (_: Exception) {
                // Already called elsewhere in the process — fine.
            }

            val payload = hashMapOf<String, Any>(
                "status" to status,
                "endedAt" to ServerValue.TIMESTAMP,
                "endedBy" to "astrologer"
            )

            db.getReference("CallSession").child(channelId)
                .updateChildren(payload)
                .addOnCompleteListener { task ->
                    if (task.isSuccessful) {
                        Log.d(TAG, "RTDB $channelId -> $status ✅")
                        dequeueForDart(context, channelId, status)
                    } else {
                        Log.e(TAG, "RTDB $channelId -> $status failed: ${task.exception?.message}")
                    }
                    pending.finish()
                }
        } catch (e: Exception) {
            Log.e(TAG, "RTDB write threw: ${e.message}", e)
            pending.finish()
        }
    }

    // ── native pending queue (drained by Dart on next launch) ───────────────

    private fun enqueueForDart(context: Context, channelId: String, status: String) {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val arr = JSONArray(prefs.getString(PREFS_KEY, "[]"))
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                if (o.optString("channel_id") == channelId &&
                    o.optString("status") == status
                ) return // already queued
            }
            arr.put(
                JSONObject()
                    .put("channel_id", channelId)
                    .put("status", status)
                    .put("ts", System.currentTimeMillis())
            )
            prefs.edit().putString(PREFS_KEY, arr.toString()).apply()
        } catch (e: Exception) {
            Log.e(TAG, "enqueue failed: ${e.message}")
        }
    }

    private fun dequeueForDart(context: Context, channelId: String, status: String) {
        // Deliberately a no-op on the RTDB success path: the BACKEND POST is
        // still outstanding, and that is what this queue is for. Dart drains
        // it and clears entries only once the REST call succeeds.
    }

    private fun startServiceCompat(context: Context, intent: Intent) {
        try {
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        } catch (e: Exception) {
            Log.e(TAG, "startService failed: ${e.message}")
        }
    }
}