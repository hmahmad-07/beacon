package com.mtm.beacon.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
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
            channel.description = "Attendance, orders, checklists, phones and ERP activity"
            channel.enableVibration(true)
            channel.setShowBadge(true)
            notifications.createNotificationChannel(channel)
            // The first version's channel. A phone keeps a channel as it was first made.
            notifications.deleteNotificationChannel("parc_activity")
        }
    }

    override fun onStart() {
        super.onStart()
        AppBadge.forget(this)
    }

    override fun onStop() {
        super.onStop()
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
                "badgeReport" -> result.success(AppBadge.report(applicationContext))
                "badgeTest" -> { // a number on the icon, and the home screen to see it
                    AppBadge.set(applicationContext, 5)
                    result.success(null)
                    moveTaskToBack(true)
                }
                "openPopups" -> {
                    openPopups()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** The phone's own page for these notifications, with its "pop on screen" switch. */
    private fun openPopups() {
        val details = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null))
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return startActivity(details)
        // Oppo and its sisters have the badge switch on the app's page, not on the channel's.
        val oppo = listOf("oppo", "realme", "oneplus").any { it in Build.MANUFACTURER.lowercase() }
        val page = if (oppo) Settings.ACTION_APP_NOTIFICATION_SETTINGS else Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS
        try {
            startActivity(
                Intent(page)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    .putExtra(Settings.EXTRA_CHANNEL_ID, CHANNEL)
            )
        } catch (_: ActivityNotFoundException) {
            startActivity(details)
        }
    }
}
