package com.astrologer.diviniq // <-- match your actual package

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent

class MainActivity : FlutterActivity() {
    private val CHANNEL = "call_foreground_service"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        val intent = Intent(this, CallForegroundService::class.java).apply {
                            putExtra(CallForegroundService.NOTIF_ID_EXTRA, call.argument<Int>("notifId"))
                            putExtra(CallForegroundService.TITLE_EXTRA, call.argument<String>("title"))
                            putExtra(CallForegroundService.BODY_EXTRA, call.argument<String>("body"))
                        }
                        startForegroundService(intent)
                        result.success(null)
                    }
                    "update" -> {
                        val intent = Intent(this, CallForegroundService::class.java).apply {
                            action = CallForegroundService.ACTION_UPDATE
                            putExtra(CallForegroundService.NOTIF_ID_EXTRA, call.argument<Int>("notifId"))
                            putExtra(CallForegroundService.TITLE_EXTRA, call.argument<String>("title"))
                            putExtra(CallForegroundService.BODY_EXTRA, call.argument<String>("body"))
                        }
                        startService(intent) // service already running from "start" — just re-post via startForeground
                        result.success(null)
                    }
                    "startTimer" -> {
                        val intent = Intent(this, CallForegroundService::class.java).apply {
                            action = CallForegroundService.ACTION_START_TIMER
                            putExtra(CallForegroundService.NOTIF_ID_EXTRA, call.argument<Int>("notifId"))
                            putExtra(CallForegroundService.TITLE_EXTRA, call.argument<String>("title"))
                            putExtra(CallForegroundService.BODY_EXTRA, call.argument<String>("body"))
                            putExtra(CallForegroundService.WHEN_MILLIS_EXTRA, call.argument<Long>("whenMillis"))
                        }
                        startService(intent)
                        result.success(null)
                    }
                    "stop" -> {
                        val intent = Intent(this, CallForegroundService::class.java).apply {
                            action = CallForegroundService.ACTION_STOP
                        }
                        startService(intent)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}