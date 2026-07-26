package com.astrologer.diviniq

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log
import androidx.core.app.NotificationCompat

private const val TAG = "CallFGService"

class CallForegroundService : Service() {

    companion object {
        const val CHANNEL_ID = "incoming_call_v3"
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
        Log.d(TAG, "onStartCommand action=${intent?.action}")

        createChannelIfNeeded()
        val notifId = intent?.getIntExtra(NOTIF_ID_EXTRA, 1) ?: 1

        if (intent?.action == ACTION_STOP) {
            // Even though we're stopping, Android requires startForeground()
            // to be called in this onStartCommand if the service was launched
            // via startForegroundService() — otherwise it throws
            // ForegroundServiceDidNotStartInTimeException. Satisfy it with a
            // throwaway notification, then immediately remove everything.
            try {
                val stopNotification = NotificationCompat.Builder(this, CHANNEL_ID)
                    .setContentTitle("Call ended")
                    .setSmallIcon(applicationInfo.icon)
                    .build()
                startForeground(notifId, stopNotification)
            } catch (e: Exception) {
                // Already in foreground or already stopped — safe to ignore.
                Log.e(TAG, "startForeground (stop-path) failed: ${e.message}")
            }

            stopRingingAndVibration()
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        val title = intent?.getStringExtra(TITLE_EXTRA) ?: "Call"
        val body = intent?.getStringExtra(BODY_EXTRA) ?: ""

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setSmallIcon(applicationInfo.icon)
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setPriority(NotificationCompat.PRIORITY_MAX)

        when (intent?.action) {
            ACTION_START_TIMER -> {
                Log.d(TAG, "ACTION_START_TIMER — stopping ring")
                stopRingingAndVibration()
                val whenMillis = intent.getLongExtra(WHEN_MILLIS_EXTRA, System.currentTimeMillis())
                builder.setWhen(whenMillis).setShowWhen(true).setUsesChronometer(true).setContentText(body)
            }
            ACTION_UPDATE -> {
                Log.d(TAG, "ACTION_UPDATE — stopping ring")
                stopRingingAndVibration()
                builder.setContentText(body)
            }
            else -> {
                Log.d(TAG, "default branch — starting ring")
                builder.setContentText(body)
                startRingingAndVibration()
            }
        }

        val notification = builder.build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val hasMic = androidx.core.content.ContextCompat.checkSelfPermission(
                this, android.Manifest.permission.RECORD_AUDIO
            ) == android.content.pm.PackageManager.PERMISSION_GRANTED
            Log.d(TAG, "hasMic=$hasMic")

            var promoted = false
            try {
                if (hasMic) {
                    Log.d(TAG, "startForeground: MICROPHONE|CAMERA")
                    startForeground(
                        notifId, notification,
                        android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE or
                            android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA
                    )
                } else {
                    Log.d(TAG, "startForeground: DATA_SYNC")
                    startForeground(
                        notifId, notification,
                        android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
                    )
                }
                promoted = true
                Log.d(TAG, "startForeground SUCCESS")
            } catch (e: Exception) {
                Log.e(TAG, "startForeground FAILED: ${e.javaClass.simpleName}: ${e.message}", e)
            }

            if (!promoted) {
                Log.w(TAG, "not promoted to foreground — ringtone/vibration left running unpromoted")
            }
        } else {
            startForeground(notifId, notification)
        }

        return START_STICKY
    }

    private fun startRingingAndVibration() {
        if (ringtonePlayer?.isPlaying == true) {
            Log.d(TAG, "ringtone already playing — skip")
            return
        }

        try {
            val ringUri = RingtoneManager.getActualDefaultRingtoneUri(this, RingtoneManager.TYPE_RINGTONE)
                ?: RingtoneManager.getValidRingtoneUri(this)
            Log.d(TAG, "ringUri=$ringUri")

            if (ringUri == null) {
                Log.e(TAG, "ringUri is NULL — no ringtone URI available on this device")
                return
            }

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
            Log.d(TAG, "MediaPlayer started OK")
        } catch (e: Exception) {
            Log.e(TAG, "startRingingAndVibration FAILED: ${e.javaClass.simpleName}: ${e.message}", e)
        }

        vibrator = getSystemService(Vibrator::class.java)
        val pattern = longArrayOf(0, 800, 800)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
        } else {
            @Suppress("DEPRECATION")
            vibrator?.vibrate(pattern, 0)
        }
    }

    private fun stopRingingAndVibration() {
        Log.d(TAG, "stopRingingAndVibration")
        try {
            ringtonePlayer?.let {
                if (it.isPlaying) it.stop()
                it.release()
            }
        } catch (e: Exception) {
            Log.e(TAG, "stop/release failed: ${e.message}")
        }
        ringtonePlayer = null
        vibrator?.cancel()
        vibrator = null
    }

    private fun createChannelIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val mgr = getSystemService(NotificationManager::class.java)
            if (mgr.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(CHANNEL_ID, "Incoming Calls", NotificationManager.IMPORTANCE_HIGH)
                channel.description = "Audio/Video call ringing and in-progress state"
                channel.setSound(null, null)
                channel.enableVibration(false)
                mgr.createNotificationChannel(channel)
            }
        }
    }

    override fun onDestroy() {
        Log.d(TAG, "onDestroy")
        stopRingingAndVibration()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}