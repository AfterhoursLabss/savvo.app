package com.oxvishall.savvo

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * Home screen widget for payments banks send no SMS about: each button
 * opens Savvo straight into Quick add with that category picked, so only
 * the amount is left to type. See [LaunchBridge] for the Dart side.
 */
class QuickAddWidget : AppWidgetProvider() {

    companion object {
        /** Intent extra: the category id to open Quick add with ("" = none). */
        const val EXTRA_QUICK_ADD = "com.oxvishall.savvo.QUICK_ADD"

        private val BUTTONS = listOf(
            R.id.widget_food to "food",
            R.id.widget_travel to "travel",
            R.id.widget_groceries to "groceries",
            R.id.widget_other to "",
        )
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val views = RemoteViews(context.packageName, R.layout.widget_quick_add)
        BUTTONS.forEachIndexed { i, (viewId, category) ->
            // No action or data URI: Flutter would read a URI as a route to
            // open. The request code (i) keeps the PendingIntents apart.
            val intent = Intent(context, MainActivity::class.java)
                .putExtra(EXTRA_QUICK_ADD, category)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            val pending = PendingIntent.getActivity(
                context,
                i,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(viewId, pending)
        }
        manager.updateAppWidget(ids, views)
    }
}
