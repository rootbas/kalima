package com.example.kalima

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val store by lazy { PendingPointStore(this) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "ensureReady" -> {
                    requestNotificationPermission()
                    result.success(null)
                }
                "start", "resume" -> {
                    startTrackingService()
                    result.success(null)
                }
                "pause", "stop" -> {
                    stopTrackingService()
                    result.success(null)
                }
                "drainPendingPoints" -> result.success(store.drain())
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL,
        ).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    TrackingBridge.eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    TrackingBridge.eventSink = null
                }
            },
        )
    }

    private fun startTrackingService() {
        val intent = Intent(this, TrackingForegroundService::class.java).setAction(
            TrackingForegroundService.ACTION_START,
        )
        ContextCompat.startForegroundService(this, intent)
    }

    private fun stopTrackingService() {
        val intent = Intent(this, TrackingForegroundService::class.java).setAction(
            TrackingForegroundService.ACTION_STOP,
        )
        startService(intent)
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return
        }
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            NOTIFICATION_REQUEST,
        )
    }

    companion object {
        private const val METHOD_CHANNEL = "kalima/tracking"
        private const val EVENT_CHANNEL = "kalima/tracking_points"
        private const val NOTIFICATION_REQUEST = 1001
    }
}
