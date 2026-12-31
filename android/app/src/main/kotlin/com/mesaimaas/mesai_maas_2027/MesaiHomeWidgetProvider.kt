package com.mesaimaas.mesai_maas_2027

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class MesaiHomeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences("mesai_widget_prefs", Context.MODE_PRIVATE)
        val title = prefs.getString("widget_title", "Bugünkü Vardiya & Net Hakediş")
            ?: "Bugünkü Vardiya & Net Hakediş"
        val subtitle = prefs.getString("widget_subtitle", "Dokunarak puantajı ve mesaiyi açın")
            ?: "Dokunarak puantajı ve mesaiyi açın"

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.mesai_home_widget)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_subtitle, subtitle)
            val launchIntent = Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
