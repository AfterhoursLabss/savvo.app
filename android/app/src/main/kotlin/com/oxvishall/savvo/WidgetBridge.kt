package com.oxvishall.savvo

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Adding the home screen widget from Settings.
 *
 * Method channel `com.oxvishall.savvo/widget`:
 *  - `state` → `{"canAdd": true, "added": 1}`: whether this launcher lets an
 *    app offer its widget, and how many are on the home screen
 *  - `add` → whether the launcher took the request; it then asks the user
 */
class WidgetBridge(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "com.oxvishall.savvo/widget")

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "state" -> result.success(mapOf("canAdd" to canAdd(), "added" to QuickAddWidget.ids(context).size))
                "add" -> result.success(add())
                else -> result.notImplemented()
            }
        }
    }

    private fun canAdd() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
        AppWidgetManager.getInstance(context)?.isRequestPinAppWidgetSupported == true

    private fun add(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || !canAdd()) return false
        return try {
            AppWidgetManager.getInstance(context)
                .requestPinAppWidget(ComponentName(context, QuickAddWidget::class.java), null, null)
        } catch (e: IllegalStateException) {
            // Savvo isn't in front any more.
            false
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }
}
