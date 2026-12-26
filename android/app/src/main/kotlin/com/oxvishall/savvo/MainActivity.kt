package com.oxvishall.savvo

import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Hosts the Flutter app, the bank-SMS bridge ([SmsBridge]), the
 * payment-app notification bridge ([NotificationBridge]), payment app use
 * ([UsageBridge]), the Quick add widget's launches ([LaunchBridge]), the
 * installed version ([AppInfoBridge]), Play updates ([AppUpdateBridge]),
 * sharing cards ([ShareBridge]) and adding the widget ([WidgetBridge]).
 */
class MainActivity : FlutterActivity() {
    private var sms: SmsBridge? = null
    private var notifications: NotificationBridge? = null
    private var usage: UsageBridge? = null
    private var launch: LaunchBridge? = null
    private var appInfo: AppInfoBridge? = null
    private var updates: AppUpdateBridge? = null
    private var share: ShareBridge? = null
    private var widget: WidgetBridge? = null
    private var restored = false

    override fun onCreate(savedInstanceState: Bundle?) {
        // Set before super: configureFlutterEngine runs inside it.
        restored = savedInstanceState != null
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        sms = SmsBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        notifications = NotificationBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        usage = UsageBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        appInfo = AppInfoBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        updates = AppUpdateBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        share = ShareBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        widget = WidgetBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        launch = LaunchBridge(flutterEngine.dartExecutor.binaryMessenger).also {
            // A restored activity replays its old launch intent: not a tap.
            if (!restored) it.handle(intent, running = false)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        launch?.handle(intent, running = true)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == AppUpdateBridge.REQUEST) updates?.onResult(resultCode)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == SmsBridge.PERMISSION_REQUEST) {
            sms?.onPermissionResult(
                grantResults.isNotEmpty() &&
                    grantResults.all { it == PackageManager.PERMISSION_GRANTED },
            )
        }
    }

    override fun onDestroy() {
        sms?.dispose()
        notifications?.dispose()
        usage?.dispose()
        launch?.dispose()
        appInfo?.dispose()
        updates?.dispose()
        share?.dispose()
        widget?.dispose()
        super.onDestroy()
    }
}
