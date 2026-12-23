package de.attendix.attendix.practice

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import de.attendix.attendix.R

/** PRACTICE: home screen widget "Üben" with Stimmgerät and Metronom. */
class PracticeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.practice_widget)
            views.setOnClickPendingIntent(
                R.id.practice_widget_tuner,
                PracticeLinks.pendingIntent(context, PracticeLinks.TUNER),
            )
            views.setOnClickPendingIntent(
                R.id.practice_widget_metronome,
                PracticeLinks.pendingIntent(context, PracticeLinks.METRONOME),
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
