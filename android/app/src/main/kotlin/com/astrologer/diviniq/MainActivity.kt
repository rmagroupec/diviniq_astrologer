package com.astrologer.diviniq

import android.content.Context
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray

class MainActivity : FlutterActivity() {

    private val CHANNEL = "call_foreground_service"

    /** Pushes native Accept taps into Dart. */
    private val EVENTS_CHANNEL = "call_action_events"

    private var methodChannel: MethodChannel? = null
    private var eventsChannel: MethodChannel? = null

    /** Set when the activity was launched by a notification before Dart was ready. */
    private var pendingLaunchAction: Map<String, Any?>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        eventsChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, EVENTS_CHANNEL
        )

        methodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, CHANNEL
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        val intent = Intent(this@MainActivity, CallForegroundService::class.java).apply {
                            putExtra(CallForegroundService.NOTIF_ID_EXTRA, call.argument<Int>("notifId"))
                            putExtra(CallForegroundService.CHANNEL_ID_EXTRA, call.argument<String>("channelId"))
                            putExtra(CallForegroundService.TYPE_EXTRA, call.argument<String>("type"))
                            putExtra(CallForegroundService.TITLE_EXTRA, call.argument<String>("title"))
                            putExtra(CallForegroundService.BODY_EXTRA, call.argument<String>("body"))
                        }
                        startServiceCompat(intent)
                        result.success(true)
                    }

                    "update" -> {
                        val intent = Intent(this@MainActivity, CallForegroundService::class.java).apply {
                            action = CallForegroundService.ACTION_UPDATE
                            putExtra(CallForegroundService.NOTIF_ID_EXTRA, call.argument<Int>("notifId"))
                            putExtra(CallForegroundService.TITLE_EXTRA, call.argument<String>("title"))
                            putExtra(CallForegroundService.BODY_EXTRA, call.argument<String>("body"))
                        }
                        startServiceCompat(intent)
                        result.success(null)
                    }

                    "startTimer" -> {
                        val intent = Intent(this@MainActivity, CallForegroundService::class.java).apply {
                            action = CallForegroundService.ACTION_START_TIMER
                            putExtra(CallForegroundService.NOTIF_ID_EXTRA, call.argument<Int>("notifId"))
                            putExtra(CallForegroundService.TITLE_EXTRA, call.argument<String>("title"))
                            putExtra(CallForegroundService.BODY_EXTRA, call.argument<String>("body"))
                            putExtra(
                                CallForegroundService.WHEN_MILLIS_EXTRA,
                                (call.argument<Number>("whenMillis"))?.toLong()
                                    ?: System.currentTimeMillis()
                            )
                        }
                        startServiceCompat(intent)
                        result.success(null)
                    }

                    "stop" -> {
                        // startForegroundService, NOT startService. The old
                        // code used startService here, which throws
                        // BackgroundServiceStartNotAllowedException on
                        // Android 12+ when the app is backgrounded — the
                        // exception propagated into Dart's `catch (_) {}` and
                        // the ringtone kept looping.
                        CallForegroundService.stop(
                            this@MainActivity,
                            call.argument<Int>("notifId") ?: 1
                        )
                        result.success(null)
                    }

                    "isRinging" -> result.success(CallForegroundService.isRinging)

                    /** Dart drains anything CallActionReceiver queued while headless. */
                    "drainPending" -> result.success(drainNativePending())

                    "clearPending" -> {
                        getSharedPreferences(
                            CallActionReceiver.PREFS_NAME, Context.MODE_PRIVATE
                        ).edit().putString(CallActionReceiver.PREFS_KEY, "[]").apply()
                        result.success(null)
                    }

                    /** Dart asks for the intent that launched it, if any. */
                    "consumeLaunchAction" -> {
                        val p = pendingLaunchAction
                        pendingLaunchAction = null
                        result.success(p)
                    }

                    else -> result.notImplemented()
                }
            }
        }

        // If we were launched by a notification tap before Dart was ready,
        // stash it — Dart calls consumeLaunchAction() once it boots.
        captureCallIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureCallIntent(intent)
        // Engine is already alive here, so push it straight through.
        pendingLaunchAction?.let {
            eventsChannel?.invokeMethod("onCallAction", it)
            pendingLaunchAction = null
        }
    }

    private fun captureCallIntent(intent: Intent?) {
        if (intent == null) return
        if (intent.action != CallActionReceiver.ACTION_ACCEPT) return

        val channelId = intent.getStringExtra(CallForegroundService.CHANNEL_ID_EXTRA)
        if (channelId.isNullOrEmpty()) return

        val type = intent.getStringExtra(CallForegroundService.TYPE_EXTRA) ?: ""

        // Silence the ring HERE, synchronously, the moment the activity is
        // created. CallActionReceiver can no longer do this for accept (that
        // would be a notification trampoline, banned since Android 12), and
        // waiting for Dart to boot and call back would leave the phone
        // ringing for the whole engine-startup window on a cold start.
        val update = Intent(this, CallForegroundService::class.java).apply {
            action = CallForegroundService.ACTION_UPDATE
            putExtra(
                CallForegroundService.NOTIF_ID_EXTRA,
                channelId.hashCode() and 0x7fffffff  // must match Dart idForCall()
            )
            putExtra(CallForegroundService.CHANNEL_ID_EXTRA, channelId)
            putExtra(CallForegroundService.TYPE_EXTRA, type)
            putExtra(CallForegroundService.TITLE_EXTRA, "Call in progress")
            putExtra(CallForegroundService.BODY_EXTRA, "")
        }
        startServiceCompat(update)

        pendingLaunchAction = mapOf(
            "action" to "accept",
            "channel_id" to channelId,
            "type" to type
        )
    }

    private fun drainNativePending(): String {
        return try {
            val prefs = getSharedPreferences(
                CallActionReceiver.PREFS_NAME, Context.MODE_PRIVATE
            )
            val json = prefs.getString(CallActionReceiver.PREFS_KEY, "[]") ?: "[]"
            // Validate before handing it over.
            JSONArray(json)
            json
        } catch (e: Exception) {
            "[]"
        }
    }

    private fun startServiceCompat(intent: Intent) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "startService failed: ${e.message}")
        }
    }
}