package com.erp.app.admin.parc

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle

/**
 * The number of unread notifications on the app icon.
 *
 * Android has no common way for it. Samsung, Huawei, Honor, Infinix, Tecno, itel, Vivo and
 * Oppo can be told the number; every other home screen counts the notifications in the
 * pull-down list. So when that list has none of ours, a silent one ("5 unread
 * notifications") stands in for them.
 */
object AppBadge {
    private const val CHANNEL = "parc_unread"
    private const val REMINDER = 7001

    private fun store(context: Context) = context.getSharedPreferences("parc_badge", Context.MODE_PRIVATE)
    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)

    /** Which home screen the phone uses, e.g. com.transsion.XOSLauncher. */
    private fun home(context: Context): String {
        val ask = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        return context.packageManager.resolveActivity(ask, PackageManager.MATCH_DEFAULT_ONLY)?.activityInfo?.packageName ?: "?"
    }

    fun set(context: Context, count: Int) {
        store(context).edit().putInt("count", count).apply()
        if (count == 0) forget(context)
        val icon = context.packageManager.getLaunchIntentForPackage(context.packageName)?.component?.className ?: return
        val maker = "${Build.MANUFACTURER} ${Build.BRAND}".lowercase()
        val home = home(context)
        fun maker(vararg names: String) = names.any { it in maker }

        // Most of them take the number the same way, each at its own address.
        fun tell(address: String, method: String = "change_badge") = attempt(context, address) {
            val values = Bundle()
            values.putString("package", context.packageName)
            values.putString("class", icon)
            values.putInt("badgenumber", count)
            values.putInt("app_badge_count", count) // Oppo's name for it
            context.contentResolver.acquireUnstableContentProviderClient(Uri.parse("content://$address"))
                ?.use { it.call(method, null, values) } ?: error("not on this phone")
        }

        store(context).edit().remove("result").apply()
        when {
            maker("samsung") -> attempt(context, "samsung") {
                context.sendBroadcast(
                    Intent("android.intent.action.BADGE_COUNT_UPDATE")
                        .putExtra("badge_count", count)
                        .putExtra("badge_count_package_name", context.packageName)
                        .putExtra("badge_count_class_name", icon)
                )
            }
            maker("huawei", "honor") ->
                tell("com.hihonor.android.launcher.settings/badge/") || tell("com.huawei.android.launcher.settings/badge/")
            maker("infinix", "tecno", "itel", "transsion") || "transsion" in home ->
                tell("com.transsion.XOSLauncher.unreadprovider") or tell("com.transsion.hilauncher.unreadprovider")
            maker("vivo", "iqoo") -> {
                attempt(context, "vivo") {
                    context.sendBroadcast(
                        Intent("launcher.action.CHANGE_APPLICATION_NOTIFICATION_NUM")
                            .addFlags(0x01000000) // FLAG_RECEIVER_INCLUDE_BACKGROUND
                            .putExtra("packageName", context.packageName)
                            .putExtra("className", icon)
                            .putExtra("notificationNum", count)
                    )
                }
                tell("com.vivo.abe.provider.launcher.notification.num")
            }
            // From ColorOS 16 on for every app that asks for the permission and that the user
            // allows (openPopups in MainActivity.kt). Before that Oppo keeps the number for apps
            // it chose, like WhatsApp; the others get a dot from the pull-down list.
            maker("oppo", "realme", "oneplus") -> tell("com.android.badge/badge", "setAppBadgeCount")
        }
    }

    /** Keeps what the phone answered, for the test in the app's settings. */
    private fun attempt(context: Context, name: String, work: () -> Unit): Boolean {
        val answer = try {
            work()
            "taken"
        } catch (e: Exception) { // this home screen does not take it
            e.message?.take(60) ?: e.javaClass.simpleName
        }
        val before = store(context).getString("result", null)
        store(context).edit().putString("result", listOfNotNull(before, "${name.substringBefore('/')}: $answer").joinToString("\n")).apply()
        return answer == "taken"
    }

    /** The phone, its home screen and what it answered to the last number. */
    fun report(context: Context): String = listOf(
        "${Build.BRAND} ${Build.MODEL}, Android ${Build.VERSION.RELEASE}",
        home(context),
        store(context).getString("result", null) ?: "Counts the pull-down list",
        if (manager(context).areNotificationsEnabled()) "Notifications allowed" else "Notifications NOT allowed"
    ).joinToString("\n")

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
