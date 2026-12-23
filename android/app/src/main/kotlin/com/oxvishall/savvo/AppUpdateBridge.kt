package com.oxvishall.savvo

import android.app.Activity
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.model.ActivityResult
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Google Play's full-screen ("immediate") update window.
 *
 * Only works when Savvo was installed from Google Play; anywhere else Play
 * reports an error, which counts as "no update".
 *
 * Method channel `com.oxvishall.savvo/app_update`:
 *  - `check` → Boolean, a newer version can be installed now
 *  - `update` → opens Play's window; "updated", "canceled" or "failed".
 *    On success Play restarts the app, so "updated" is rarely seen.
 */
class AppUpdateBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, "com.oxvishall.savvo/app_update")
    private val manager = AppUpdateManagerFactory.create(activity)
    private var waiting: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "check" -> manager.appUpdateInfo
                    .addOnSuccessListener { result.success(canUpdate(it)) }
                    .addOnFailureListener { result.success(false) }
                "update" -> update(result)
                else -> result.notImplemented()
            }
        }
    }

    private fun canUpdate(info: AppUpdateInfo): Boolean = when (info.updateAvailability()) {
        UpdateAvailability.UPDATE_AVAILABLE -> info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE)
        // Started earlier and interrupted: Play picks it up again.
        UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS -> true
        else -> false
    }

    private fun update(result: MethodChannel.Result) {
        if (waiting != null) {
            result.success("failed")
            return
        }
        waiting = result
        // Update info can be used once, so ask for a fresh one.
        manager.appUpdateInfo
            .addOnSuccessListener { info ->
                val started = canUpdate(info) && runCatching {
                    manager.startUpdateFlowForResult(
                        info,
                        activity,
                        AppUpdateOptions.defaultOptions(AppUpdateType.IMMEDIATE),
                        REQUEST,
                    )
                }.getOrDefault(false)
                if (!started) finish("failed")
            }
            .addOnFailureListener { finish("failed") }
    }

    /** Play's window closed. */
    fun onResult(resultCode: Int) = finish(
        when (resultCode) {
            Activity.RESULT_OK -> "updated"
            Activity.RESULT_CANCELED -> "canceled"
            ActivityResult.RESULT_IN_APP_UPDATE_FAILED -> "failed"
            else -> "failed"
        },
    )

    private fun finish(outcome: String) {
        waiting?.success(outcome)
        waiting = null
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        waiting = null
    }

    companion object {
        /** Request code of Play's window. */
        const val REQUEST = 7302
    }
}
