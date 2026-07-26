package com.astrologer.diviniq

import android.content.Intent
import android.os.Build
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

class MyFirebaseMessagingService : FirebaseMessagingService() {

    override fun onMessageReceived(remoteMessage: RemoteMessage) {
        super.onMessageReceived(remoteMessage)

        val data = remoteMessage.data
        if (data["notification_type"] != "initiate") return // only ring for incoming calls

        val notifId = (data["channel_id"] ?: "").hashCode() and 0x7fffffff
        val title = data["title"] ?: "Incoming Call"
        val body = "${data["user_name"] ?: "Someone"} is calling you"

        val intent = Intent(this, CallForegroundService::class.java).apply {
            putExtra(CallForegroundService.NOTIF_ID_EXTRA, notifId)
            putExtra(CallForegroundService.TITLE_EXTRA, title)
            putExtra(CallForegroundService.BODY_EXTRA, body)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    override fun onNewToken(token: String) {
        super.onNewToken(token)
        // Leave empty unless you already have a native token uploader —
        // your existing Dart-side FirebaseMessaging.instance.onTokenRefresh
        // logic keeps working as-is.
    }
}