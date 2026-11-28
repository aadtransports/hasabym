package com.myself.hasabym

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

class HasabymWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.hasabym_widget)

            // Получаем данные, которые сохранил Flutter
            val widgetData: SharedPreferences = HomeWidgetPlugin.getData(context)
            
            val balance = widgetData.getString("widget_balance", "0") ?: "0"
            val expense = widgetData.getString("widget_expense", "0") ?: "0"
            val limitLeft = widgetData.getString("widget_limit_left", "0") ?: "0"

            views.setTextViewText(R.id.widget_balance, "$balance TMT")
            views.setTextViewText(R.id.widget_expense, "$expense TMT")
            views.setTextViewText(R.id.widget_limit, "$limitLeft")

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}