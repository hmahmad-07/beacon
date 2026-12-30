package com.mtm.beacon.app

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.Log

/**
 * The number of unread notifications on the app icon.
 *
 * Android has no common way for it. Samsung, Huawei, Honor, Vivo and Oppo can be told the
 * number; every other home screen counts the notifications in the pull-down list. So when
 * that list has none of ours, a silent one ("5 unread notifications") stands in for them.
 */
object AppBadge {
    private const val CHANNEL = "parc_unread"
    private const val REMINDER = 7001

    private fun store(context: Context) = context.getSharedPreferences("parc_badge", Context.MODE_PRIVATE)
    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)

    fun set(context: Context, count: Int) {
        store(context).edit().putInt("count", count).apply()
        if (count == 0) forget(context)
        val icon = context.packageManager.getLaunchIntentForPackage(context.packageName)?.component?.className ?: return
        val maker = Build.MANUFACTURER.lowercase()
        try {
            when {
                "samsung" in maker -> context.sendBroadcast(
                    Intent("android.intent.action.BADGE_COUNT_UPDATE")
                        .putExtra("badge_count", count)
                        .putExtra("badge_count_package_name", context.packageName)
                        .putExtra("badge_count_class_name", icon)
                )
                "huawei" in maker || "honor" in maker -> {
                    val launcher = if ("honor" in maker && Build.VERSION.SDK_INT > 30) "hihonor" else "huawei"
                    val values = Bundle()
                    values.putString("package", context.packageName)
                    values.putString("class", icon)
                    values.putInt("badgenumber", count)
                    context.contentResolver.call(
                        Uri.parse("content://com.$launcher.android.launcher.settings/badge/"), "change_badge", null, values
                    )
                }
                "vivo" in maker -> context.sendBroadcast(
                    Intent("launcher.action.CHANGE_APPLICATION_NOTIFICATION_NUM")
                        .addFlags(0x01000000) // FLAG_RECEIVER_INCLUDE_BACKGROUND
                        .putExtra("packageName", context.packageName)
                        .putExtra("className", icon)
                        .putExtra("notificationNum", count)
                )
                "oppo" in maker || "realme" in maker || "oneplus" in maker -> {
                    val values = Bundle()
                    values.putInt("app_badge_count", count)
                    context.contentResolver.call(
                        Uri.parse("content://com.android.badge/badge"), "setAppBadgeCount", null, values
                    )
                }
            }
        } catch (e: Exception) { // this home screen does not take it
            Log.i("AppBadge", "No number on the icon: $e")
        }
    }

    /** The app is left: with unread ones and an empty pull-down list, the silent notification. */
    fun remind(context: Context) {
        val count = store(context).getInt("count", 0)
        val shown = manager(context)
        if (count == 0 || Build.VERSION.SDK_INT < Build.VERSION_CODES.O || shown.activeNotifications.isNotEmpty()) return
        val channel = NotificationChannel(CHANNEL, "Number on the app icon", NotificationManager.IMPORTANCE_LOW)
        channel.description = "Silent. Lets the home screen show how many notifications are unread"
        channel.setShowBadge(true)
        shown.createNotificationChannel(channel)
        val open = PendingIntent.getActivity(
            context, 0, context.packageManager.getLaunchIntentForPackage(context.packageName),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val note = Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_parc)
            .setColor(context.getColor(R.color.notification_gold))
            .setContentTitle(if (count == 1) "1 unread notification" else "$count unread notifications")
            .setContentText("Tap to open PARC")
            .setNumber(count)
            .setAutoCancel(true)
            .setContentIntent(open)
            .build()
        numberForXiaomi(note, count)
        shown.notify(REMINDER, note)
    }

    fun forget(context: Context) = manager(context).cancel(REMINDER)

    /** Xiaomi's own field for the number; missing on their newest phones. */
    @SuppressLint("PrivateApi")
    private fun numberForXiaomi(note: Notification, count: Int) {
        try {
            val extra = note.javaClass.getDeclaredField("extraNotification").get(note) ?: return
            extra.javaClass.getDeclaredMethod("setMessageCount", Int::class.javaPrimitiveType).invoke(extra, count)
        } catch (_: Exception) {
        }
    }
}

/** A notification arrives, also with the app closed: its unread number goes on the icon. */
class BadgeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val unread = intent.getStringExtra("unread")?.toIntOrNull() ?: return
        AppBadge.forget(context)
        AppBadge.set(context, unread)
    }
}
