package com.astrologer.diviniq

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

private const val TAG = "CallFGService"

/**
 * Foreground service that owns the call notification AND the ringing
 * sound/vibration.
 *
 * WHAT CHANGED AND WHY
 * --------------------
 * 1. The service now OWNS the notification's Accept/Reject actions, wired to
 *    CallActionReceiver via PendingIntents. Previously the actions lived on
 *    the flutter_local_notifications post and were handled in Dart's
 *    background action isolate, which then tried to stop this service over a
 *    MethodChannel registered only in MainActivity. When the app was
 *    backgrounded or killed that channel did not exist, the invoke threw,
 *    Dart's `catch (_) {}` swallowed it, and this service kept the looped
 *    MediaPlayer running forever. That was the "ring is not stopped" bug.
 *    Reject now stops the ring through pure Android IPC with zero Flutter
 *    involvement, so it works in every process state.
 *
 * 2. `channelId` and `type` are carried through so the Reject action knows
 *    which call it is declining and can write the terminal status straight
 *    to Firebase RTDB (see CallActionReceiver).
 *
 * 3. ACTION_STOP is now safe to deliver via startForegroundService(). The old
 *    code was reached via startService() from MainActivity, which throws
 *    BackgroundServiceStartNotAllowedException on Android 12+ when the app is
 *    in the background — another silent path to a ringtone that never stopped.
 *
 * 4. A RING_TIMEOUT_MS self-watchdog. If nothing resolves the call, the
 *    service stops itself rather than ringing indefinitely when an FCM
 *    cancel push is dropped.
 *
 * Lifecycle:
 *   ACTION_START (default)  -> notification + ringtone loop + vibration
 *   ACTION_UPDATE           -> answered: stop ring, keep silent ongoing notif
 *   ACTION_START_TIMER      -> answered: as above, plus OS chronometer
 *   ACTION_STOP             -> declined/ended: stop everything, remove notif
 */
class CallForegroundService : Service() {

    companion object {
        // MUST match LocalNotificationService.callChannelId in Dart.
        // Bumped to v5: the channel now uses the SYSTEM DEFAULT RINGTONE.
        // Android will not mutate an existing channel's sound, so the id had
        // to change for the new config to take effect.
        const val CHANNEL_ID = "incoming_call_v5"

        /**
         * FIXED notification id — must match LocalNotificationService.callNotifId
         * in Dart.
         *
         * This replaces `channelId.hashCode`. Dart's String.hashCode is NOT
         * guaranteed stable across processes: the notification was posted from
         * the FCM background isolate, and if the process died before Reject was
         * tapped, the new process computed a DIFFERENT id and
         * _plugin.cancel(wrongId) cancelled nothing. That is your "on reject
         * click, notification not hidden".
         *
         * Only one call rings at a time, so a constant is correct and removes
         * the whole class of bug.
         */
        const val CALL_NOTIF_ID = 424242

        const val NOTIF_ID_EXTRA = "notif_id"
        const val CHANNEL_ID_EXTRA = "channel_id"
        const val TYPE_EXTRA = "call_type"
        const val TITLE_EXTRA = "title"
        const val BODY_EXTRA = "body"
        const val WHEN_MILLIS_EXTRA = "when_millis"

        const val ACTION_STOP = "com.astrologer.diviniq.STOP_CALL_SERVICE"
        const val ACTION_UPDATE = "com.astrologer.diviniq.UPDATE_CALL_SERVICE"
        const val ACTION_START_TIMER = "com.astrologer.diviniq.START_TIMER_CALL_SERVICE"

        /** Local watchdog. Slightly under the backend's 120s so we tear down first. */
        const val RING_TIMEOUT_MS = 115_000L

        /** Lets Dart ask whether native already owns the audio. */
        @Volatile
        @JvmStatic
        var isRinging: Boolean = false
            private set

        @Volatile
        @JvmStatic
        var activeChannelId: String? = null
            private set

        /** Convenience for any caller that needs a guaranteed stop. */
        @JvmStatic
        fun stop(context: android.content.Context, notifId: Int) {
            val intent = Intent(context, CallForegroundService::class.java).apply {
                action = ACTION_STOP
                putExtra(NOTIF_ID_EXTRA, notifId)
            }
            // startForegroundService, NOT startService — see note 3 above.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
    }

    private var ringtonePlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private val timeoutHandler = android.os.Handler(android.os.Looper.getMainLooper())
    private var timeoutRunnable: Runnable? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d(TAG, "onStartCommand action=${intent?.action}")

        createChannelIfNeeded()
        val notifId = intent?.getIntExtra(NOTIF_ID_EXTRA, 1) ?: 1

        if (intent?.action == ACTION_STOP) {
            // Android requires startForeground() in this onStartCommand if the
            // service was launched via startForegroundService(), otherwise it
            // throws ForegroundServiceDidNotStartInTimeException. Satisfy it
            // with a throwaway, then immediately remove everything.
            try {
                startForeground(
                    notifId,
                    NotificationCompat.Builder(this, CHANNEL_ID)
                        .setContentTitle("Call ended")
                        .setSmallIcon(applicationInfo.icon)
                        .build()
                )
            } catch (e: Exception) {
                Log.e(TAG, "startForeground (stop-path) failed: ${e.message}")
            }

            teardown()
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        val title = intent?.getStringExtra(TITLE_EXTRA) ?: "Call"
        val body = intent?.getStringExtra(BODY_EXTRA) ?: ""
        val callChannelId = intent?.getStringExtra(CHANNEL_ID_EXTRA) ?: activeChannelId ?: ""
        val callType = intent?.getStringExtra(TYPE_EXTRA) ?: ""

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setSmallIcon(applicationInfo.icon)
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setOnlyAlertOnce(true)

        when (intent?.action) {
            ACTION_START_TIMER -> {
                Log.d(TAG, "ACTION_START_TIMER — stopping ring")
                stopRingingAndVibration()
                cancelTimeout()
                val whenMillis = intent.getLongExtra(
                    WHEN_MILLIS_EXTRA, System.currentTimeMillis()
                )
                builder.setWhen(whenMillis)
                    .setShowWhen(true)
                    .setUsesChronometer(true)
                    .setContentText(body)
                    .setContentIntent(openAppIntent(callChannelId, callType))
            }

            ACTION_UPDATE -> {
                Log.d(TAG, "ACTION_UPDATE — stopping ring")
                stopRingingAndVibration()
                cancelTimeout()
                builder.setContentText(body)
                    .setContentIntent(openAppIntent(callChannelId, callType))
            }

            else -> {
                Log.d(TAG, "START — ringing for channel=$callChannelId")
                activeChannelId = callChannelId
                builder.setContentText(body)
                    .setFullScreenIntent(openAppIntent(callChannelId, callType), true)
                    .setContentIntent(openAppIntent(callChannelId, callType))
                    // Reject -> BroadcastReceiver. Legal: the receiver never
                    // starts an Activity, it only stops this service and
                    // writes RTDB. Works with no Flutter engine alive.
                    .addAction(
                        0, "Reject",
                        actionIntent(CallActionReceiver.ACTION_REJECT, notifId, callChannelId, callType)
                    )
                    // Accept -> Activity PendingIntent DIRECTLY.
                    //
                    // MUST NOT go via CallActionReceiver. Android 12 (API 31)
                    // bans "notification trampolines": a notification action
                    // that starts a BroadcastReceiver or Service which then
                    // calls startActivity() is BLOCKED by the platform. You
                    // get "Indirect notification activity start (trampoline)
                    // blocked" in logcat and the app simply never opens.
                    // Routing Accept through the receiver would have looked
                    // fine in code review and failed on every device running
                    // Android 12 or newer.
                    .addAction(0, "Accept", openAppIntent(callChannelId, callType))
                startRingingAndVibration()
                scheduleTimeout(notifId, callChannelId, callType)
            }
        }

        val notification = builder.build()
        promoteToForeground(notifId, notification)
        return START_NOT_STICKY
    }

    // ── foreground promotion ────────────────────────────────────────────────

    private fun promoteToForeground(notifId: Int, notification: android.app.Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val hasMic = ContextCompat.checkSelfPermission(
                this, android.Manifest.permission.RECORD_AUDIO
            ) == PackageManager.PERMISSION_GRANTED

            try {
                if (hasMic) {
                    startForeground(
                        notifId, notification,
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE or
                            ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA
                    )
                } else {
                    startForeground(
                        notifId, notification,
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
                    )
                }
                return
            } catch (e: Exception) {
                Log.e(TAG, "typed startForeground failed: ${e.message}")
            }
        }

        try {
            startForeground(notifId, notification)
        } catch (e: Exception) {
            Log.e(TAG, "startForeground failed: ${e.message}")
            // Could not become foreground — do NOT leave a ringtone playing
            // with no way for the user to stop it.
            teardown()
            stopSelf()
        }
    }

    // ── PendingIntents ──────────────────────────────────────────────────────

    private fun pendingFlags() =
        PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
                PendingIntent.FLAG_IMMUTABLE else 0

    private fun actionIntent(
        action: String,
        notifId: Int,
        callChannelId: String,
        callType: String
    ): PendingIntent {
        val intent = Intent(this, CallActionReceiver::class.java).apply {
            this.action = action
            putExtra(NOTIF_ID_EXTRA, notifId)
            putExtra(CHANNEL_ID_EXTRA, callChannelId)
            putExtra(TYPE_EXTRA, callType)
        }
        // Unique request code per (action, call) so PendingIntents for
        // different calls never collide and reuse stale extras.
        val requestCode = (action + callChannelId).hashCode() and 0x7fffffff
        return PendingIntent.getBroadcast(this, requestCode, intent, pendingFlags())
    }

    private fun openAppIntent(callChannelId: String, callType: String): PendingIntent {
        val intent = Intent(this, MainActivity::class.java).apply {
            action = CallActionReceiver.ACTION_ACCEPT
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(CHANNEL_ID_EXTRA, callChannelId)
            putExtra(TYPE_EXTRA, callType)
        }
        val requestCode = ("open" + callChannelId).hashCode() and 0x7fffffff
        return PendingIntent.getActivity(this, requestCode, intent, pendingFlags())
    }

    // ── ring watchdog ───────────────────────────────────────────────────────

    private fun scheduleTimeout(notifId: Int, callChannelId: String, callType: String) {
        cancelTimeout()
        timeoutRunnable = Runnable {
            Log.d(TAG, "ring timeout — self-stopping channel=$callChannelId")
            val intent = Intent(this, CallActionReceiver::class.java).apply {
                action = CallActionReceiver.ACTION_TIMEOUT
                putExtra(NOTIF_ID_EXTRA, notifId)
                putExtra(CHANNEL_ID_EXTRA, callChannelId)
                putExtra(TYPE_EXTRA, callType)
            }
            sendBroadcast(intent)
        }.also { timeoutHandler.postDelayed(it, RING_TIMEOUT_MS) }
    }

    private fun cancelTimeout() {
        timeoutRunnable?.let { timeoutHandler.removeCallbacks(it) }
        timeoutRunnable = null
    }

    // ── ringing ─────────────────────────────────────────────────────────────

    private fun startRingingAndVibration() {
        // FCM redelivery must not stack a second overlapping ringtone.
        if (ringtonePlayer?.isPlaying == true) {
            Log.d(TAG, "already ringing — ignoring duplicate start")
            return
        }

        val am = getSystemService(android.media.AudioManager::class.java)
        val mode = am?.ringerMode ?: android.media.AudioManager.RINGER_MODE_NORMAL
        val ringVolume = am?.getStreamVolume(android.media.AudioManager.STREAM_RING) ?: 0
        Log.d(TAG, "ringerMode=$mode streamRingVolume=$ringVolume")

        // Respect the user's ringer switch. Silent means silent — playing
        // through it is both hostile and a Play policy risk.
        val shouldPlaySound = mode == android.media.AudioManager.RINGER_MODE_NORMAL &&
            ringVolume > 0
        val shouldVibrate = mode != android.media.AudioManager.RINGER_MODE_SILENT

        if (shouldPlaySound) {
            try {
                // PHONE'S DEFAULT RINGTONE, as requested.
                //
                // Previously this fell back through RingtoneManager helpers and
                // the notification channel pointed at a raw resource
                // (call_ringtone) that may not exist in your res/raw — a
                // missing raw resource makes the channel silent with no error.
                val ringUri =
                    RingtoneManager.getActualDefaultRingtoneUri(this, RingtoneManager.TYPE_RINGTONE)
                        ?: android.provider.Settings.System.DEFAULT_RINGTONE_URI
                        ?: RingtoneManager.getValidRingtoneUri(this)

                Log.d(TAG, "ringUri=$ringUri")

                if (ringUri == null) {
                    Log.e(TAG, "no ringtone URI available on this device")
                } else {
                    ringtonePlayer?.release()
                    ringtonePlayer = MediaPlayer().apply {
                        setAudioAttributes(
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                // Route onto STREAM_RING so the ringer volume
                                // slider actually controls it.
                                .setLegacyStreamType(android.media.AudioManager.STREAM_RING)
                                .build()
                        )
                        setDataSource(this@CallForegroundService, ringUri)
                        isLooping = true
                        setOnErrorListener { _, what, extra ->
                            Log.e(TAG, "MediaPlayer error what=$what extra=$extra")
                            true
                        }
                        prepare()
                        start()
                    }
                    isRinging = true
                    Log.d(TAG, "MediaPlayer started OK")
                }
            } catch (e: Exception) {
                Log.e(TAG, "startRinging FAILED: ${e.javaClass.simpleName}: ${e.message}", e)
            }
        } else {
            Log.d(TAG, "ringer mode suppresses sound — not playing")
        }

        if (shouldVibrate) {
            try {
                vibrator = getSystemService(Vibrator::class.java)
                val pattern = longArrayOf(0, 800, 800)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
                } else {
                    @Suppress("DEPRECATION")
                    vibrator?.vibrate(pattern, 0)
                }
            } catch (e: Exception) {
                Log.e(TAG, "vibrate failed: ${e.message}")
            }
        }
    }

    private fun stopRingingAndVibration() {
        Log.d(TAG, "stopRingingAndVibration")
        isRinging = false
        try {
            ringtonePlayer?.let {
                if (it.isPlaying) it.stop()
                it.release()
            }
        } catch (e: Exception) {
            Log.e(TAG, "stop/release failed: ${e.message}")
        }
        ringtonePlayer = null

        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        }
        vibrator = null
    }

    private fun teardown() {
        cancelTimeout()
        stopRingingAndVibration()
        activeChannelId = null
    }

    // ── channel ─────────────────────────────────────────────────────────────

    private fun createChannelIfNeeded() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val mgr = getSystemService(NotificationManager::class.java)
        if (mgr.getNotificationChannel(CHANNEL_ID) != null) return

        val channel = NotificationChannel(
            CHANNEL_ID, "Incoming Calls", NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Audio/video/chat call ringing and in-progress state"
            // This service plays the real looped DEFAULT RINGTONE and the
            // repeating vibration itself, so the channel must stay silent or
            // the two would double up on the first "ding".
            setSound(null, null)
            enableVibration(false)
            lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
        }
        mgr.createNotificationChannel(channel)
    }

    override fun onDestroy() {
        Log.d(TAG, "onDestroy")
        teardown()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}