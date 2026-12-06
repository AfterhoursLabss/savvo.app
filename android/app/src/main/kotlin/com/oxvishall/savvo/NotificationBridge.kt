package com.oxvishall.savvo

import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Lets the Dart side use [PaymentNotificationListener].
 *
 * Method channel `com.oxvishall.savvo/notifications`:
 *  - `hasAccess` → Boolean (the user allowed Savvo in "Notification access")
 *  - `openAccessSettings` → opens that system screen
 *  - `pending` → queued payment-app notifications, oldest first, as
 *    {id, package, key, title, text, posted}; they stay queued
 *  - `ack` {ids} → removes those, once the app saved them
 *
 * Event channel `com.oxvishall.savvo/notification_events`: an event whenever a new
 * one is queued while the app is running (then call `pending`).
 */
class NotificationBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val methods = MethodChannel(messenger, "com.oxvishall.savvo/notifications")
    private val events = EventChannel(messenger, "com.oxvishall.savvo/notification_events")
    private var sink: EventChannel.EventSink? = null

    init {
        methods.setMethodCallHandler(this)
        events.setStreamHandler(this)
    }

    private fun hasAccess(): Boolean =
        NotificationManagerCompat.getEnabledListenerPackages(activity)
            .contains(activity.packageName)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasAccess" -> result.success(hasAccess())
            "openAccessSettings" -> {
                openAccessSettings()
                result.success(true)
            }
            "pending" -> result.success(PaymentNotificationListener.peek(activity))
            "ack" -> {
                PaymentNotificationListener.ack(
                    activity,
                    call.argument<List<String>>("ids") ?: emptyList(),
                )
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun openAccessSettings() {
        val component = ComponentName(activity, PaymentNotificationListener::class.java)
        val detail = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
                .putExtra(
                    Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                    component.flattenToString(),
                )
        } else {
            null
        }
        val list = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
        // Some phones don't have the per-app screen: fall back to the list.
        for (intent in listOfNotNull(detail, list)) {
            try {
                activity.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return
            } catch (_: Exception) {
            }
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        PaymentNotificationListener.onQueued = {
            activity.runOnUiThread { sink?.success(true) }
        }
    }

    override fun onCancel(arguments: Any?) {
        PaymentNotificationListener.onQueued = null
        sink = null
    }

    fun dispose() {
        onCancel(null)
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
    }
}
