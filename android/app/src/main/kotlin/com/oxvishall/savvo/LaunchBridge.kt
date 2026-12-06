package com.oxvishall.savvo

import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Tells the Dart side when Savvo was opened from the Quick add widget.
 *
 * Method channel `com.oxvishall.savvo/launch`:
 *  - `takeQuickAdd` → the category id the widget asked for ("" for none),
 *    or null; reading it clears it (for a cold start)
 *  - Dart receives `quickAdd` (category id) when the app was already
 *    running
 */
class LaunchBridge(messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "com.oxvishall.savvo/launch")
    private var pending: String? = null

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "takeQuickAdd") {
                result.success(pending)
                pending = null
            } else {
                result.notImplemented()
            }
        }
    }

    /** Records the widget's request from [intent]; [running] pushes it now. */
    fun handle(intent: Intent?, running: Boolean) {
        if (intent == null) return
        // Reopened from Recents: the saved intent still has the widget's
        // extra, but the user didn't tap the widget this time.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val category = intent.getStringExtra(QuickAddWidget.EXTRA_QUICK_ADD) ?: return
        intent.removeExtra(QuickAddWidget.EXTRA_QUICK_ADD)
        if (running) {
            channel.invokeMethod("quickAdd", category)
        } else {
            pending = category
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }
}
