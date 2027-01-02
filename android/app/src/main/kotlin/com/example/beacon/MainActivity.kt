package com.erp.app.admin.parc

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Same name as in AndroidManifest.xml and in the server's core/push.py. */
private const val CHANNEL = "parc_alerts"

class MainActivity : FlutterActivity() {
    private val notifications get() = getSystemService(NotificationManager::class.java)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Notifications of the server use this channel: with sound, shown on top of
        // other apps like WhatsApp's, and counted on the app icon.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(CHANNEL, "Activity", NotificationManager.IMPORTANCE_HIGH)
            channel.description = "Sales, attendance, orders, checklists, chats and approvals"
            channel.enableVibration(true)
            channel.setShowBadge(true)
            notifications.createNotificationChannel(channel)
            // The first version's channel. A phone keeps a channel as it was first made.
            notifications.deleteNotificationChannel("parc_activity")
        }
    }

    override fun onStart() {
        super.onStart()
        AppBadge.open = true
        AppBadge.forget(this)
    }

    override fun onStop() {
        super.onStop()
        AppBadge.open = false
        AppBadge.remind(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Used by lib/core/services/push_service.dart
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "parc/notices").setMethodCallHandler { call, result ->
            when (call.method) {
                "clear" -> {
                    val id = call.arguments as Int?
                    if (id == null) notifications.cancelAll() else notifications.cancel("notice-$id", 0)
                    result.success(null)
                }
                "badge" -> {
                    AppBadge.set(applicationContext, call.arguments as Int)
                    result.success(null)
                }
                "about" -> result.success(AppBadge.report(applicationContext))
                else -> result.notImplemented()
            }
        }
    }
}
