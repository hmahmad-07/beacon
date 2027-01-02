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
 * pull-down list. So a soundless one ("5 unread notifications") stands in for the unread
 * ones that are no longer in that list.
 */
object AppBadge {
    private const val CHANNEL = "parc_unread_count"
    private const val FIRST_CHANNEL = "parc_unread" // silent ones are not counted by every home screen
    private const val REMINDER = 7001

    /** The app is on the screen: its own bell shows the number. */
    @Volatile
    var open = false

    private fun store(context: Context) = context.getSharedPreferences("parc_badge", Context.MODE_PRIVATE)
    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)

    fun count(context: Context) = store(context).getInt("count", 0)

    /** Which home screen the phone uses, e.g. com.transsion.XOSLauncher. */
    private fun home(context: Context): String {
        val ask = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        return context.packageManager.resolveActivity(ask, PackageManager.MATCH_DEFAULT_ONLY)?.activityInfo?.packageName ?: "?"
    }

    fun set(context: Context, count: Int) {
        store(context).edit().putInt("count", count).apply()
        if (count == 0) forget(context)
        attempt(context, "widget") { BadgeWidget.show(context) }
        val icon = context.packageManager.getLaunchIntentForPackage(context.packageName)?.component?.className ?: return
        val maker = "${Build.MANUFACTURER} ${Build.BRAND}".lowercase()
        val home = home(context)
        fun maker(vararg names: String) = names.any { it in maker }

        // Most of them take the number the same way, each at its own address.
        fun tell(address: String) = attempt(context, address) {
            val values = Bundle()
            values.putString("package", context.packageName)
            values.putString("class", icon)
            values.putInt("badgenumber", count)
            context.contentResolver.acquireUnstableContentProviderClient(Uri.parse("content://$address"))
                ?.use { it.call("change_badge", null, values) } ?: error("not on this phone")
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
            // Oppo's own guide (open.oppomobile.com, 13844). From ColorOS 16 on for apps with the
            // BADGE_DIGITAL permission that the user allows in the phone's settings. Before that Oppo
            // keeps the number for apps it chose, like WhatsApp; the others get a dot from the list.
            maker("oppo", "realme", "oneplus") -> attempt(context, "oppo") {
                val values = Bundle().apply { putInt("app_badge_count", count) }
                context.contentResolver.call(Uri.parse("content://com.android.badge/badge"), "setAppBadgeCount", null, values)
            }
        }
    }

    /** Keeps what the phone answered, for [report]. */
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

    /**
     * The phone, its home screen and what it answered to the last number. Goes to the server with
     * the phone's address, where "parcfield push_test" shows it; nothing of it is seen in the app.
     */
    fun report(context: Context): String {
        if (store(context).getString("result", null) == null) set(context, count(context))
        val oppo = "com.oplus.notification.permission.BADGE_DIGITAL"
        val channels = if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) emptyList() else manager(context).notificationChannels
        return listOfNotNull(
            "${Build.BRAND} ${Build.MODEL}, Android ${Build.VERSION.RELEASE}, ${Build.DISPLAY}",
            "Home screen: ${home(context)}",
            "Number on the icon: ${store(context).getString("result", null) ?: "counted from the notifications"}",
            if (context.checkSelfPermission(oppo) == PackageManager.PERMISSION_GRANTED) "Oppo number permission: yes" else null,
            if (manager(context).areNotificationsEnabled()) null else "Notifications are NOT allowed",
            channels.filter { !it.canShowBadge() || it.importance == NotificationManager.IMPORTANCE_NONE }
                .joinToString { it.name }.ifEmpty { null }?.let { "Switched off in the phone: $it" }
        ).joinToString("\n").take(600)
    }

    /**
     * The soundless notification for the unread ones that the pull-down list does not show.
     * [arriving]: one that the phone is about to show itself.
     */
    fun remind(context: Context, arriving: Int = 0) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val shown = manager(context)
        val listed = shown.activeNotifications.count { it.id != REMINDER && it.notification.flags and Notification.FLAG_GROUP_SUMMARY == 0 }
        val count = count(context) - listed - arriving
        if (count <= 0) return forget(context)
        val channel = NotificationChannel(CHANNEL, "Number on the app icon", NotificationManager.IMPORTANCE_DEFAULT)
        channel.description = "Without sound. Lets the home screen show how many notifications are unread"
        channel.setSound(null, null)
        channel.enableVibration(false)
        channel.setShowBadge(true)
        shown.createNotificationChannel(channel)
        shown.deleteNotificationChannel(FIRST_CHANNEL)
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
            .setOnlyAlertOnce(true)
            .setAutoCancel(true)
            .setContentIntent(open)
            .build()
        numberForXiaomi(note, count)
        shown.notify(REMINDER, note)
    }

    /** The soundless one is in the pull-down list: the user did not swipe it away. */
    private fun reminded(context: Context) = manager(context).activeNotifications.any { it.id == REMINDER }

    /** One more arrived. With the app closed, the number of the older ones stays right. */
    fun arrived(context: Context, unread: Int) {
        set(context, unread)
        if (!open && reminded(context)) remind(context, arriving = 1)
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
        AppBadge.arrived(context, unread)
    }
}
