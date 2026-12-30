package com.mtm.beacon.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Notifications of the server use this channel: with sound, and shown
        // on top of other apps like WhatsApp's.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "parc_activity", "Activity", NotificationManager.IMPORTANCE_HIGH
            )
            channel.description = "Attendance, orders, checklists, phones and ERP activity"
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }
}
