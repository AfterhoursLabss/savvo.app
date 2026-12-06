package com.oxvishall.savvo

import android.app.Activity
import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Tells the Dart side when payment apps were open, so Home can ask "Did
 * you pay someone?" about payments that leave no SMS and no notification
 * (Google Pay and PhonePe don't notify you about money you send).
 *
 * Needs the user to turn Savvo on in Settings > Usage access. Only
 * [PaymentNotificationListener.PAYMENT_APPS] are reported, only as "came to
 * the front / went away" times; nothing about what was on screen, and
 * nothing is stored or sent anywhere.
 *
 * Method channel `com.oxvishall.savvo/usage`:
 *  - `hasAccess` → Boolean
 *  - `openAccessSettings` → opens the Usage access screen
 *  - `events` {since} → [{package, type: "start" | "end", time}], oldest first
 */
class UsageBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val methods = MethodChannel(messenger, "com.oxvishall.savvo/usage")

    init {
        methods.setMethodCallHandler(this)
    }

    private fun hasAccess(): Boolean {
        val ops = activity.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ops.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                activity.packageName,
            )
        } else {
            @Suppress("DEPRECATION")
            ops.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                activity.packageName,
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun events(since: Long): List<Map<String, Any>> {
        if (!hasAccess()) return emptyList()
        val usage = activity.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val events = usage.queryEvents(since, System.currentTimeMillis()) ?: return emptyList()
        val out = mutableListOf<Map<String, Any>>()
        val e = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            if (e.packageName !in PaymentNotificationListener.PAYMENT_APPS) continue
            // ACTIVITY_RESUMED / ACTIVITY_PAUSED (same values as the old
            // MOVE_TO_FOREGROUND / MOVE_TO_BACKGROUND).
            val type = when (e.eventType) {
                1 -> "start"
                2 -> "end"
                else -> continue
            }
            out.add(mapOf("package" to e.packageName, "type" to type, "time" to e.timeStamp))
        }
        return out
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasAccess" -> result.success(hasAccess())
            "openAccessSettings" -> {
                openAccessSettings()
                result.success(true)
            }
            "events" -> {
                val since = call.argument<Number>("since")?.toLong() ?: 0L
                result.success(runCatching { events(since) }.getOrDefault(emptyList()))
            }
            else -> result.notImplemented()
        }
    }

    private fun openAccessSettings() {
        val base = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
        // Straight to Savvo's switch where the phone supports it, else the list.
        val detail = Intent(base).setData(Uri.fromParts("package", activity.packageName, null))
        for (intent in listOf(detail, base)) {
            try {
                activity.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return
            } catch (_: Exception) {
            }
        }
    }

    fun dispose() {
        methods.setMethodCallHandler(null)
    }
}
