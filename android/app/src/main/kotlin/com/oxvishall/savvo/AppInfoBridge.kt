package com.oxvishall.savvo

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The installed app's version, for Settings > About.
 *
 * Method channel `com.oxvishall.savvo/app_info`:
 *  - `version` → `{"name": "0.1.1", "build": "2"}` (versionName and versionCode)
 */
class AppInfoBridge(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "com.oxvishall.savvo/app_info")

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "version") {
                try {
                    val pm = context.packageManager
                    val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        pm.getPackageInfo(context.packageName, PackageManager.PackageInfoFlags.of(0))
                    } else {
                        @Suppress("DEPRECATION")
                        pm.getPackageInfo(context.packageName, 0)
                    }
                    val build = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        info.longVersionCode
                    } else {
                        @Suppress("DEPRECATION")
                        info.versionCode.toLong()
                    }
                    result.success(mapOf("name" to (info.versionName ?: ""), "build" to build.toString()))
                } catch (e: PackageManager.NameNotFoundException) {
                    result.error("unavailable", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }
}
