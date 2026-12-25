package com.tameni.app.tameni

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * 2x2 Home Screen Check-In Widget using an immutable PendingIntent targeting MainActivity.
 */
class CheckInWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_tameni_checkin)
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(MainActivity.EXTRA_TAMENI_ACTION, MainActivity.ACTION_QUICK_CHECKIN)
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                1001,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.tameni_checkin_widget_root, pendingIntent)
            views.setOnClickPendingIntent(R.id.tameni_checkin_widget_btn, pendingIntent)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
