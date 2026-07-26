package com.astrologer.diviniq

import android.content.Intent
import android.os.Build
import android.util.Log
import com.google.firebase.messaging.RemoteMessage
import io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingService

private const val TAG = "MyFCMService"

/**
 * THE PIECE THAT WAS MISSING.
 *
 * My earlier design started the ringing foreground service from Dart:
 *
 *     firebaseMessagingBackgroundHandler          (background isolate)
 *       -> LocalNotificationService.showRinging()
 *         -> CallForegroundService.start()
 *           -> MethodChannel("call_foreground_service")
 *             -> registered ONLY in MainActivity.configureFlutterEngine
 *
 * That channel does not exist in the FCM background isolate. So
 * `start()` always threw, `catch` returned false, and the native looped
 * ringtone NEVER started when a call arrived with the app backgrounded or
 * killed. The only sound left was the notification channel's one-shot tone —
 * and if res/raw/call_ringtone.mp3 was missing, not even that.
 *
 * That is your "ringtone not playing". It was a design error on my part: I
 * documented the channel as "best-effort, no-ops otherwise" and then relied on
 * it for the primary ringing path.
 *
 * The fix is to start the service from NATIVE code, in a real
 * FirebaseMessagingService that runs in the app process regardless of whether
 * any Dart isolate is alive.
 *
 * IMPORTANT: this extends FlutterFirebaseMessagingService and calls super, so
 * the firebase_messaging plugin still receives every message and your
 * firebaseMessagingBackgroundHandler keeps working exactly as before. Do NOT
 * extend FirebaseMessagingService directly — that swallows messages before
 * the plugin sees them and silently breaks all your Dart-side handling.
 */
class MyFirebaseMessagingService : FlutterFirebaseMessagingService() {

    override fun onMessageReceived(message: RemoteMessage) {
        val data = message.data
        Log.d(TAG, "onMessageReceived: $data")

        val notificationType = data["notification_type"] ?: ""
        val channelId = data["channel_id"] ?: ""
        val type = data["type"] ?: ""

        when {
            // Incoming call -> start ringing natively, right now.
            notificationType == "initiate" && channelId.isNotEmpty() -> {
                val title = data["title"] ?: "Incoming Call"
                val body = "${data["user_name"] ?: "Someone"} is calling you"

                val intent = Intent(this, CallForegroundService::class.java).apply {
                    putExtra(CallForegroundService.NOTIF_ID_EXTRA, CallForegroundService.CALL_NOTIF_ID)
                    putExtra(CallForegroundService.CHANNEL_ID_EXTRA, channelId)
                    putExtra(CallForegroundService.TYPE_EXTRA, type)
                    putExtra(CallForegroundService.TITLE_EXTRA, title)
                    putExtra(CallForegroundService.BODY_EXTRA, body)
                }
                startServiceCompat(intent)
            }

            // Caller hung up / rejected / timed out -> stop everything.
            notificationType in TERMINAL_PUSHES -> {
                Log.d(TAG, "terminal push '$notificationType' — stopping ring")
                CallForegroundService.stop(this, CallForegroundService.CALL_NOTIF_ID)
            }
        }

        // ALWAYS hand off to the Flutter plugin so Dart still sees the message.
        super.onMessageReceived(message)
    }

    private fun startServiceCompat(intent: Intent) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
        } catch (e: Exception) {
            // On Android 12+ a background app cannot normally start a
            // foreground service. High-priority FCM data messages grant a
            // temporary exemption — make sure your server sends
            // priority: "high" / android.priority: HIGH, or this throws.
            Log.e(TAG, "startForegroundService failed: ${e.message}", e)
        }
    }

    companion object {
        private val TERMINAL_PUSHES = setOf(
            "end_user", "reject_user", "disconnect_user",
            "cancel_user", "missed", "timeout"
        )
    }
}