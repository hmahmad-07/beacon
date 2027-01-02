package com.erp.app.admin.parc

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.view.View
import android.widget.RemoteViews

/**
 * The PARC icon with the unread number, as a widget of one cell. For home screens that show
 * no number on the real icon, like Oppo's before ColorOS 16. A tap opens the app.
 */
class BadgeWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = show(context)

    companion object {
        /** What stands on the icon; null for nothing. */
        fun label(count: Int): String? = if (count <= 0) null else if (count > 99) "99+" else "$count"

        /** Every PARC widget on the home screen gets the number of now. */
        fun show(context: Context) {
            val widgets = AppWidgetManager.getInstance(context) ?: return // a phone without widgets
            val label = label(AppBadge.count(context))
            val view = RemoteViews(context.packageName, R.layout.badge_widget)
            view.setViewVisibility(R.id.badge_number, if (label == null) View.GONE else View.VISIBLE)
            view.setTextViewText(R.id.badge_number, label ?: "")
            context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
                view.setOnClickPendingIntent(
                    R.id.badge_widget,
                    PendingIntent.getActivity(context, 0, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
                )
            }
            widgets.updateAppWidget(ComponentName(context, BadgeWidget::class.java), view)
        }
    }
}
