package com.astrologer.diviniq

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import androidx.core.app.NotificationCompat

/// Foreground service that owns BOTH the call notification AND the
/// ringing sound/vibration. Both must live here (not in a Flutter widget)
/// because this is the only piece guaranteed to be running across
/// foreground/background/killed app states.
///
/// Lifecycle:
///   ACTION_START (default/no action) -> show notification, START ringtone
///     loop + repeating vibration (this is the "ringing, unanswered" state)
///   ACTION_UPDATE / ACTION_START_TIMER -> call was answered: STOP ringtone
///     + vibration, keep the (now silent) ongoing notification
///   ACTION_STOP -> call declined/ended: stop everything, remove notification
class CallForegroundService : Service() {

    companion object {
        const val CHANNEL_ID = "incoming_call_v2" // must match localNotificationService.dart
        const val NOTIF_ID_EXTRA = "notif_id"
        const val TITLE_EXTRA = "title"
        const val BODY_EXTRA = "body"
        const val WHEN_MILLIS_EXTRA = "when_millis"
        const val ACTION_STOP = "com.astrologer.diviniq.STOP_CALL_SERVICE"
        const val ACTION_UPDATE = "com.astrologer.diviniq.UPDATE_CALL_SERVICE"
        const val ACTION_START_TIMER = "com.astrologer.diviniq.START_TIMER_CALL_SERVICE"
    }

    private var ringtonePlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopRingingAndVibration()
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        val notifId = intent?.getIntExtra(NOTIF_ID_EXTRA, 1) ?: 1
        val title = intent?.getStringExtra(TITLE_EXTRA) ?: "Call"
        val body = intent?.getStringExtra(BODY_EXTRA) ?: ""

        createChannelIfNeeded()

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setSmallIcon(applicationInfo.icon)
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setPriority(NotificationCompat.PRIORITY_MAX)

        when (intent?.action) {
            ACTION_START_TIMER -> {
                // Answered: stop ringing/vibrating, switch to a live,
                // OS-ticked timer. Set the chronometer base ONCE (or only
                // when a real Firebase correction lands) — never per
                // second — Android animates the text on its own from here.
                stopRingingAndVibration()
                val whenMillis = intent.getLongExtra(WHEN_MILLIS_EXTRA, System.currentTimeMillis())
                builder.setWhen(whenMillis)
                    .setShowWhen(true)
                    .setUsesChronometer(true)
                    .setContentText(body)
            }
            ACTION_UPDATE -> {
                // Answered (no timer data yet): stop ringing/vibrating,
                // keep a plain silent "in progress" notification.
                stopRingingAndVibration()
                builder.setContentText(body)
            }
            else -> {
                // Default = ringing, unanswered. Start the loop.
                builder.setContentText(body)
                startRingingAndVibration()
            }
        }

        val notification = builder.build()

        // Re-calling startForeground() with the same id on every branch is
        // what keeps this notification bound to the service (non-removable)
        // through every state transition — never let flutter_local_notifications'
        // own show()/notify() touch this same id after this point.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            // microphone + camera reflects what's ACTUALLY happening during
            // the call (Agora recording audio/video) and only needs the
            // FOREGROUND_SERVICE_MICROPHONE / FOREGROUND_SERVICE_CAMERA
            // manifest permissions — no MANAGE_OWN_CALLS / dialer role
            // requirement like the "phoneCall" type has (that one is for
            // apps implementing Android's real ConnectionService telecom
            // integration, which this app does not do).
            startForeground(
                notifId,
                notification,
                android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE or
                    android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA
            )
        } else {
            startForeground(notifId, notification)
        }

        return START_STICKY
    }

    private fun startRingingAndVibration() {
        // Idempotent — calling "start" twice for the same call (e.g. FCM
        // redelivers) must not stack a second overlapping ringtone.
        if (ringtonePlayer?.isPlaying == true) return

        try {
            val ringUri = RingtoneManager.getActualDefaultRingtoneUri(this, RingtoneManager.TYPE_RINGTONE)
                ?: RingtoneManager.getValidRingtoneUri(this)

            ringtonePlayer?.release()
            ringtonePlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(this@CallForegroundService, ringUri)
                isLooping = true
                setVolume(1.0f, 1.0f)
                prepare()
                start()
            }
        } catch (e: Exception) {
            // Missing/invalid ringtone URI on some OEMs — fail silently,
            // the notification (with its own channel sound) still fires.
        }

        vibrator = getSystemService(Vibrator::class.java)
        val pattern = longArrayOf(0, 800, 800) // wait, buzz, pause — repeats
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0)) // repeatIndex 0 = loop
        } else {
            @Suppress("DEPRECATION")
            vibrator?.vibrate(pattern, 0)
        }
    }

    private fun stopRingingAndVibration() {
        try {
            ringtonePlayer?.let {
                if (it.isPlaying) it.stop()
                it.release()
            }
        } catch (e: Exception) {
            // Already stopped/released — safe to ignore.
        }
        ringtonePlayer = null

        vibrator?.cancel()
        vibrator = null
    }

    private fun createChannelIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val mgr = getSystemService(NotificationManager::class.java)
            if (mgr.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Incoming Calls",
                    NotificationManager.IMPORTANCE_HIGH
                )
                channel.description = "Audio/Video call ringing and in-progress state"
                // Leave the channel's own sound/vibration at defaults or
                // disabled — the service plays the real looped ringtone
                // and repeating vibration itself, so a channel default
                // sound would just double up on the first "ding".
                channel.setSound(null, null)
                channel.enableVibration(false)
                mgr.createNotificationChannel(channel)
            }
        }
    }

    override fun onDestroy() {
        stopRingingAndVibration()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}