package com.tameni.app.tameni

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * 2x2 Home Screen SOS Widget opening Tameni directly into the 3-second cancellable SOS sheet.
 */
class SosWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_tameni_sos)
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(MainActivity.EXTRA_TAMENI_ACTION, MainActivity.ACTION_QUICK_SOS)
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                1002,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.tameni_sos_widget_root, pendingIntent)
            views.setOnClickPendingIntent(R.id.tameni_sos_widget_btn, pendingIntent)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
