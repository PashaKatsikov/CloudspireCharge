package com.cloudspire.chargegame

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class CloudspireWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.cloudspire_widget).apply {
                setTextViewText(
                    R.id.widget_lightning,
                    widgetData.getString("widget_lightning", "0")
                )
                setTextViewText(
                    R.id.widget_trials,
                    widgetData.getString("widget_trials", "0 / 0")
                )
                setTextViewText(
                    R.id.widget_streak,
                    widgetData.getString("widget_streak", "0")
                )
                setTextViewText(
                    R.id.widget_headline,
                    widgetData.getString("widget_headline", "Olympus awaits")
                )
                setProgressBar(
                    R.id.widget_progress,
                    100,
                    widgetData.getInt("widget_progress", 0),
                    false
                )
                setOnClickPendingIntent(
                    R.id.widget_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
